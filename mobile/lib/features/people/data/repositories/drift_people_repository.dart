import 'dart:math';

import 'package:drift/drift.dart';
import 'package:pixora/core/database/app_database.dart';
import 'package:pixora/features/face_recognition/domain/entities/face_recognition_models.dart';
import 'package:pixora/features/people/domain/entities/person_cluster.dart';
import 'package:pixora/features/people/domain/repositories/people_repository.dart';
import 'package:pixora/features/photo_import/domain/entities/imported_photo.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_asset.dart';

/// SQLite-backed implementation of [PeopleRepository] reading/writing
/// `People`, `DetectedFaces`, `FaceRecognitionResults`, and `ImportedPhotos`.
class DriftPeopleRepository implements PeopleRepository {
  DriftPeopleRepository({required this.database});

  final AppDatabase database;
  final Random _random = Random();

  @override
  Future<PeopleLibraryState> loadPeopleLibrary() async {
    final peopleRows = await (database.select(database.people)
          ..where((t) => t.isHidden.equals(false))
          ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
        .get();

    final resultRows = await (database.select(database.faceRecognitionResults)
          ..where((t) => t.matchStatus.isNotIn(['dismissed', 'rejected'])))
        .get();
    final faceRows = await database.select(database.detectedFaces).get();
    final photoRows = await database.select(database.importedPhotos).get();

    final facesById = {for (final f in faceRows) f.id: f};
    final photosById = {
      for (final p in photoRows) p.id: _mapPhotoRow(p),
    };
    final peopleById = {for (final p in peopleRows) p.id: p};

    final named = <PersonCluster>[];
    final unidentified = <PersonCluster>[];

    for (final person in peopleRows) {
      final personResults = resultRows
          .where((r) => r.personId == person.id && r.matchStatus != 'suggested')
          .toList();
      final seenPhotoIds = <String>{};
      final clusterPhotos = <ImportedPhoto>[];
      var pendingCount = 0;

      for (final res in personResults) {
        if (res.matchStatus == 'pending' || res.matchStatus == 'unreviewed') {
          pendingCount++;
        }
        final face = facesById[res.faceId];
        if (face == null) continue;
        final photo = photosById[face.photoId];
        if (photo != null && seenPhotoIds.add(photo.id)) {
          clusterPhotos.add(photo);
        }
      }

      clusterPhotos.sort((a, b) => b.capturedAt.compareTo(a.capturedAt));

      String? repThumb;
      if (person.representativeFaceId != null) {
        final repFace = facesById[person.representativeFaceId!];
        if (repFace != null) {
          repThumb = photosById[repFace.photoId]?.thumbnailPath;
        }
      }
      repThumb ??=
          clusterPhotos.isNotEmpty ? clusterPhotos.first.thumbnailPath : null;

      final cluster = PersonCluster(
        id: person.id,
        displayName: person.displayName,
        isHidden: person.isHidden,
        photos: clusterPhotos,
        representativeThumbnailPath: repThumb,
        pendingCount: pendingCount,
      );

      final hasName =
          person.displayName != null && person.displayName!.trim().isNotEmpty;
      if (hasName && pendingCount == 0) {
        named.add(cluster);
      } else if (!hasName || pendingCount > 0) {
        unidentified.add(cluster);
        if (hasName) {
          named.add(cluster);
        }
      }
    }

    // Collect individual detected faces awaiting user review (`unidentified` or `suggested`)
    // without automatically inserting or creating People rows.
    final unidentifiedFaces = <UnidentifiedFaceCandidate>[];
    for (final res in resultRows) {
      final isPendingFace = res.matchStatus == 'unidentified' ||
          res.matchStatus == 'suggested' ||
          res.personId == null;
      if (!isPendingFace) continue;
      if (res.matchStatus == 'confirmed') continue;

      final face = facesById[res.faceId];
      if (face == null) continue;
      final photo = photosById[face.photoId];
      if (photo == null) continue;

      final suggestedPerson =
          res.personId != null ? peopleById[res.personId!] : null;
      unidentifiedFaces.add(
        UnidentifiedFaceCandidate(
          faceId: face.id,
          photoId: face.photoId,
          faceIndex: face.faceIndex,
          photoDisplayName: photo.displayName,
          capturedAt: photo.capturedAt,
          confidence: face.confidence,
          matchStatus: res.matchStatus,
          thumbnailPath: photo.thumbnailPath,
          originalPath: photo.sourceType == PhotoImportSourceType.photoLibrary
              ? null
              : photo.sourceReference,
          photoWidth: photo.width,
          photoHeight: photo.height,
          bboxLeft: face.bboxLeft,
          bboxTop: face.bboxTop,
          bboxRight: face.bboxRight,
          bboxBottom: face.bboxBottom,
          suggestedPersonId: res.personId,
          suggestedPersonName: suggestedPerson?.displayName,
          similarityScore: res.similarityScore,
        ),
      );
    }

    unidentifiedFaces.sort((a, b) {
      final dateCmp = b.capturedAt.compareTo(a.capturedAt);
      return dateCmp != 0 ? dateCmp : a.faceIndex.compareTo(b.faceIndex);
    });

    return PeopleLibraryState(
      namedPeople: named,
      unidentifiedClusters: unidentified,
      unidentifiedFaces: unidentifiedFaces,
    );
  }

  @override
  Future<List<PersonCluster>> getPeopleForPhoto(String photoId) async {
    final faces = await (database.select(database.detectedFaces)
          ..where((t) => t.photoId.equals(photoId)))
        .get();
    if (faces.isEmpty) return const [];

    final faceIds = faces.map((f) => f.id).toSet();
    final results = await (database.select(database.faceRecognitionResults)
          ..where(
            (t) =>
                t.faceId.isIn(faceIds) &
                t.personId.isNotNull() &
                t.matchStatus.equals('confirmed'),
          ))
        .get();
    final personIds = results.map((r) => r.personId!).toSet();
    if (personIds.isEmpty) return const [];

    final library = await loadPeopleLibrary();
    final result = <PersonCluster>[];
    for (final pid in personIds) {
      final cluster = library.findById(pid);
      if (cluster != null) {
        result.add(cluster);
      }
    }
    return result;
  }

  @override
  Future<List<PhotoFaceTag>> getDetectedFacesForPhoto(String photoId) async {
    final photoRow = await (database.select(database.importedPhotos)
          ..where((t) => t.id.equals(photoId))
          ..limit(1))
        .getSingleOrNull();
    final faces = await (database.select(database.detectedFaces)
          ..where((t) => t.photoId.equals(photoId))
          ..orderBy([(t) => OrderingTerm.asc(t.faceIndex)]))
        .get();
    if (faces.isEmpty) return const [];

    final faceIds = faces.map((f) => f.id).toSet();
    final results = await (database.select(database.faceRecognitionResults)
          ..where((t) => t.faceId.isIn(faceIds)))
        .get();
    final resultsByFaceId = {for (final r in results) r.faceId: r};

    final peopleRows = await (database.select(database.people)
          ..where((t) => t.isHidden.equals(false)))
        .get();
    final peopleById = {for (final p in peopleRows) p.id: p};

    final originalPath = photoRow != null &&
            photoRow.sourceType != PhotoImportSourceType.photoLibrary.name
        ? photoRow.sourceReference
        : null;

    return [
      for (final face in faces)
        () {
          final res = resultsByFaceId[face.id];
          final person =
              res?.personId != null ? peopleById[res!.personId!] : null;
          return PhotoFaceTag(
            faceId: face.id,
            photoId: face.photoId,
            faceIndex: face.faceIndex,
            matchStatus: res?.matchStatus ?? 'unidentified',
            personId: person?.id ?? res?.personId,
            personName: person?.displayName,
            thumbnailPath: photoRow?.thumbnailPath,
            originalPath: originalPath,
            photoWidth: photoRow?.width ?? 0,
            photoHeight: photoRow?.height ?? 0,
            bboxLeft: face.bboxLeft,
            bboxTop: face.bboxTop,
            bboxRight: face.bboxRight,
            bboxBottom: face.bboxBottom,
          );
        }(),
    ];
  }

  @override
  Future<void> renamePerson({
    required String personId,
    required String newName,
  }) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return;
    final now = DateTime.now().toUtc();

    await database.transaction(() async {
      await (database.update(database.people)
            ..where((t) => t.id.equals(personId)))
          .write(
        PeopleCompanion(
          displayName: Value(trimmed),
          updatedAt: Value(now),
        ),
      );

      await (database.update(database.faceRecognitionResults)
            ..where((t) => t.personId.equals(personId)))
          .write(
        FaceRecognitionResultsCompanion(
          matchStatus: const Value('confirmed'),
          reviewedAt: Value(now),
        ),
      );
    });
  }

  @override
  Future<void> mergePeople({
    required String targetPersonId,
    required List<String> sourcePersonIds,
  }) async {
    final toMerge =
        sourcePersonIds.where((id) => id != targetPersonId).toList();
    if (toMerge.isEmpty) return;
    final now = DateTime.now().toUtc();

    await database.transaction(() async {
      await (database.update(database.faceRecognitionResults)
            ..where((t) => t.personId.isIn(toMerge)))
          .write(
        FaceRecognitionResultsCompanion(
          personId: Value(targetPersonId),
          matchStatus: const Value('confirmed'),
          reviewedAt: Value(now),
        ),
      );

      await (database.delete(database.people)
            ..where((t) => t.id.isIn(toMerge)))
          .go();

      await (database.update(database.people)
            ..where((t) => t.id.equals(targetPersonId)))
          .write(PeopleCompanion(updatedAt: Value(now)));
    });
  }

  @override
  Future<String> splitPersonPhotos({
    required String sourcePersonId,
    required Set<String> photoIdsToMove,
  }) async {
    final now = DateTime.now().toUtc();
    final newPersonId = _newId('person');

    await database.transaction(() async {
      final facesForMovedPhotos = await (database.select(database.detectedFaces)
            ..where((t) => t.photoId.isIn(photoIdsToMove)))
          .get();
      final faceIds = facesForMovedPhotos.map((f) => f.id).toSet();

      await database.into(database.people).insert(
            PeopleCompanion.insert(
              id: newPersonId,
              displayName: const Value(null),
              representativeFaceId: Value(
                facesForMovedPhotos.isNotEmpty
                    ? facesForMovedPhotos.first.id
                    : null,
              ),
              createdAt: now,
              updatedAt: now,
            ),
          );

      if (faceIds.isNotEmpty) {
        await (database.update(database.faceRecognitionResults)
              ..where(
                (t) =>
                    t.personId.equals(sourcePersonId) & t.faceId.isIn(faceIds),
              ))
            .write(
          FaceRecognitionResultsCompanion(
            personId: Value(newPersonId),
            matchStatus: const Value('confirmed'),
            reviewedAt: Value(now),
          ),
        );
      }

      await (database.update(database.people)
            ..where((t) => t.id.equals(sourcePersonId)))
          .write(PeopleCompanion(updatedAt: Value(now)));
    });

    return newPersonId;
  }

  @override
  Future<String> assignPersonToPhoto({
    required String photoId,
    String? faceId,
    String? targetPersonId,
    String? newPersonName,
    String? currentPersonId,
  }) async {
    final now = DateTime.now().toUtc();
    var resolvedPersonId = targetPersonId;

    await database.transaction(() async {
      if (resolvedPersonId == null &&
          newPersonName != null &&
          newPersonName.trim().isNotEmpty) {
        resolvedPersonId = _newId('person');
        await database.into(database.people).insert(
              PeopleCompanion.insert(
                id: resolvedPersonId!,
                displayName: Value(newPersonName.trim()),
                representativeFaceId: Value(faceId),
                createdAt: now,
                updatedAt: now,
              ),
            );
      }

      if (resolvedPersonId == null) return;

      final faces = await (database.select(database.detectedFaces)
            ..where((t) => t.photoId.equals(photoId))
            ..orderBy([(t) => OrderingTerm.asc(t.faceIndex)]))
          .get();

      if (faces.isNotEmpty) {
        final targetFaceId = faceId ?? faces.first.id;
        final faceIds = faces.map((f) => f.id).toSet();
        if (faceId == null && currentPersonId != null) {
          await (database.update(database.faceRecognitionResults)
                ..where(
                  (t) =>
                      t.faceId.isIn(faceIds) &
                      t.personId.equals(currentPersonId),
                ))
              .write(
            FaceRecognitionResultsCompanion(
              personId: Value(resolvedPersonId),
              matchStatus: const Value('confirmed'),
              assignmentSource:
                  const Value(FaceAssignmentSourceValues.userConfirmed),
              reviewedAt: Value(now),
            ),
          );
        } else {
          final existingResult =
              await (database.select(database.faceRecognitionResults)
                    ..where((t) => t.faceId.equals(targetFaceId))
                    ..limit(1))
                  .getSingleOrNull();
          if (existingResult != null) {
            await (database.update(database.faceRecognitionResults)
                  ..where((t) => t.id.equals(existingResult.id)))
                .write(
              FaceRecognitionResultsCompanion(
                personId: Value(resolvedPersonId),
                matchStatus: const Value('confirmed'),
                assignmentSource:
                    const Value(FaceAssignmentSourceValues.userConfirmed),
                reviewedAt: Value(now),
              ),
            );
          } else {
            await database.into(database.faceRecognitionResults).insert(
                  FaceRecognitionResultsCompanion.insert(
                    id: _newId('res'),
                    faceId: targetFaceId,
                    personId: Value(resolvedPersonId),
                    matchStatus: 'confirmed',
                    assignmentSource: const Value(
                      FaceAssignmentSourceValues.userConfirmed,
                    ),
                    modelVersion: 'manual_user_tag',
                    reviewedAt: Value(now),
                    createdAt: now,
                  ),
                );
          }
        }
      } else {
        // Explicit user-triggered tag on a photo without prior AI boxes.
        // Store coordinates in image pixel space when photo dimensions are known
        // so subsequent SCRFD reprocessing aligns coordinate spaces cleanly.
        final photoRow = await (database.select(database.importedPhotos)
              ..where((t) => t.id.equals(photoId))
              ..limit(1))
            .getSingleOrNull();
        final w = (photoRow?.width ?? 0) > 0 ? photoRow!.width.toDouble() : 1.0;
        final h = (photoRow?.height ?? 0) > 0 ? photoRow!.height.toDouble() : 1.0;

        final manualFaceId = _newId('face');
        await database.into(database.detectedFaces).insert(
              DetectedFacesCompanion.insert(
                id: manualFaceId,
                photoId: photoId,
                bboxLeft: 0.2 * w,
                bboxTop: 0.2 * h,
                bboxRight: 0.8 * w,
                bboxBottom: 0.8 * h,
                confidence: 1.0,
                detectorVersion: 'manual_user_tag',
                createdAt: now,
              ),
            );
        await database.into(database.faceRecognitionResults).insert(
              FaceRecognitionResultsCompanion.insert(
                id: _newId('res'),
                faceId: manualFaceId,
                personId: Value(resolvedPersonId),
                matchStatus: 'confirmed',
                assignmentSource:
                    const Value(FaceAssignmentSourceValues.userConfirmed),
                modelVersion: 'manual_user_tag',
                reviewedAt: Value(now),
                createdAt: now,
              ),
            );
      }

      await (database.update(database.people)
            ..where((t) => t.id.equals(resolvedPersonId!)))
          .write(PeopleCompanion(updatedAt: Value(now)));
    });

    return resolvedPersonId ?? '';
  }

  @override
  Future<String> confirmFaceAssignment({
    required String faceId,
    String? targetPersonId,
    String? newPersonName,
  }) async {
    final face = await (database.select(database.detectedFaces)
          ..where((t) => t.id.equals(faceId))
          ..limit(1))
        .getSingleOrNull();
    if (face == null) return '';
    return assignPersonToPhoto(
      photoId: face.photoId,
      faceId: faceId,
      targetPersonId: targetPersonId,
      newPersonName: newPersonName,
    );
  }

  @override
  Future<void> markFaceUnidentified({required String faceId}) async {
    final now = DateTime.now().toUtc();
    await database.transaction(() async {
      await (database.update(database.faceRecognitionResults)
            ..where((t) => t.faceId.equals(faceId)))
          .write(
        FaceRecognitionResultsCompanion(
          personId: const Value(null),
          matchStatus: const Value(FaceMatchStatusValues.unidentified),
          assignmentSource: const Value(FaceAssignmentSourceValues.unassigned),
          similarityScore: const Value(null),
          reviewedAt: Value(now),
        ),
      );
    });
  }

  @override
  Future<void> dismissFaceGroup({
    String? personId,
    String? photoId,
    String? faceId,
  }) async {
    final now = DateTime.now().toUtc();
    await database.transaction(() async {
      if (faceId != null) {
        await (database.update(database.faceRecognitionResults)
              ..where((t) => t.faceId.equals(faceId)))
            .write(
          FaceRecognitionResultsCompanion(
            matchStatus: const Value('dismissed'),
            assignmentSource:
                const Value(FaceAssignmentSourceValues.dismissed),
            reviewedAt: Value(now),
          ),
        );
      } else if (personId != null) {
        await (database.update(database.faceRecognitionResults)
              ..where((t) => t.personId.equals(personId)))
            .write(
          FaceRecognitionResultsCompanion(
            matchStatus: const Value('dismissed'),
            reviewedAt: Value(now),
          ),
        );
        await (database.update(database.people)
              ..where((t) => t.id.equals(personId)))
            .write(
          PeopleCompanion(
            isHidden: const Value(true),
            updatedAt: Value(now),
          ),
        );
      } else if (photoId != null) {
        final faces = await (database.select(database.detectedFaces)
              ..where((t) => t.photoId.equals(photoId)))
            .get();
        if (faces.isNotEmpty) {
          final ids = faces.map((f) => f.id).toSet();
          await (database.update(database.faceRecognitionResults)
                ..where((t) => t.faceId.isIn(ids)))
              .write(
            FaceRecognitionResultsCompanion(
              matchStatus: const Value('dismissed'),
              reviewedAt: Value(now),
            ),
          );
        }
      }
    });
  }

  @override
  Future<void> resetAllFaceData() async {
    await database.transaction(() async {
      await database.delete(database.faceRecognitionResults).go();
      await database.delete(database.detectedFaces).go();
      await database.delete(database.people).go();
      await database.delete(database.photoAiStates).go();
    });
  }

  String _newId(String prefix) {
    final suffix = _random.nextInt(0xFFFFFF).toRadixString(16).padLeft(6, '0');
    return '${prefix}_${DateTime.now().microsecondsSinceEpoch}_$suffix';
  }

  ImportedPhoto _mapPhotoRow(ImportedPhotoRow row) {
    return ImportedPhoto(
      id: row.id,
      sourceAssetId: row.sourceAssetId,
      sourceType: PhotoImportSourceType.values.firstWhere(
        (e) => e.name == row.sourceType,
        orElse: () => PhotoImportSourceType.photoLibrary,
      ),
      displayName: row.displayName,
      capturedAt: row.capturedAt,
      width: row.width,
      height: row.height,
      thumbnailPath: row.thumbnailPath,
      sourceReference: row.sourceReference,
      isLimitedAccess: row.isLimitedAccess,
      importedAt: row.importedAt,
      processingStatus: PhotoProcessingStatus.values.firstWhere(
        (e) => e.name == row.processingStatus,
        orElse: () => PhotoProcessingStatus.imported,
      ),
    );
  }
}
