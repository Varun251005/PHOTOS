import 'dart:convert';
import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:pixora/core/database/app_database.dart';
import 'package:pixora/features/face_recognition/data/datasources/face_detection_store.dart';
import 'package:pixora/features/face_recognition/domain/entities/face_recognition_models.dart';

/// Final recognition decision outcome produced by [CosineIdentityMatcher].
enum MatchDecisionOutcome {
  autoConfirmed,
  suggested,
  unidentified,
}

/// Rejection reason explaining why a candidate identity was not promoted to a
/// `'suggested'` or `'confirmed'` match.
enum MatchDecisionRejectionReason {
  nullThreshold,
  insufficientSimilarity,
  ambiguousMargin,
  tie,
  missingReferences;

  String get wireName => switch (this) {
        MatchDecisionRejectionReason.nullThreshold => 'null_threshold',
        MatchDecisionRejectionReason.insufficientSimilarity =>
          'insufficient_similarity',
        MatchDecisionRejectionReason.ambiguousMargin => 'ambiguous_margin',
        MatchDecisionRejectionReason.tie => 'tie',
        MatchDecisionRejectionReason.missingReferences => 'missing_references',
      };
}

/// Candidate identity returned by [CosineIdentityMatcher].
///
/// Represents a **suggested** match (`match_status = 'suggested'`) requiring
/// explicit user confirmation before modifying confirmed People albums.
class IdentityMatchCandidate {
  const IdentityMatchCandidate({
    required this.personId,
    required this.similarity,
    required this.exemplarCount,
  });

  final String personId;
  final double similarity;
  final int exemplarCount;
}

/// Aggregated unit-normalized reference centroid for one confirmed person.
class ConfirmedPersonReference {
  const ConfirmedPersonReference({
    required this.personId,
    required this.displayName,
    required this.centroid,
    required this.exemplarCount,
  });

  final String personId;
  final String? displayName;
  final Float32List centroid;
  final int exemplarCount;
}

/// Confirmed identity references loaded from Drift for a single model version.
class ConfirmedReferenceBundle {
  const ConfirmedReferenceBundle({
    required this.referencesByPersonId,
    required this.validReferenceEmbeddingsCount,
  });

  final Map<String, ConfirmedPersonReference> referencesByPersonId;
  final int validReferenceEmbeddingsCount;

  int get confirmedIdentitiesCount => referencesByPersonId.length;
}

/// Independent candidate scoring + threshold decision output for one query face.
///
/// Always separates candidate similarity scoring from threshold acceptance so
/// diagnostics can observe best candidate & cosine similarity even when
/// [acceptedSuggestion] is `null` (for example because the threshold is `null`).
class IdentityEvaluationResult {
  const IdentityEvaluationResult({
    required this.faceIndex,
    required this.bestCandidatePersonId,
    required this.bestCandidateDisplayName,
    required this.bestSimilarity,
    required this.bestExemplarCount,
    required this.acceptedSuggestion,
    required this.rejectionReason,
    this.secondBestCandidatePersonId,
    this.secondBestCandidateDisplayName,
    this.secondBestSimilarity,
    this.candidateMargin,
    this.outcome = MatchDecisionOutcome.unidentified,
  });

  final int faceIndex;
  final String? bestCandidatePersonId;
  final String? bestCandidateDisplayName;
  final double? bestSimilarity;
  final String? secondBestCandidatePersonId;
  final String? secondBestCandidateDisplayName;
  final double? secondBestSimilarity;
  final double? candidateMargin;
  final int bestExemplarCount;
  final IdentityMatchCandidate? acceptedSuggestion;
  final MatchDecisionRejectionReason? rejectionReason;
  final MatchDecisionOutcome outcome;

  bool get isAutoConfirmed =>
      outcome == MatchDecisionOutcome.autoConfirmed &&
      acceptedSuggestion != null;
  bool get isAccepted => acceptedSuggestion != null;
}

/// Full batch evaluation containing reference counts and per-face decisions.
class BatchMatchingEvaluation {
  const BatchMatchingEvaluation({
    required this.confirmedIdentitiesCount,
    required this.validReferenceEmbeddingsCount,
    required this.evaluatedFacesCount,
    required this.similarityThreshold,
    required this.faceEvaluations,
  });

  final int confirmedIdentitiesCount;
  final int validReferenceEmbeddingsCount;
  final int evaluatedFacesCount;
  final double? similarityThreshold;
  final List<IdentityEvaluationResult> faceEvaluations;

  List<IdentityMatchCandidate?> get acceptedSuggestions => [
        for (final eval in faceEvaluations) eval.acceptedSuggestion,
      ];
}

/// On-device ArcFace identity matcher comparing 512-D normalized embeddings
/// against confirmed `People` reference identities.
///
/// ### Matching Strategy — Normalized Centroids
/// Reference embeddings are retrieved exclusively from `face_recognition_results`
/// with `match_status = 'confirmed'` and `person_id IS NOT NULL` (joined to
/// non-hidden `people` and `detected_faces` matching the active
/// `embeddingModelVersion`). For each confirmed person, all valid 512-D
/// unit-normalized exemplar vectors are averaged and re-normalized to a unit
/// L2 **normalized centroid**. Query faces are compared against each person's
/// centroid via dot-product cosine similarity in `[-1.0, 1.0]`.
///
/// Centroid matching reduces sensitivity to single-photo pose/lighting
/// outliers while remaining `O(|People|)` per detected face.
class CosineIdentityMatcher {
  CosineIdentityMatcher({
    required this.database,
    bool? isDebugBuildOverride,
    this.debugLogSink,
  }) : _isDebugBuild = isDebugBuildOverride ?? kDebugMode;

  static const int embeddingDim = DriftFaceDetectionStore.expectedEmbeddingDim;
  static const double _tieEpsilon = 1e-9;

  final AppDatabase database;
  final bool _isDebugBuild;
  final void Function(String message)? debugLogSink;

  /// Validates [embedding] (512-D, finite, non-zero norm) and returns a unit L2
  /// vector using [DriftFaceDetectionStore.validateAndNormalizeEmbedding].
  static Float32List validateAndNormalize(Float32List embedding) {
    return DriftFaceDetectionStore.validateAndNormalizeEmbedding(embedding);
  }

  /// Computes a unit L2-normalized centroid from one or more 512-D [embeddings].
  static Float32List computeNormalizedCentroid(List<Float32List> embeddings) {
    if (embeddings.isEmpty) {
      throw ArgumentError('Cannot compute centroid from zero embeddings.');
    }

    final acc = Float64List(embeddingDim);
    for (final raw in embeddings) {
      final normed = validateAndNormalize(raw);
      for (var i = 0; i < embeddingDim; i++) {
        acc[i] += normed[i];
      }
    }

    var sumSq = 0.0;
    for (var i = 0; i < embeddingDim; i++) {
      sumSq += acc[i] * acc[i];
    }
    final norm = math.sqrt(sumSq);
    if (!norm.isFinite || norm <= 1e-12) {
      throw ArgumentError('Centroid embedding norm must be finite and non-zero.');
    }

    final out = Float32List(embeddingDim);
    for (var i = 0; i < embeddingDim; i++) {
      out[i] = acc[i] / norm;
    }
    return out;
  }

  /// Computes geometric cosine similarity in `[-1.0, 1.0]` between two valid
  /// 512-D embeddings. Rejects wrong dimension, NaN, infinity, and zero norm.
  static double cosineSimilarity(Float32List a, Float32List b) {
    final va = validateAndNormalize(a);
    final vb = validateAndNormalize(b);
    var dot = 0.0;
    for (var i = 0; i < embeddingDim; i++) {
      dot += va[i] * vb[i];
    }
    return dot.clamp(-1.0, 1.0).toDouble();
  }

  /// Scores [queryEmbedding] against raw [referencesByPersonId] exemplars and
  /// evaluates the suggestion decision independently.
  static IdentityEvaluationResult evaluateAgainstReferences({
    required Float32List queryEmbedding,
    required Map<String, List<Float32List>> referencesByPersonId,
    required double? similarityThreshold,
    double? suggestionThreshold,
    double? autoConfirmSimilarityThreshold,
    double? autoConfirmMargin,
    bool allowAutoConfirm = false,
    Map<String, String?> displayNamesByPersonId = const {},
    int faceIndex = 0,
  }) {
    final normedQuery = validateAndNormalize(queryEmbedding);
    _validateThreshold(similarityThreshold);
    _validateThreshold(suggestionThreshold);
    _validateThreshold(autoConfirmSimilarityThreshold);

    final refs = <String, ConfirmedPersonReference>{};
    for (final entry in referencesByPersonId.entries) {
      if (entry.value.isEmpty) continue;
      refs[entry.key] = ConfirmedPersonReference(
        personId: entry.key,
        displayName: displayNamesByPersonId[entry.key],
        centroid: computeNormalizedCentroid(entry.value),
        exemplarCount: entry.value.length,
      );
    }

    return _evaluateFromReferences(
      faceIndex: faceIndex,
      normedQuery: normedQuery,
      referencesByPersonId: refs,
      similarityThreshold: similarityThreshold,
      suggestionThreshold: suggestionThreshold,
      autoConfirmSimilarityThreshold: autoConfirmSimilarityThreshold,
      autoConfirmMargin: autoConfirmMargin,
      allowAutoConfirm: allowAutoConfirm,
    );
  }

  /// Evaluates [queryEmbedding] against raw [referencesByPersonId] exemplars
  /// using normalized centroids per person.
  ///
  /// Returns `null` immediately when [similarityThreshold] is `null`.
  static IdentityMatchCandidate? matchAgainstReferences({
    required Float32List queryEmbedding,
    required Map<String, List<Float32List>> referencesByPersonId,
    required double? similarityThreshold,
  }) {
    return evaluateAgainstReferences(
      queryEmbedding: queryEmbedding,
      referencesByPersonId: referencesByPersonId,
      similarityThreshold: similarityThreshold,
    ).acceptedSuggestion;
  }

  /// Loads unit-normalized centroids and reference counts grouped by
  /// `person_id` strictly from `face_recognition_results.match_status = 'confirmed'`
  /// rows with matching [embeddingModelVersion].
  Future<ConfirmedReferenceBundle> loadConfirmedReferenceBundle({
    required String embeddingModelVersion,
    String? excludePhotoId,
  }) async {
    if (embeddingModelVersion.trim().isEmpty) {
      return const ConfirmedReferenceBundle(
        referencesByPersonId: {},
        validReferenceEmbeddingsCount: 0,
      );
    }

    final activePeople = await (database.select(database.people)
          ..where((t) => t.isHidden.equals(false)))
        .get();
    final activeNamesById = {
      for (final p in activePeople) p.id: p.displayName,
    };
    if (activeNamesById.isEmpty) {
      return const ConfirmedReferenceBundle(
        referencesByPersonId: {},
        validReferenceEmbeddingsCount: 0,
      );
    }

    final confirmedResults = await (database.select(
      database.faceRecognitionResults,
    )..where(
            (t) =>
                t.matchStatus.equals(FaceMatchStatusValues.confirmed) &
                t.personId.isIn(activeNamesById.keys.toList()),
          ))
        .get();
    if (confirmedResults.isEmpty) {
      return const ConfirmedReferenceBundle(
        referencesByPersonId: {},
        validReferenceEmbeddingsCount: 0,
      );
    }

    final personByFaceId = <String, String>{};
    for (final res in confirmedResults) {
      final pid = res.personId;
      if (pid != null && pid.isNotEmpty) {
        personByFaceId[res.faceId] = pid;
      }
    }
    if (personByFaceId.isEmpty) {
      return const ConfirmedReferenceBundle(
        referencesByPersonId: {},
        validReferenceEmbeddingsCount: 0,
      );
    }

    final faceQuery = database.select(database.detectedFaces)
      ..where(
        (t) =>
            t.id.isIn(personByFaceId.keys.toList()) &
            t.embeddingModelVersion.equals(embeddingModelVersion) &
            t.embeddingBlob.isNotNull(),
      );
    if (excludePhotoId != null) {
      faceQuery.where((t) => t.photoId.isNotValue(excludePhotoId));
    }

    final refFaces = await faceQuery.get();
    if (refFaces.isEmpty) {
      return const ConfirmedReferenceBundle(
        referencesByPersonId: {},
        validReferenceEmbeddingsCount: 0,
      );
    }

    final groupedVectors = <String, List<Float32List>>{};
    var validEmbeddingsCount = 0;
    for (final face in refFaces) {
      final personId = personByFaceId[face.id];
      final blob = face.embeddingBlob;
      if (personId == null || blob == null) continue;
      try {
        final decoded = DriftFaceDetectionStore.decodeEmbeddingBlob(blob);
        final normed = validateAndNormalize(decoded);
        groupedVectors.putIfAbsent(personId, () => <Float32List>[]).add(normed);
        validEmbeddingsCount++;
      } catch (_) {
        // Ignore malformed legacy/corrupt stored reference blobs safely.
      }
    }

    final references = <String, ConfirmedPersonReference>{};
    for (final entry in groupedVectors.entries) {
      try {
        references[entry.key] = ConfirmedPersonReference(
          personId: entry.key,
          displayName: activeNamesById[entry.key],
          centroid: computeNormalizedCentroid(entry.value),
          exemplarCount: entry.value.length,
        );
      } catch (_) {
        // Ignore degenerate zero-norm centroid safely.
      }
    }
    return ConfirmedReferenceBundle(
      referencesByPersonId: references,
      validReferenceEmbeddingsCount: validEmbeddingsCount,
    );
  }

  /// Loads unit-normalized centroids grouped by `person_id` strictly from
  /// `face_recognition_results.match_status = 'confirmed'` rows with matching
  /// [embeddingModelVersion].
  Future<Map<String, ({Float32List vector, int count})>>
      loadConfirmedPersonCentroids({
    required String embeddingModelVersion,
    String? excludePhotoId,
  }) async {
    final bundle = await loadConfirmedReferenceBundle(
      embeddingModelVersion: embeddingModelVersion,
      excludePhotoId: excludePhotoId,
    );
    return {
      for (final entry in bundle.referencesByPersonId.entries)
        entry.key: (vector: entry.value.centroid, count: entry.value.exemplarCount),
    };
  }

  /// Evaluates all [queryEmbeddings] against confirmed reference identities,
  /// separating candidate similarity scoring from the [similarityThreshold]
  /// acceptance decision.
  ///
  /// When [similarityThreshold] is `null`, best candidates and similarities are
  /// still scored and available for diagnostics while every
  /// [IdentityEvaluationResult.acceptedSuggestion] stays `null` with
  /// [MatchDecisionRejectionReason.nullThreshold] (or `missingReferences` / `tie`).
  Future<BatchMatchingEvaluation> evaluateBatchAgainstConfirmed({
    required List<Float32List> queryEmbeddings,
    required String embeddingModelVersion,
    required double? similarityThreshold,
    double? suggestionThreshold,
    double? autoConfirmSimilarityThreshold,
    double? autoConfirmMargin,
    bool allowAutoConfirm = false,
    String? excludePhotoId,
  }) async {
    final normedQueries = queryEmbeddings.map(validateAndNormalize).toList();
    _validateThreshold(similarityThreshold);
    _validateThreshold(suggestionThreshold);
    _validateThreshold(autoConfirmSimilarityThreshold);

    final bundle = await loadConfirmedReferenceBundle(
      embeddingModelVersion: embeddingModelVersion,
      excludePhotoId: excludePhotoId,
    );

    final evaluations = [
      for (var i = 0; i < normedQueries.length; i++)
        _evaluateFromReferences(
          faceIndex: i,
          normedQuery: normedQueries[i],
          referencesByPersonId: bundle.referencesByPersonId,
          similarityThreshold: similarityThreshold,
          suggestionThreshold: suggestionThreshold,
          autoConfirmSimilarityThreshold: autoConfirmSimilarityThreshold,
          autoConfirmMargin: autoConfirmMargin,
          allowAutoConfirm: allowAutoConfirm,
        ),
    ];

    final result = BatchMatchingEvaluation(
      confirmedIdentitiesCount: bundle.confirmedIdentitiesCount,
      validReferenceEmbeddingsCount: bundle.validReferenceEmbeddingsCount,
      evaluatedFacesCount: normedQueries.length,
      similarityThreshold: suggestionThreshold ?? similarityThreshold,
      faceEvaluations: evaluations,
    );

    _emitBatchDiagnostics(
      evaluation: result,
      photoTag: excludePhotoId ?? 'batch',
    );
    return result;
  }

  /// Finds the best matching confirmed person for a single [queryEmbedding].
  ///
  /// Returns `null` when [similarityThreshold] is `null`, when no confirmed
  /// references exist for [embeddingModelVersion], or when no candidate meets
  /// [similarityThreshold] unambiguously.
  Future<IdentityMatchCandidate?> findBestConfirmedMatch({
    required Float32List queryEmbedding,
    required String embeddingModelVersion,
    required double? similarityThreshold,
    String? excludePhotoId,
  }) async {
    final results = await matchBatchAgainstConfirmed(
      queryEmbeddings: [queryEmbedding],
      embeddingModelVersion: embeddingModelVersion,
      similarityThreshold: similarityThreshold,
      excludePhotoId: excludePhotoId,
    );
    return results.single;
  }

  /// Matches all [queryEmbeddings] using one query of confirmed centroids for
  /// [embeddingModelVersion].
  Future<List<IdentityMatchCandidate?>> matchBatchAgainstConfirmed({
    required List<Float32List> queryEmbeddings,
    required String embeddingModelVersion,
    required double? similarityThreshold,
    String? excludePhotoId,
  }) async {
    if (queryEmbeddings.isEmpty) return const [];
    final normedQueries = queryEmbeddings.map(validateAndNormalize).toList();
    _validateThreshold(similarityThreshold);

    final evaluation = await evaluateBatchAgainstConfirmed(
      queryEmbeddings: normedQueries,
      embeddingModelVersion: embeddingModelVersion,
      similarityThreshold: similarityThreshold,
      excludePhotoId: excludePhotoId,
    );
    return evaluation.acceptedSuggestions;
  }

  void _emitBatchDiagnostics({
    required BatchMatchingEvaluation evaluation,
    required String photoTag,
  }) {
    if (!_isDebugBuild) return;
    final log = debugLogSink ?? debugPrint;
    final thresholdText = evaluation.similarityThreshold != null
        ? evaluation.similarityThreshold!.toStringAsFixed(4)
        : 'null';
    log(
      '[PixoraAI] matcher_batch photo_id=${jsonEncode(photoTag)} '
      'confirmed_identities=${evaluation.confirmedIdentitiesCount} '
      'valid_reference_embeddings=${evaluation.validReferenceEmbeddingsCount} '
      'evaluated_faces=${evaluation.evaluatedFacesCount} '
      'threshold=$thresholdText',
    );

    for (final face in evaluation.faceEvaluations) {
      final candidateNameText = face.bestCandidateDisplayName != null
          ? jsonEncode(face.bestCandidateDisplayName)
          : 'none';
      final similarityText = face.bestSimilarity != null
          ? face.bestSimilarity!.toStringAsFixed(4)
          : 'none';
      final decisionText = face.isAccepted ? 'accepted' : 'rejected';
      final reasonText = face.rejectionReason?.wireName ?? 'none';

      log(
        '[PixoraAI] matcher_face photo_id=${jsonEncode(photoTag)} '
        'face_index=${face.faceIndex} '
        'candidate_person_id=${face.bestCandidatePersonId ?? 'none'} '
        'candidate_name=$candidateNameText '
        'similarity=$similarityText '
        'decision=$decisionText '
        'reason=$reasonText',
      );
    }
  }

  static void _validateThreshold(double? threshold) {
    if (threshold == null) return;
    if (!threshold.isFinite || threshold < -1.0 || threshold > 1.0) {
      throw ArgumentError(
        'recognitionSimilarityThreshold must be finite within [-1.0, 1.0], got $threshold.',
      );
    }
  }

  static IdentityEvaluationResult _evaluateFromReferences({
    required int faceIndex,
    required Float32List normedQuery,
    required Map<String, ConfirmedPersonReference> referencesByPersonId,
    required double? similarityThreshold,
    double? suggestionThreshold,
    double? autoConfirmSimilarityThreshold,
    double? autoConfirmMargin,
    bool allowAutoConfirm = false,
  }) {
    if (referencesByPersonId.isEmpty) {
      return IdentityEvaluationResult(
        faceIndex: faceIndex,
        bestCandidatePersonId: null,
        bestCandidateDisplayName: null,
        bestSimilarity: null,
        bestExemplarCount: 0,
        acceptedSuggestion: null,
        rejectionReason: MatchDecisionRejectionReason.missingReferences,
        outcome: MatchDecisionOutcome.unidentified,
      );
    }

    ConfirmedPersonReference? bestRef;
    ConfirmedPersonReference? secondBestRef;
    var bestScore = double.negativeInfinity;
    var secondBestScore = double.negativeInfinity;
    var tied = false;

    for (final ref in referencesByPersonId.values) {
      final score = cosineSimilarity(normedQuery, ref.centroid);
      if (score > bestScore + _tieEpsilon) {
        secondBestScore = bestScore;
        secondBestRef = bestRef;
        bestScore = score;
        bestRef = ref;
        tied = false;
      } else if ((score - bestScore).abs() <= _tieEpsilon) {
        if (score >= secondBestScore) {
          secondBestScore = score;
          secondBestRef = ref;
        }
        tied = true;
      } else if (score > secondBestScore) {
        secondBestScore = score;
        secondBestRef = ref;
      }
    }

    if (bestRef == null) {
      return IdentityEvaluationResult(
        faceIndex: faceIndex,
        bestCandidatePersonId: null,
        bestCandidateDisplayName: null,
        bestSimilarity: null,
        bestExemplarCount: 0,
        acceptedSuggestion: null,
        rejectionReason: MatchDecisionRejectionReason.missingReferences,
        outcome: MatchDecisionOutcome.unidentified,
      );
    }

    final secondBest =
        secondBestScore.isFinite ? secondBestScore : null;
    final margin = secondBest != null ? (bestScore - secondBest) : null;

    if (tied) {
      return IdentityEvaluationResult(
        faceIndex: faceIndex,
        bestCandidatePersonId: bestRef.personId,
        bestCandidateDisplayName: bestRef.displayName,
        bestSimilarity: bestScore,
        secondBestCandidatePersonId: secondBestRef?.personId,
        secondBestCandidateDisplayName: secondBestRef?.displayName,
        secondBestSimilarity: secondBest,
        candidateMargin: margin,
        bestExemplarCount: bestRef.exemplarCount,
        acceptedSuggestion: null,
        rejectionReason: MatchDecisionRejectionReason.tie,
        outcome: MatchDecisionOutcome.unidentified,
      );
    }

    // Outcome A: Reliable calibrated automatic confirmation (explicitly opt-in)
    if (allowAutoConfirm &&
        autoConfirmSimilarityThreshold != null &&
        autoConfirmMargin != null &&
        bestScore >= autoConfirmSimilarityThreshold &&
        (margin == null || margin >= autoConfirmMargin)) {
      return IdentityEvaluationResult(
        faceIndex: faceIndex,
        bestCandidatePersonId: bestRef.personId,
        bestCandidateDisplayName: bestRef.displayName,
        bestSimilarity: bestScore,
        secondBestCandidatePersonId: secondBestRef?.personId,
        secondBestCandidateDisplayName: secondBestRef?.displayName,
        secondBestSimilarity: secondBest,
        candidateMargin: margin,
        bestExemplarCount: bestRef.exemplarCount,
        acceptedSuggestion: IdentityMatchCandidate(
          personId: bestRef.personId,
          similarity: bestScore,
          exemplarCount: bestRef.exemplarCount,
        ),
        rejectionReason: null,
        outcome: MatchDecisionOutcome.autoConfirmed,
      );
    }

    final effectiveSuggestionThreshold = suggestionThreshold ??
        similarityThreshold ??
        (allowAutoConfirm ? autoConfirmSimilarityThreshold : null);

    if (effectiveSuggestionThreshold == null) {
      return IdentityEvaluationResult(
        faceIndex: faceIndex,
        bestCandidatePersonId: bestRef.personId,
        bestCandidateDisplayName: bestRef.displayName,
        bestSimilarity: bestScore,
        secondBestCandidatePersonId: secondBestRef?.personId,
        secondBestCandidateDisplayName: secondBestRef?.displayName,
        secondBestSimilarity: secondBest,
        candidateMargin: margin,
        bestExemplarCount: bestRef.exemplarCount,
        acceptedSuggestion: null,
        rejectionReason: MatchDecisionRejectionReason.nullThreshold,
        outcome: MatchDecisionOutcome.unidentified,
      );
    }

    // Outcome B: Uncertain / ambiguous candidate sent to Review as 'suggested'
    if (bestScore >= effectiveSuggestionThreshold) {
      final isAmbiguousMargin = allowAutoConfirm &&
          autoConfirmSimilarityThreshold != null &&
          autoConfirmMargin != null &&
          bestScore >= autoConfirmSimilarityThreshold &&
          margin != null &&
          margin < autoConfirmMargin;
      return IdentityEvaluationResult(
        faceIndex: faceIndex,
        bestCandidatePersonId: bestRef.personId,
        bestCandidateDisplayName: bestRef.displayName,
        bestSimilarity: bestScore,
        secondBestCandidatePersonId: secondBestRef?.personId,
        secondBestCandidateDisplayName: secondBestRef?.displayName,
        secondBestSimilarity: secondBest,
        candidateMargin: margin,
        bestExemplarCount: bestRef.exemplarCount,
        acceptedSuggestion: IdentityMatchCandidate(
          personId: bestRef.personId,
          similarity: bestScore,
          exemplarCount: bestRef.exemplarCount,
        ),
        rejectionReason: isAmbiguousMargin
            ? MatchDecisionRejectionReason.ambiguousMargin
            : null,
        outcome: MatchDecisionOutcome.suggested,
      );
    }

    // Outcome C: Below threshold -> 'unidentified'
    return IdentityEvaluationResult(
      faceIndex: faceIndex,
      bestCandidatePersonId: bestRef.personId,
      bestCandidateDisplayName: bestRef.displayName,
      bestSimilarity: bestScore,
      secondBestCandidatePersonId: secondBestRef?.personId,
      secondBestCandidateDisplayName: secondBestRef?.displayName,
      secondBestSimilarity: secondBest,
      candidateMargin: margin,
      bestExemplarCount: bestRef.exemplarCount,
      acceptedSuggestion: null,
      rejectionReason: MatchDecisionRejectionReason.insufficientSimilarity,
      outcome: MatchDecisionOutcome.unidentified,
    );
  }
}
