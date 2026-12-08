import 'dart:convert';
import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:pixora/core/database/app_database.dart';
import 'package:pixora/features/face_recognition/data/services/cosine_identity_matcher.dart';
import 'package:pixora/features/face_recognition/domain/entities/face_recognition_models.dart';
import 'package:pixora/features/photo_import/domain/entities/imported_photo.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_asset.dart';

class PhotoDetectionPersistenceSummary {
  const PhotoDetectionPersistenceSummary({
    required this.skippedAlreadyCompleted,
    required this.autoConfirmedCount,
    required this.suggestedCount,
    required this.unidentifiedCount,
  });

  final bool skippedAlreadyCompleted;
  final int autoConfirmedCount;
  final int suggestedCount;
  final int unidentifiedCount;
}

class _ResolvedUnconfirmedDecision {
  const _ResolvedUnconfirmedDecision({
    required this.matchStatus,
    required this.assignmentSource,
    required this.personId,
    required this.similarityScore,
  });

  final String matchStatus;
  final String assignmentSource;
  final String? personId;
  final double? similarityScore;
}

class _ConfirmedAssignment {
  _ConfirmedAssignment({
    required this.oldFaceId,
    required this.faceIndex,
    required this.bboxLeft,
    required this.bboxTop,
    required this.bboxRight,
    required this.bboxBottom,
    required this.detectorVersion,
    required this.personId,
    required this.similarityScore,
    required this.reviewedAt,
    required this.assignmentSource,
  });

  final String oldFaceId;
  final int faceIndex;
  final double bboxLeft;
  final double bboxTop;
  final double bboxRight;
  final double bboxBottom;
  final String detectorVersion;
  final String? personId;
  final double? similarityScore;
  final DateTime? reviewedAt;
  final String assignmentSource;
}

/// Persists SCRFD detections, 512-D embeddings, and per-photo AI states in Drift.
///
/// Guarantees:
/// - No `People` rows are automatically created.
/// - Newly detected faces default to `unidentified` (`personId = null`,
///   `similarityScore = null`).
/// - Interrupted or re-submitted batches skip photos already marked `completed`
///   for matching `(detectorVersion, embeddingModelVersion)`.
/// - Reprocessing due to detector or embedding model version changes preserves
///   user-confirmed `personId` assignments (`matchStatus == 'confirmed'`).
/// - All multi-table writes execute inside Drift SQLite transactions so errors
///   roll back atomically without leaving partial detections marked completed.
class DriftFaceDetectionStore {
  DriftFaceDetectionStore({
    required this.database,
    @visibleForTesting void Function()? beforeTransactionCommitHook,
    bool? isDebugBuildOverride,
    this.debugLogSink,
  })  : _beforeCommitHook = beforeTransactionCommitHook,
        _isDebugBuild = isDebugBuildOverride ?? kDebugMode;

  static const int expectedEmbeddingDim = 512;

  final AppDatabase database;
  final void Function()? _beforeCommitHook;
  final bool _isDebugBuild;
  final void Function(String message)? debugLogSink;

  /// Evaluates how [photoId] should be processed given its stored `PhotoAiStates`
  /// and target [detectorVersion] / [embeddingModelVersion].
  Future<PhotoReprocessDecision> evaluatePhotoProcessing(
    String photoId, {
    required String detectorVersion,
    required String embeddingModelVersion,
  }) async {
    final row = await readPhotoAiState(photoId);
    if (row == null) return PhotoReprocessDecision.runFresh;
    if (row.status != AiProcessingStatusValues.completed) {
      return PhotoReprocessDecision.runFresh;
    }
    if (row.detectorVersion != detectorVersion) {
      return PhotoReprocessDecision.redoDetection;
    }
    if (row.embeddingModelVersion != embeddingModelVersion) {
      return PhotoReprocessDecision.regenerateEmbeddings;
    }
    return PhotoReprocessDecision.skipCompleted;
  }

  /// Returns `true` if [photoId] already completed AI processing with matching
  /// [detectorVersion] and [embeddingModelVersion].
  Future<bool> isPhotoCompleted(
    String photoId, {
    required String detectorVersion,
    required String embeddingModelVersion,
  }) async {
    final decision = await evaluatePhotoProcessing(
      photoId,
      detectorVersion: detectorVersion,
      embeddingModelVersion: embeddingModelVersion,
    );
    return decision == PhotoReprocessDecision.skipCompleted;
  }

  Future<PhotoAiStateRow?> readPhotoAiState(String photoId) {
    return (database.select(database.photoAiStates)
          ..where((t) => t.photoId.equals(photoId))
          ..limit(1))
        .getSingleOrNull();
  }

  Future<List<DetectedFace>> readDetectedFacesForPhoto(String photoId) {
    return (database.select(database.detectedFaces)
          ..where((t) => t.photoId.equals(photoId))
          ..orderBy([(t) => OrderingTerm.asc(t.faceIndex)]))
        .get();
  }

  Future<List<FaceRecognitionResult>> readFaceResultsForPhoto(
    String photoId,
  ) async {
    final faces = await readDetectedFacesForPhoto(photoId);
    if (faces.isEmpty) return const [];
    final faceIds = faces.map((f) => f.id).toList();
    return (database.select(database.faceRecognitionResults)
          ..where((t) => t.faceId.isIn(faceIds)))
        .get();
  }

  Future<int> countUnidentifiedFaces() async {
    final rows = await (database.select(database.faceRecognitionResults)
          ..where(
            (t) => t.matchStatus.equals(FaceMatchStatusValues.unidentified),
          ))
        .get();
    return rows.length;
  }

  Future<int> countPendingReviewFaces() async {
    final rows = await (database.select(database.faceRecognitionResults)
          ..where(
            (t) => t.matchStatus.isIn([
              FaceMatchStatusValues.unidentified,
              FaceMatchStatusValues.suggested,
            ]),
          ))
        .get();
    return rows.length;
  }

  /// Recovers any stale `PhotoAiStates` rows left in `processing` after an
  /// unexpected app crash or kill.
  ///
  /// Inside a transaction:
  /// - Preserves any `completed` photos and user-confirmed `People` records.
  /// - Removes uncommitted `DetectedFaces` belonging solely to those interrupted
  ///   stale `processing` photos (unless they have user-confirmed assignments).
  /// - Transitions stale `processing` rows to `pending` so only already-queued
  ///   photos can retry on resume without triggering full-library scanning.
  Future<List<String>> recoverStaleProcessingStates({DateTime? now}) async {
    final ts = (now ?? DateTime.now()).toUtc();
    return database.transaction(() async {
      final staleRows = await (database.select(database.photoAiStates)
            ..where((t) => t.status.equals(AiProcessingStatusValues.processing)))
          .get();
      if (staleRows.isEmpty) return const [];

      final recoveredIds = <String>[];
      for (final row in staleRows) {
        recoveredIds.add(row.photoId);

        // Preserve any previously confirmed face assignments if this photo was
        // interrupted during a model-upgrade re-run; only clear unconfirmed faces.
        final faces = await (database.select(database.detectedFaces)
              ..where((t) => t.photoId.equals(row.photoId)))
            .get();
        if (faces.isNotEmpty) {
          final faceIds = faces.map((f) => f.id).toList();
          final confirmedFaceIds = (await (database.select(
                    database.faceRecognitionResults,
                  )
                    ..where(
                      (t) =>
                          t.faceId.isIn(faceIds) &
                          t.matchStatus.equals(FaceMatchStatusValues.confirmed),
                    ))
                  .get())
              .map((r) => r.faceId)
              .toSet();
          final unconfirmedIds = faceIds
              .where((id) => !confirmedFaceIds.contains(id))
              .toList();
          if (unconfirmedIds.isNotEmpty) {
            await (database.delete(database.detectedFaces)
                  ..where((t) => t.id.isIn(unconfirmedIds)))
                .go();
          }
        }

        await (database.update(database.photoAiStates)
              ..where((t) => t.photoId.equals(row.photoId)))
            .write(
          PhotoAiStatesCompanion(
            status: const Value(AiProcessingStatusValues.pending),
            errorMessage: const Value('Recovered from interrupted processing'),
            completedAt: const Value(null),
            updatedAt: Value(ts),
          ),
        );
      }
      return recoveredIds;
    });
  }

  /// Returns previously selected photos whose `PhotoAiStates` are eligible for
  /// recovery or retry (`pending`, `processing`, `cancelled`, or `failed`), or
  /// that already have `PhotoAiStates` with outdated model versions.
  ///
  /// Never scans `ImportedPhotos` that have never been selected for AI processing.
  Future<List<ImportedPhoto>> readRecoverableAiPhotos({
    required String detectorVersion,
    required String embeddingModelVersion,
  }) async {
    final rows = await (database.select(database.photoAiStates)
          ..where(
            (t) =>
                t.status.isNotValue(AiProcessingStatusValues.completed) |
                t.detectorVersion.isNotValue(detectorVersion) |
                t.embeddingModelVersion.isNotValue(embeddingModelVersion),
          )
          ..orderBy([(t) => OrderingTerm.asc(t.updatedAt)]))
        .get();
    if (rows.isEmpty) return const [];

    final photoIds = rows.map((r) => r.photoId).toList();
    final photoRows = await (database.select(database.importedPhotos)
          ..where((t) => t.id.isIn(photoIds)))
        .get();
    final byId = {for (final p in photoRows) p.id: _importedRowToEntity(p)};
    return [for (final id in photoIds) ?byId[id]];
  }

  /// Records explicitly selected [photos] as `pending` when not already
  /// completed for the active model versions, enabling crash recovery even if
  /// the app exits before the first inference call begins.
  Future<void> ensureBatchPhotosQueued({
    required List<ImportedPhoto> photos,
    required String detectorVersion,
    required String embeddingModelVersion,
    DateTime? now,
  }) async {
    if (photos.isEmpty) return;
    final ts = (now ?? DateTime.now()).toUtc();
    await database.transaction(() async {
      for (final photo in photos) {
        await database.into(database.photoAiStates).insert(
              PhotoAiStatesCompanion.insert(
                photoId: photo.id,
                status: AiProcessingStatusValues.pending,
                faceCount: const Value(0),
                detectorVersion: detectorVersion,
                embeddingModelVersion: embeddingModelVersion,
                errorMessage: const Value(null),
                startedAt: const Value(null),
                completedAt: const Value(null),
                updatedAt: ts,
              ),
              mode: InsertMode.insertOrIgnore,
            );
      }
    });
  }

  /// Marks [photoId] as actively processing before inference begins.
  Future<void> markPhotoProcessing({
    required String photoId,
    required String detectorVersion,
    required String embeddingModelVersion,
    DateTime? now,
  }) async {
    final ts = (now ?? DateTime.now()).toUtc();
    await database.transaction(() async {
      final existing = await (database.select(database.photoAiStates)
            ..where((t) => t.photoId.equals(photoId))
            ..limit(1))
          .getSingleOrNull();
      await database.into(database.photoAiStates).insertOnConflictUpdate(
            PhotoAiStatesCompanion.insert(
              photoId: photoId,
              status: AiProcessingStatusValues.processing,
              faceCount: Value(existing?.faceCount ?? 0),
              detectorVersion: detectorVersion,
              embeddingModelVersion: embeddingModelVersion,
              errorMessage: const Value(null),
              startedAt: Value(ts),
              completedAt: const Value(null),
              updatedAt: ts,
            ),
          );
    });
  }

  static _ResolvedUnconfirmedDecision _resolveDecisionForUnconfirmed(
    IdentityEvaluationResult? evaluation,
  ) {
    final candidate = evaluation?.acceptedSuggestion;
    if (evaluation != null &&
        evaluation.outcome == MatchDecisionOutcome.autoConfirmed &&
        candidate != null) {
      return _ResolvedUnconfirmedDecision(
        matchStatus: FaceMatchStatusValues.confirmed,
        assignmentSource: FaceAssignmentSourceValues.autoConfirmed,
        personId: candidate.personId,
        similarityScore: candidate.similarity,
      );
    }
    if (evaluation != null &&
        evaluation.outcome == MatchDecisionOutcome.suggested &&
        candidate != null) {
      return _ResolvedUnconfirmedDecision(
        matchStatus: FaceMatchStatusValues.suggested,
        assignmentSource: FaceAssignmentSourceValues.suggested,
        personId: candidate.personId,
        similarityScore: candidate.similarity,
      );
    }
    return const _ResolvedUnconfirmedDecision(
      matchStatus: FaceMatchStatusValues.unidentified,
      assignmentSource: FaceAssignmentSourceValues.unassigned,
      personId: null,
      similarityScore: null,
    );
  }

  /// Atomically stores detected faces and recognition links for [photoId],
  /// marking `PhotoAiStates.status = 'completed'`.
  ///
  /// Behavior by state:
  /// - Same versions + `completed`: safe no-op.
  /// - Same `detectorVersion` + changed `embeddingModelVersion`: updates
  ///   embeddings in place when face geometry matches, preserving any
  ///   confirmed `personId` and `matchStatus == 'confirmed'`.
  /// - Changed `detectorVersion` (or fresh/retry): replaces `DetectedFaces`
  ///   and resets unconfirmed results, carrying forward confirmed
  ///   `personId` assignments matched by bounding-box IoU (`>= 0.5`).
  Future<PhotoDetectionPersistenceSummary> saveCompletedPhotoDetections({
    required String photoId,
    required List<DetectedFaceRecord> faces,
    required String detectorVersion,
    required String embeddingModelVersion,
    double? recognitionSimilarityThreshold,
    double? suggestionSimilarityThreshold,
    double? autoConfirmSimilarityThreshold,
    double? autoConfirmMargin,
    bool allowAutoConfirm = false,
    DateTime? completedAt,
  }) async {
    final ts = (completedAt ?? DateTime.now()).toUtc();
    final normedEmbeddings = [
      for (final f in faces) validateAndNormalizeEmbedding(f.embedding),
    ];

    var didPersistWrite = false;
    var autoConfirmedCount = 0;
    var suggestedCount = 0;
    var unidentifiedCount = 0;
    final persistedSummaries = <({
      int faceIndex,
      String matchStatus,
      String assignmentSource,
      String? personId,
      double? similarityScore,
    })>[];

    await database.transaction(() async {
      final existing = await (database.select(database.photoAiStates)
            ..where((t) => t.photoId.equals(photoId))
            ..limit(1))
          .getSingleOrNull();

      if (existing != null &&
          existing.status == AiProcessingStatusValues.completed &&
          existing.detectorVersion == detectorVersion &&
          existing.embeddingModelVersion == embeddingModelVersion) {
        return;
      }

      didPersistWrite = true;
      // Candidate scoring always runs when faces are present, independent of
      // whether a suggestion or auto-confirm threshold is configured.
      final evaluations = normedEmbeddings.isNotEmpty
          ? (await CosineIdentityMatcher(
              database: database,
              isDebugBuildOverride: _isDebugBuild,
              debugLogSink: debugLogSink,
            ).evaluateBatchAgainstConfirmed(
              queryEmbeddings: normedEmbeddings,
              embeddingModelVersion: embeddingModelVersion,
              similarityThreshold: recognitionSimilarityThreshold,
              suggestionThreshold: suggestionSimilarityThreshold,
              autoConfirmSimilarityThreshold: autoConfirmSimilarityThreshold,
              autoConfirmMargin: autoConfirmMargin,
              allowAutoConfirm: allowAutoConfirm,
              excludePhotoId: photoId,
            ))
              .faceEvaluations
          : const <IdentityEvaluationResult>[];

      // Snapshot existing faces and any user-confirmed assignments before writes.
      final priorFaces = await (database.select(database.detectedFaces)
            ..where((t) => t.photoId.equals(photoId))
            ..orderBy([(t) => OrderingTerm.asc(t.faceIndex)]))
          .get();
      final priorResultsByFaceId = <String, FaceRecognitionResult>{};
      if (priorFaces.isNotEmpty) {
        final priorIds = priorFaces.map((f) => f.id).toList();
        final priorResults = await (database.select(
          database.faceRecognitionResults,
        )..where((t) => t.faceId.isIn(priorIds)))
            .get();
        for (final r in priorResults) {
          priorResultsByFaceId[r.faceId] = r;
        }
      }

      final confirmedSnapshots = <_ConfirmedAssignment>[];
      for (final pf in priorFaces) {
        final res = priorResultsByFaceId[pf.id];
        if (res != null && res.matchStatus == FaceMatchStatusValues.confirmed) {
          confirmedSnapshots.add(
            _ConfirmedAssignment(
              oldFaceId: pf.id,
              faceIndex: pf.faceIndex,
              bboxLeft: pf.bboxLeft,
              bboxTop: pf.bboxTop,
              bboxRight: pf.bboxRight,
              bboxBottom: pf.bboxBottom,
              detectorVersion: pf.detectorVersion,
              personId: res.personId,
              similarityScore: res.similarityScore,
              reviewedAt: res.reviewedAt,
              assignmentSource: res.assignmentSource,
            ),
          );
        }
      }

      final priorDetectorVersion = priorFaces.isNotEmpty
          ? priorFaces.first.detectorVersion
          : existing?.detectorVersion;
      final priorEmbeddingVersion = priorFaces.isNotEmpty
          ? priorFaces.first.embeddingModelVersion
          : existing?.embeddingModelVersion;

      final isEmbedderOnlyUpgrade = priorFaces.isNotEmpty &&
          priorFaces.length == faces.length &&
          priorDetectorVersion == detectorVersion &&
          priorEmbeddingVersion != embeddingModelVersion;

      if (isEmbedderOnlyUpgrade) {
        for (var i = 0; i < faces.length; i++) {
          final incoming = faces[i];
          final existingFace = priorFaces[i];
          final normed = normedEmbeddings[i];
          final existingResult = priorResultsByFaceId[existingFace.id];
          final evaluation = evaluations[i];

          await (database.update(database.detectedFaces)
                ..where((t) => t.id.equals(existingFace.id)))
              .write(
            DetectedFacesCompanion(
              embeddingBlob: Value(encodeEmbeddingBlob(normed)),
              embeddingModelVersion: Value(incoming.embeddingModelVersion),
            ),
          );

          if (existingResult != null &&
              existingResult.matchStatus == FaceMatchStatusValues.confirmed) {
            // Preserve confirmed person assignment and matchStatus.
            await (database.update(database.faceRecognitionResults)
                  ..where((t) => t.id.equals(existingResult.id)))
                .write(
              FaceRecognitionResultsCompanion(
                modelVersion: Value(incoming.embeddingModelVersion),
              ),
            );
            persistedSummaries.add((
              faceIndex: incoming.faceIndex,
              matchStatus: FaceMatchStatusValues.confirmed,
              assignmentSource: existingResult.assignmentSource,
              personId: existingResult.personId,
              similarityScore: existingResult.similarityScore,
            ));
          } else if (existingResult != null) {
            final decision = _resolveDecisionForUnconfirmed(evaluation);
            if (decision.assignmentSource ==
                FaceAssignmentSourceValues.autoConfirmed) {
              autoConfirmedCount++;
            } else if (decision.matchStatus ==
                FaceMatchStatusValues.suggested) {
              suggestedCount++;
            } else {
              unidentifiedCount++;
            }
            await (database.update(database.faceRecognitionResults)
                  ..where((t) => t.id.equals(existingResult.id)))
                .write(
              FaceRecognitionResultsCompanion(
                personId: Value(decision.personId),
                matchStatus: Value(decision.matchStatus),
                assignmentSource: Value(decision.assignmentSource),
                similarityScore: Value(decision.similarityScore),
                modelVersion: Value(incoming.embeddingModelVersion),
                reviewedAt: const Value(null),
              ),
            );
            persistedSummaries.add((
              faceIndex: incoming.faceIndex,
              matchStatus: decision.matchStatus,
              assignmentSource: decision.assignmentSource,
              personId: decision.personId,
              similarityScore: decision.similarityScore,
            ));
          } else {
            final decision = _resolveDecisionForUnconfirmed(evaluation);
            if (decision.assignmentSource ==
                FaceAssignmentSourceValues.autoConfirmed) {
              autoConfirmedCount++;
            } else if (decision.matchStatus ==
                FaceMatchStatusValues.suggested) {
              suggestedCount++;
            } else {
              unidentifiedCount++;
            }
            await database.into(database.faceRecognitionResults).insert(
                  FaceRecognitionResultsCompanion.insert(
                    id: 'res_${existingFace.id}',
                    faceId: existingFace.id,
                    personId: Value(decision.personId),
                    matchStatus: decision.matchStatus,
                    assignmentSource: Value(decision.assignmentSource),
                    similarityScore: Value(decision.similarityScore),
                    modelVersion: incoming.embeddingModelVersion,
                    reviewedAt: const Value(null),
                    createdAt: ts,
                  ),
                );
            persistedSummaries.add((
              faceIndex: incoming.faceIndex,
              matchStatus: decision.matchStatus,
              assignmentSource: decision.assignmentSource,
              personId: decision.personId,
              similarityScore: decision.similarityScore,
            ));
          }
        }
      } else {
        // Redo detection cleanly (or first/retry write) while carrying forward
        // any user-confirmed person assignments matching by bounding-box IoU
        // (and manual_user_tag fallback when boxes come from manual tagging).
        await (database.delete(database.detectedFaces)
              ..where((t) => t.photoId.equals(photoId)))
            .go();

        final usedSnapshots = <int>{};
        final matchedByFaceIdx = List<_ConfirmedAssignment?>.filled(
          faces.length,
          null,
        );

        // Pass 1: exact geometric IoU >= 0.5 matching
        for (var i = 0; i < faces.length; i++) {
          final matchedIdx = _findBestConfirmedMatch(
            face: faces[i],
            snapshots: confirmedSnapshots,
            used: usedSnapshots,
          );
          if (matchedIdx != null) {
            usedSnapshots.add(matchedIdx);
            matchedByFaceIdx[i] = confirmedSnapshots[matchedIdx];
          }
        }

        // Pass 2: carry forward unmatched manual_user_tag confirmations onto
        // remaining detected faces so manual pre-scan tags survive AI processing.
        for (var sIdx = 0; sIdx < confirmedSnapshots.length; sIdx++) {
          if (usedSnapshots.contains(sIdx)) continue;
          final snap = confirmedSnapshots[sIdx];
          if (snap.detectorVersion != 'manual_user_tag') continue;

          int? bestFaceIdx;
          var bestScore = double.negativeInfinity;
          for (var i = 0; i < faces.length; i++) {
            if (matchedByFaceIdx[i] != null) continue;
            final f = faces[i];
            final area = math.max(0.0, f.bboxRight - f.bboxLeft) *
                math.max(0.0, f.bboxBottom - f.bboxTop);
            final iou = _bboxIou(
              f.bboxLeft,
              f.bboxTop,
              f.bboxRight,
              f.bboxBottom,
              snap.bboxLeft,
              snap.bboxTop,
              snap.bboxRight,
              snap.bboxBottom,
            );
            final score = iou * 1000.0 + f.confidence + (area > 0 ? 0.01 : 0.0);
            if (score > bestScore) {
              bestScore = score;
              bestFaceIdx = i;
            }
          }
          if (bestFaceIdx != null) {
            usedSnapshots.add(sIdx);
            matchedByFaceIdx[bestFaceIdx] = snap;
          }
        }

        // If SCRFD detected 0 faces on a manually tagged photo, preserve the
        // manual confirmed links rather than dropping user-confirmed People.
        if (faces.isEmpty) {
          for (var sIdx = 0; sIdx < confirmedSnapshots.length; sIdx++) {
            final snap = confirmedSnapshots[sIdx];
            if (snap.detectorVersion != 'manual_user_tag') continue;
            await database.into(database.detectedFaces).insert(
                  DetectedFacesCompanion.insert(
                    id: snap.oldFaceId,
                    photoId: photoId,
                    faceIndex: Value(snap.faceIndex),
                    bboxLeft: snap.bboxLeft,
                    bboxTop: snap.bboxTop,
                    bboxRight: snap.bboxRight,
                    bboxBottom: snap.bboxBottom,
                    confidence: 1.0,
                    detectorVersion: 'manual_user_tag',
                    createdAt: ts,
                  ),
                );
            await database.into(database.faceRecognitionResults).insert(
                  FaceRecognitionResultsCompanion.insert(
                    id: 'res_${snap.oldFaceId}',
                    faceId: snap.oldFaceId,
                    personId: Value(snap.personId),
                    matchStatus: FaceMatchStatusValues.confirmed,
                    similarityScore: Value(snap.similarityScore),
                    modelVersion: 'manual_user_tag',
                    reviewedAt: Value(snap.reviewedAt),
                    createdAt: ts,
                  ),
                );
            persistedSummaries.add((
              faceIndex: snap.faceIndex,
              matchStatus: FaceMatchStatusValues.confirmed,
              assignmentSource: snap.assignmentSource,
              personId: snap.personId,
              similarityScore: snap.similarityScore,
            ));
          }
        }

        for (var i = 0; i < faces.length; i++) {
          final face = faces[i];
          final normed = normedEmbeddings[i];
          final faceId = '${photoId}_face_${face.faceIndex}';

          await database.into(database.detectedFaces).insert(
                DetectedFacesCompanion.insert(
                  id: faceId,
                  photoId: photoId,
                  faceIndex: Value(face.faceIndex),
                  bboxLeft: face.bboxLeft,
                  bboxTop: face.bboxTop,
                  bboxRight: face.bboxRight,
                  bboxBottom: face.bboxBottom,
                  confidence: face.confidence,
                  landmarksJson: Value(jsonEncode(face.landmarks)),
                  embeddingBlob: Value(encodeEmbeddingBlob(normed)),
                  detectorVersion: face.detectorVersion,
                  embeddingModelVersion: Value(face.embeddingModelVersion),
                  createdAt: ts,
                ),
              );

          final preserved = matchedByFaceIdx[i];
          if (preserved != null) {
            await (database.update(database.people)
                  ..where((t) => t.representativeFaceId.equals(preserved.oldFaceId)))
                .write(PeopleCompanion(representativeFaceId: Value(faceId)));
          }

          final decision = preserved == null
              ? _resolveDecisionForUnconfirmed(evaluations[i])
              : null;
          final resolvedPersonId =
              preserved != null ? preserved.personId : decision!.personId;
          final resolvedStatus = preserved != null
              ? FaceMatchStatusValues.confirmed
              : decision!.matchStatus;
          final resolvedSource = preserved != null
              ? preserved.assignmentSource
              : decision!.assignmentSource;
          final resolvedSimilarity = preserved != null
              ? preserved.similarityScore
              : decision!.similarityScore;

          if (preserved == null) {
            if (resolvedSource == FaceAssignmentSourceValues.autoConfirmed) {
              autoConfirmedCount++;
            } else if (resolvedStatus == FaceMatchStatusValues.suggested) {
              suggestedCount++;
            } else {
              unidentifiedCount++;
            }
          }

          await database.into(database.faceRecognitionResults).insert(
                FaceRecognitionResultsCompanion.insert(
                  id: 'res_$faceId',
                  faceId: faceId,
                  personId: Value(resolvedPersonId),
                  matchStatus: resolvedStatus,
                  assignmentSource: Value(resolvedSource),
                  similarityScore: Value(resolvedSimilarity),
                  modelVersion: face.embeddingModelVersion,
                  reviewedAt: Value(preserved?.reviewedAt),
                  createdAt: ts,
                ),
              );
          persistedSummaries.add((
            faceIndex: face.faceIndex,
            matchStatus: resolvedStatus,
            assignmentSource: resolvedSource,
            personId: resolvedPersonId,
            similarityScore: resolvedSimilarity,
          ));
        }
      }

      _beforeCommitHook?.call();

      await database.into(database.photoAiStates).insertOnConflictUpdate(
            PhotoAiStatesCompanion.insert(
              photoId: photoId,
              status: AiProcessingStatusValues.completed,
              faceCount: Value(faces.length),
              detectorVersion: detectorVersion,
              embeddingModelVersion: embeddingModelVersion,
              errorMessage: const Value(null),
              startedAt: Value(existing?.startedAt ?? ts),
              completedAt: Value(ts),
              updatedAt: ts,
            ),
          );
    });

    if (_isDebugBuild) {
      final log = debugLogSink ?? debugPrint;
      if (!didPersistWrite) {
        log(
          '[PixoraAI] persistence_skipped photo_id=${jsonEncode(photoId)} '
          'reason=already_completed',
        );
      } else {
        for (final summary in persistedSummaries) {
          final simText = summary.similarityScore != null
              ? summary.similarityScore!.toStringAsFixed(4)
              : 'none';
          log(
            '[PixoraAI] face_persisted photo_id=${jsonEncode(photoId)} '
            'face_index=${summary.faceIndex} '
            'final_match_status=${summary.matchStatus} '
            'assignment_source=${summary.assignmentSource} '
            'person_id=${summary.personId ?? 'none'} '
            'similarity=$simText',
          );
        }
        log(
          '[PixoraAI] persistence_complete photo_id=${jsonEncode(photoId)} '
          'ai_status=${AiProcessingStatusValues.completed} '
          'detected_faces=${faces.length} '
          'auto_confirmed=$autoConfirmedCount '
          'suggested=$suggestedCount '
          'unidentified=$unidentifiedCount',
        );
      }
    }

    return PhotoDetectionPersistenceSummary(
      skippedAlreadyCompleted: !didPersistWrite,
      autoConfirmedCount: autoConfirmedCount,
      suggestedCount: suggestedCount,
      unidentifiedCount: unidentifiedCount,
    );
  }

  /// Reads photos whose latest AI processing state is `failed`.
  Future<List<({ImportedPhoto photo, PhotoAiStateRow state})>>
      readFailedAiPhotos() async {
    final query = database.select(database.photoAiStates).join([
      innerJoin(
        database.importedPhotos,
        database.importedPhotos.id.equalsExp(database.photoAiStates.photoId),
      ),
    ])
      ..where(
        database.photoAiStates.status.equals(AiProcessingStatusValues.failed),
      )
      ..orderBy([OrderingTerm.desc(database.photoAiStates.updatedAt)]);

    final rows = await query.get();
    return [
      for (final row in rows)
        (
          photo: _importedRowToEntity(row.readTable(database.importedPhotos)),
          state: row.readTable(database.photoAiStates),
        ),
    ];
  }

  /// Marks [photoId] as failed without dropping prior completed photos or
  /// user-confirmed identity assignments.
  Future<void> markPhotoFailed({
    required String photoId,
    required String detectorVersion,
    required String embeddingModelVersion,
    required String errorMessage,
    DateTime? now,
  }) async {
    final ts = (now ?? DateTime.now()).toUtc();
    await database.transaction(() async {
      final existing = await readPhotoAiState(photoId);
      await database.into(database.photoAiStates).insertOnConflictUpdate(
            PhotoAiStatesCompanion.insert(
              photoId: photoId,
              status: AiProcessingStatusValues.failed,
              faceCount: Value(existing?.faceCount ?? 0),
              detectorVersion: detectorVersion,
              embeddingModelVersion: embeddingModelVersion,
              errorMessage: Value(errorMessage),
              startedAt: Value(existing?.startedAt),
              completedAt: const Value(null),
              updatedAt: ts,
            ),
          );
    });
  }

  /// Marks [photoId] as cancelled when a batch stops cooperatively.
  Future<void> markPhotoCancelled({
    required String photoId,
    required String detectorVersion,
    required String embeddingModelVersion,
    DateTime? now,
  }) async {
    final ts = (now ?? DateTime.now()).toUtc();
    await database.transaction(() async {
      final existing = await readPhotoAiState(photoId);
      // Never downgrade an already completed state to cancelled.
      if (existing != null &&
          existing.status == AiProcessingStatusValues.completed &&
          existing.detectorVersion == detectorVersion &&
          existing.embeddingModelVersion == embeddingModelVersion) {
        return;
      }
      await database.into(database.photoAiStates).insertOnConflictUpdate(
            PhotoAiStatesCompanion.insert(
              photoId: photoId,
              status: AiProcessingStatusValues.cancelled,
              faceCount: Value(existing?.faceCount ?? 0),
              detectorVersion: detectorVersion,
              embeddingModelVersion: embeddingModelVersion,
              errorMessage: const Value(null),
              startedAt: Value(existing?.startedAt),
              completedAt: const Value(null),
              updatedAt: ts,
            ),
          );
    });
  }

  static int? _findBestConfirmedMatch({
    required DetectedFaceRecord face,
    required List<_ConfirmedAssignment> snapshots,
    required Set<int> used,
  }) {
    var bestIdx = -1;
    var bestIou = 0.0;
    for (var i = 0; i < snapshots.length; i++) {
      if (used.contains(i)) continue;
      final s = snapshots[i];
      final iou = _bboxIou(
        face.bboxLeft,
        face.bboxTop,
        face.bboxRight,
        face.bboxBottom,
        s.bboxLeft,
        s.bboxTop,
        s.bboxRight,
        s.bboxBottom,
      );
      if (iou >= 0.5 && iou > bestIou) {
        bestIou = iou;
        bestIdx = i;
      }
    }
    return bestIdx >= 0 ? bestIdx : null;
  }

  static double _bboxIou(
    double ax1,
    double ay1,
    double ax2,
    double ay2,
    double bx1,
    double by1,
    double bx2,
    double by2,
  ) {
    final ix1 = math.max(ax1, bx1);
    final iy1 = math.max(ay1, by1);
    final ix2 = math.min(ax2, bx2);
    final iy2 = math.min(ay2, by2);
    final iw = math.max(0.0, ix2 - ix1);
    final ih = math.max(0.0, iy2 - iy1);
    final inter = iw * ih;
    final areaA = math.max(0.0, ax2 - ax1) * math.max(0.0, ay2 - ay1);
    final areaB = math.max(0.0, bx2 - bx1) * math.max(0.0, by2 - by1);
    final union = areaA + areaB - inter;
    return union > 0.0 ? inter / union : 0.0;
  }

  static ImportedPhoto _importedRowToEntity(ImportedPhotoRow row) {
    final sourceType = PhotoImportSourceType.values.firstWhere(
      (v) => v.name == row.sourceType,
      orElse: () => PhotoImportSourceType.filesAndFolders,
    );
    final status = PhotoProcessingStatus.values.firstWhere(
      (v) => v.name == row.processingStatus,
      orElse: () => PhotoProcessingStatus.imported,
    );
    return ImportedPhoto(
      id: row.id,
      sourceAssetId: row.sourceAssetId,
      sourceType: sourceType,
      displayName: row.displayName,
      capturedAt: row.capturedAt,
      width: row.width,
      height: row.height,
      thumbnailPath: row.thumbnailPath,
      sourceReference: row.sourceReference,
      isLimitedAccess: row.isLimitedAccess,
      importedAt: row.importedAt,
      processingStatus: status,
    );
  }

  /// Validates dimension (`512`), finiteness, and unit L2 normalization.
  static Float32List validateAndNormalizeEmbedding(Float32List embedding) {
    if (embedding.length != expectedEmbeddingDim) {
      throw ArgumentError(
        'Expected $expectedEmbeddingDim-D embedding, got ${embedding.length}.',
      );
    }
    var sumSq = 0.0;
    for (var i = 0; i < embedding.length; i++) {
      final v = embedding[i];
      if (!v.isFinite) {
        throw ArgumentError('Embedding contains non-finite value at index $i.');
      }
      sumSq += v * v;
    }
    final norm = math.sqrt(sumSq);
    if (norm <= 1e-12) {
      throw ArgumentError('Embedding norm must be non-zero.');
    }
    if ((norm - 1.0).abs() <= 1e-4) {
      return embedding;
    }
    final out = Float32List(expectedEmbeddingDim);
    for (var i = 0; i < expectedEmbeddingDim; i++) {
      out[i] = embedding[i] / norm;
    }
    return out;
  }

  /// Encodes a 512-D `Float32List` into little-endian 2048-byte `Uint8List`.
  static Uint8List encodeEmbeddingBlob(Float32List embedding) {
    final bd = ByteData(embedding.length * 4);
    for (var i = 0; i < embedding.length; i++) {
      bd.setFloat32(i * 4, embedding[i], Endian.little);
    }
    return bd.buffer.asUint8List();
  }

  /// Decodes a little-endian `Uint8List` blob back into `Float32List`.
  static Float32List decodeEmbeddingBlob(Uint8List blob) {
    if (blob.lengthInBytes % 4 != 0) {
      throw ArgumentError('Corrupt embedding blob length: ${blob.lengthInBytes}');
    }
    final count = blob.lengthInBytes ~/ 4;
    final bd = ByteData.sublistView(blob);
    final out = Float32List(count);
    for (var i = 0; i < count; i++) {
      out[i] = bd.getFloat32(i * 4, Endian.little);
    }
    return out;
  }
}
