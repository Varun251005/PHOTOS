import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/core/database/app_database.dart';
import 'package:pixora/core/theme/app_colors.dart';
import 'package:pixora/core/theme/app_theme.dart';
import 'package:pixora/core/theme/app_typography.dart';
import 'package:pixora/features/ai_spike/scrfd_arcface_prototype.dart';
import 'package:pixora/features/face_recognition/data/datasources/face_detection_store.dart';
import 'package:pixora/features/face_recognition/data/services/ai_model_readiness_service.dart';
import 'package:pixora/features/face_recognition/data/services/cosine_identity_matcher.dart';
import 'package:pixora/features/face_recognition/data/services/on_device_face_recognition_stage.dart';
import 'package:pixora/features/face_recognition/domain/entities/ai_model_manifest.dart';
import 'package:pixora/features/face_recognition/domain/entities/face_recognition_models.dart';
import 'package:pixora/features/people/data/repositories/drift_people_repository.dart';
import 'package:pixora/features/people/presentation/screens/face_review_screen.dart';
import 'package:pixora/features/photo_import/domain/entities/imported_photo.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_asset.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_import_progress.dart';
import 'package:pixora/features/photo_import/domain/repositories/photo_import_repository.dart';
import 'package:pixora/features/photo_import/domain/services/photo_processing_service.dart';
import 'package:pixora/features/photo_import/presentation/providers/photo_import_providers.dart';

Float32List _unitAxisVec(int axis, [double mix = 0.0, int mixAxis = 1]) {
  final out = Float32List(512);
  out[axis] = 1.0;
  if (mix != 0.0) {
    out[mixAxis] = mix;
  }
  return DriftFaceDetectionStore.validateAndNormalizeEmbedding(out);
}

class _FakeBatchWorker implements FaceInferenceWorker {
  _FakeBatchWorker(this.facesByPhotoId);

  final Map<String, List<PrototypeFaceResult>> facesByPhotoId;
  int initCount = 0;

  @override
  Future<void> initialize(AiModelConfig config) async {
    initCount++;
  }

  @override
  Future<List<PrototypeFaceResult>> processPreparedImage({
    required String photoId,
    required AiPreparedImage image,
    required AiModelConfig config,
    bool Function()? isCancelled,
  }) async {
    return facesByPhotoId[photoId] ?? const [];
  }

  @override
  void requestCancel() {}

  @override
  Future<void> dispose() async {}
}

class _InMemoryPhotoImportRepo extends Fake implements PhotoImportRepository {
  _InMemoryPhotoImportRepo({required this.database});

  final AppDatabase database;

  @override
  Future<ImportedPhoto?> ingestSingleAsset(PhotoAsset asset) async {
    final now = DateTime.now().toUtc();
    final photoId = 'photo_${asset.id}';
    await database.into(database.importedPhotos).insertOnConflictUpdate(
          ImportedPhotosCompanion.insert(
            id: photoId,
            sourceAssetId: asset.id,
            sourceType: asset.sourceType.name,
            displayName: asset.title,
            capturedAt: asset.capturedAt,
            width: asset.width,
            height: asset.height,
            thumbnailPath: const Value(''),
            sourceReference: Value(asset.filePath),
            importedAt: now,
            processingStatus: PhotoProcessingStatus.imported.name,
          ),
        );
    return ImportedPhoto(
      id: photoId,
      sourceAssetId: asset.id,
      sourceType: asset.sourceType,
      displayName: asset.title,
      capturedAt: asset.capturedAt,
      width: asset.width,
      height: asset.height,
      thumbnailPath: '',
      sourceReference: asset.filePath,
      isLimitedAccess: false,
      importedAt: now,
      processingStatus: PhotoProcessingStatus.imported,
    );
  }

  @override
  Future<void> clearBatchState() async {}

  @override
  Future<List<ImportedPhoto>> getImportedPhotos() async => const [];

  @override
  Future<PhotoImportProgress?> getRecoverableBatchState() async => null;

  @override
  Future<List<PhotoAsset>> getRemainingBatchAssets() async => const [];

  @override
  Future<void> saveBatchProgress(
    PhotoImportProgress progress,
    List<PhotoAsset> remainingAssets,
  ) async {}
}

Future<void> _seedConfirmedPerson({
  required AppDatabase db,
  required String personId,
  required String name,
  required String photoId,
  required Float32List embedding,
}) async {
  final now = DateTime.now().toUtc();
  await db.into(db.importedPhotos).insert(
        ImportedPhotosCompanion.insert(
          id: photoId,
          sourceAssetId: 'asset_$photoId',
          sourceType: PhotoImportSourceType.filesAndFolders.name,
          displayName: '$photoId.jpg',
          capturedAt: now,
          width: 400,
          height: 400,
          thumbnailPath: const Value(''),
          sourceReference: Value('/tmp/$photoId.jpg'),
          importedAt: now,
          processingStatus: PhotoProcessingStatus.imported.name,
        ),
      );
  await db.into(db.people).insert(
        PeopleCompanion.insert(
          id: personId,
          displayName: Value(name),
          createdAt: now,
          updatedAt: now,
        ),
      );
  final faceId = 'face_$photoId';
  await db.into(db.detectedFaces).insert(
        DetectedFacesCompanion.insert(
          id: faceId,
          photoId: photoId,
          bboxLeft: 10,
          bboxTop: 10,
          bboxRight: 110,
          bboxBottom: 110,
          confidence: 0.99,
          embeddingBlob: Value(
            DriftFaceDetectionStore.encodeEmbeddingBlob(embedding),
          ),
          detectorVersion: 'scrfd_10g',
          embeddingModelVersion: const Value('arcface_w600k_r50'),
          createdAt: now,
        ),
      );
  await db.into(db.faceRecognitionResults).insert(
        FaceRecognitionResultsCompanion.insert(
          id: 'res_$faceId',
          faceId: faceId,
          personId: Value(personId),
          matchStatus: FaceMatchStatusValues.confirmed,
          assignmentSource:
              const Value(FaceAssignmentSourceValues.userConfirmed),
          modelVersion: 'arcface_w600k_r50',
          reviewedAt: Value(now),
          createdAt: now,
        ),
      );
}

void main() {
  group('Final Milestone — Auto-Confirm Policy & Safety', () {
    test(
        'production AiModelConfig keeps recognition and auto-confirm thresholds null/disabled',
        () {
      const cfg = AiModelConfig(
        scrfdModelPath: '/tmp/scrfd.onnx',
        arcfaceModelPath: '/tmp/arcface.onnx',
      );
      expect(cfg.recognitionSimilarityThreshold, isNull);
      expect(cfg.autoConfirmSimilarityThreshold, isNull);
      expect(cfg.autoConfirmMargin, isNull);
      expect(cfg.allowAutoConfirm, isFalse);

      final manifest = AiModelManifest.defaultUnapprovedReference();
      expect(manifest.commercialLicenseVerified, isFalse);

      final eval = CosineIdentityMatcher.evaluateAgainstReferences(
        queryEmbedding: _unitAxisVec(0),
        referencesByPersonId: {
          'maya': [_unitAxisVec(0)],
        },
        similarityThreshold: cfg.recognitionSimilarityThreshold,
        autoConfirmSimilarityThreshold: cfg.autoConfirmSimilarityThreshold,
        autoConfirmMargin: cfg.autoConfirmMargin,
        allowAutoConfirm: cfg.allowAutoConfirm,
      );
      expect(eval.outcome, MatchDecisionOutcome.unidentified);
      expect(eval.acceptedSuggestion, isNull);
      expect(eval.rejectionReason, MatchDecisionRejectionReason.nullThreshold);
    });

    test(
        'distinguishes autoConfirmed (high score + margin), suggested (ambiguous margin), and unidentified (low score)',
        () {
      final maya = _unitAxisVec(0);
      final leo = _unitAxisVec(1);
      final refs = {
        'maya': [maya],
        'leo': [leo],
      };

      // Outcome A: strong match well separated from Leo -> autoConfirmed
      final clearMatch = CosineIdentityMatcher.evaluateAgainstReferences(
        queryEmbedding: _unitAxisVec(0, 0.10, 1),
        referencesByPersonId: refs,
        similarityThreshold: 0.50,
        autoConfirmSimilarityThreshold: 0.72,
        autoConfirmMargin: 0.12,
        allowAutoConfirm: true,
      );
      expect(clearMatch.outcome, MatchDecisionOutcome.autoConfirmed);
      expect(clearMatch.acceptedSuggestion?.personId, 'maya');
      expect(clearMatch.candidateMargin, greaterThan(0.12));

      // Outcome B: high similarity to Maya, but close to Leo -> suggested (NOT autoConfirmed)
      final ambiguous = CosineIdentityMatcher.evaluateAgainstReferences(
        queryEmbedding: _unitAxisVec(0, 0.90, 1),
        referencesByPersonId: refs,
        similarityThreshold: 0.50,
        autoConfirmSimilarityThreshold: 0.72,
        autoConfirmMargin: 0.12,
        allowAutoConfirm: true,
      );
      expect(ambiguous.outcome, MatchDecisionOutcome.suggested);
      expect(ambiguous.acceptedSuggestion?.personId, 'maya');
      expect(ambiguous.candidateMargin, lessThan(0.12));
      expect(
        ambiguous.rejectionReason,
        MatchDecisionRejectionReason.ambiguousMargin,
      );

      // Outcome C: unknown person orthogonal to references -> unidentified
      final unknown = CosineIdentityMatcher.evaluateAgainstReferences(
        queryEmbedding: _unitAxisVec(2),
        referencesByPersonId: refs,
        similarityThreshold: 0.50,
        autoConfirmSimilarityThreshold: 0.72,
        autoConfirmMargin: 0.12,
        allowAutoConfirm: true,
      );
      expect(unknown.outcome, MatchDecisionOutcome.unidentified);
      expect(unknown.acceptedSuggestion, isNull);
    });

    test(
        'DriftFaceDetectionStore persists auto_confirmed, suggested (excluded from albums), and unidentified, and supports review actions',
        () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      await _seedConfirmedPerson(
        db: db,
        personId: 'p_maya',
        name: 'Maya',
        photoId: 'seed_maya',
        embedding: _unitAxisVec(0),
      );
      await _seedConfirmedPerson(
        db: db,
        personId: 'p_leo',
        name: 'Leo',
        photoId: 'seed_leo',
        embedding: _unitAxisVec(1),
      );

      final store = DriftFaceDetectionStore(
        database: db,
        isDebugBuildOverride: false,
      );
      final repo = DriftPeopleRepository(database: db);

      final now = DateTime.now().toUtc();
      await db.into(db.importedPhotos).insert(
            ImportedPhotosCompanion.insert(
              id: 'target_photo',
              sourceAssetId: 'asset_target',
              sourceType: PhotoImportSourceType.filesAndFolders.name,
              displayName: 'group.jpg',
              capturedAt: now,
              width: 800,
              height: 600,
              thumbnailPath: const Value(''),
              sourceReference: const Value('/tmp/group.jpg'),
              importedAt: now,
              processingStatus: PhotoProcessingStatus.imported.name,
            ),
          );

      final summary = await store.saveCompletedPhotoDetections(
        photoId: 'target_photo',
        detectorVersion: 'scrfd_10g',
        embeddingModelVersion: 'arcface_w600k_r50',
        recognitionSimilarityThreshold: 0.50,
        autoConfirmSimilarityThreshold: 0.72,
        autoConfirmMargin: 0.12,
        allowAutoConfirm: true,
        faces: [
          DetectedFaceRecord(
            faceIndex: 0,
            bboxLeft: 10,
            bboxTop: 10,
            bboxRight: 100,
            bboxBottom: 100,
            confidence: 0.99,
            landmarks: const [],
            embedding: _unitAxisVec(0, 0.05, 1),
            detectorVersion: 'scrfd_10g',
            embeddingModelVersion: 'arcface_w600k_r50',
          ),
          DetectedFaceRecord(
            faceIndex: 1,
            bboxLeft: 200,
            bboxTop: 10,
            bboxRight: 300,
            bboxBottom: 100,
            confidence: 0.98,
            landmarks: const [],
            embedding: _unitAxisVec(0, 0.90, 1),
            detectorVersion: 'scrfd_10g',
            embeddingModelVersion: 'arcface_w600k_r50',
          ),
          DetectedFaceRecord(
            faceIndex: 2,
            bboxLeft: 400,
            bboxTop: 10,
            bboxRight: 500,
            bboxBottom: 100,
            confidence: 0.97,
            landmarks: const [],
            embedding: _unitAxisVec(2),
            detectorVersion: 'scrfd_10g',
            embeddingModelVersion: 'arcface_w600k_r50',
          ),
        ],
      );

      expect(summary.autoConfirmedCount, 1);
      expect(summary.suggestedCount, 1);
      expect(summary.unidentifiedCount, 1);

      final lib = await repo.loadPeopleLibrary();
      expect(
        lib.findById('p_maya')!.photos.map((p) => p.id),
        contains('target_photo'),
      );
      expect(
        lib.findById('p_leo')!.photos.map((p) => p.id),
        isNot(contains('target_photo')),
      );
      expect(lib.suggestedFacesCount, 1);
      expect(lib.unidentifiedOnlyFacesCount, 1);

      final suggestedFace =
          lib.unidentifiedFaces.firstWhere((f) => f.hasSuggestion);
      final unknownFace =
          lib.unidentifiedFaces.firstWhere((f) => !f.hasSuggestion);

      await repo.markFaceUnidentified(faceId: suggestedFace.faceId);
      final libAfterMark = await repo.loadPeopleLibrary();
      expect(libAfterMark.suggestedFacesCount, 0);
      expect(libAfterMark.unidentifiedOnlyFacesCount, 2);

      await repo.dismissFaceGroup(faceId: unknownFace.faceId);
      final libAfterDismiss = await repo.loadPeopleLibrary();
      expect(libAfterDismiss.unidentifiedFaces.length, 1);
    });
  });

  group('Final Milestone — Scoped Import AI & Summary', () {
    test(
        'PhotoProcessingService emits accurate batch breakdown without touching unrelated photos',
        () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      final tmpDir = await Directory.systemTemp.createTemp('pixora_milestone_');
      addTearDown(() => tmpDir.delete(recursive: true));
      final scrfd = File('${tmpDir.path}/scrfd.onnx')
        ..writeAsBytesSync(const [1, 2, 3]);
      final arcface = File('${tmpDir.path}/arcface.onnx')
        ..writeAsBytesSync(const [4, 5, 6]);

      await _seedConfirmedPerson(
        db: db,
        personId: 'p_maya',
        name: 'Maya',
        photoId: 'existing_maya',
        embedding: _unitAxisVec(0),
      );

      final store = DriftFaceDetectionStore(
        database: db,
        isDebugBuildOverride: false,
      );
      final worker = _FakeBatchWorker({
        'photo_a1': [
          PrototypeFaceResult(
            bbox: const [10, 10, 100, 100],
            score: 0.99,
            landmarks: const [
              [30, 40],
              [70, 40],
              [50, 60],
              [35, 80],
              [65, 80],
            ],
            embedding: _unitAxisVec(0),
            detectMs: 1,
            alignMs: 1,
            embedMs: 1,
          ),
        ],
      });

      final stage = OnDeviceFaceRecognitionStage(
        store: store,
        config: AiModelConfig(
          scrfdModelPath: scrfd.path,
          arcfaceModelPath: arcface.path,
          recognitionSimilarityThreshold: 0.50,
          autoConfirmSimilarityThreshold: 0.72,
          autoConfirmMargin: 0.12,
          allowAutoConfirm: true,
        ),
        workerFactory: () => worker,
        loadPhotoBytes: (photo, {inlineBytes}) async => Uint8List.fromList([1]),
        prepareEncodedImage: (
          bytes, {
          int maxDimension = 1024,
          int? knownWidth,
          int? knownHeight,
        }) async =>
            AiPreparedImage(
          rgba: Uint8List(4 * 4 * 4),
          width: 4,
          height: 4,
          originalWidth: 4,
          originalHeight: 4,
        ),
      );

      final repo = _InMemoryPhotoImportRepo(database: db);
      final service = PhotoProcessingService(
        repository: repo,
        faceStage: stage,
      );

      final events = await service.processAssets(
        assets: [
          PhotoAsset(
            id: 'a1',
            title: 'maya_new.jpg',
            capturedAt: DateTime.now().toUtc(),
            width: 4,
            height: 4,
            sourceType: PhotoImportSourceType.filesAndFolders,
            filePath: '/tmp/maya_new.jpg',
          ),
        ],
      ).toList();

      final last = events.last;
      expect(last.stage, PhotoProcessingStage.completed);
      expect(last.aiProcessedPhotos, 1);
      expect(last.aiDetectedFacesCount, 1);
      expect(last.aiAutoConfirmedCount, 1);
      expect(last.aiSuggestedCount, 0);
      expect(last.aiUnidentifiedCount, 0);
      expect(last.recognizedPeopleCount, 1);
      expect(last.facesToReviewCount, 0);
      expect(worker.initCount, 1);
    });

    test('AiModelReadinessService rejects corrupt small ONNX files safely',
        () async {
      final tmpDir = await Directory.systemTemp.createTemp('pixora_corrupt_');
      addTearDown(() => tmpDir.delete(recursive: true));

      final scrfd = File('${tmpDir.path}/scrfd_10g.onnx')
        ..writeAsBytesSync(const [0, 1, 2, 3]);
      final arcface = File('${tmpDir.path}/arcface_w600k_r50.onnx')
        ..writeAsBytesSync(const [4, 5, 6, 7]);

      final readiness = AiModelReadinessService(
        modelDirectoryProvider: () async => tmpDir.path,
      );
      final report = await readiness.checkReadiness();
      expect(report.isReady, isFalse);
      expect(report.status, AiModelReadinessStatus.invalid);
      expect(scrfd.existsSync(), isTrue);
      expect(arcface.existsSync(), isTrue);
    });
  });

  group('Final Milestone — Global JetBrains Mono & Theme Integrity', () {
    test(
        'lightTheme and darkTheme apply JetBrainsMono globally while keeping Pixora yellow/cream palette',
        () {
      final light = AppTheme.lightTheme;
      final dark = AppTheme.darkTheme;

      expect(AppTypography.fontFamily, 'JetBrainsMono');
      expect(light.textTheme.displaySmall?.fontFamily, 'JetBrainsMono');
      expect(light.textTheme.headlineMedium?.fontFamily, 'JetBrainsMono');
      expect(light.textTheme.titleLarge?.fontFamily, 'JetBrainsMono');
      expect(light.textTheme.bodyLarge?.fontFamily, 'JetBrainsMono');
      expect(light.textTheme.bodyMedium?.fontFamily, 'JetBrainsMono');
      expect(light.textTheme.bodySmall?.fontFamily, 'JetBrainsMono');
      expect(light.textTheme.labelLarge?.fontFamily, 'JetBrainsMono');
      expect(light.primaryTextTheme.titleMedium?.fontFamily, 'JetBrainsMono');

      expect(dark.textTheme.headlineMedium?.fontFamily, 'JetBrainsMono');
      expect(dark.textTheme.bodyMedium?.fontFamily, 'JetBrainsMono');
      expect(dark.primaryTextTheme.bodyLarge?.fontFamily, 'JetBrainsMono');

      expect(light.scaffoldBackgroundColor, AppColors.backgroundCream);
      expect(light.colorScheme.primary, AppColors.primaryYellow);
    });
  });

  group('Suggestion Policy, Candidate Scoring & Review Flow', () {
    test(
        'candidate scoring retains Top-1, Top-2, margin, and reference count even when suggestion threshold is null',
        () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      await _seedConfirmedPerson(
        db: db,
        personId: 'p_me',
        name: 'Me',
        photoId: 'seed_me',
        embedding: _unitAxisVec(0),
      );
      await _seedConfirmedPerson(
        db: db,
        personId: 'p_lanchan',
        name: 'Lanchan',
        photoId: 'seed_lanchan',
        embedding: _unitAxisVec(1),
      );

      final matcher = CosineIdentityMatcher(
        database: db,
        isDebugBuildOverride: false,
      );
      final batch = await matcher.evaluateBatchAgainstConfirmed(
        queryEmbeddings: [_unitAxisVec(0, 0.25, 1)],
        embeddingModelVersion: 'arcface_w600k_r50',
        similarityThreshold: null,
        suggestionThreshold: null,
      );

      expect(batch.confirmedIdentitiesCount, 2);
      expect(batch.validReferenceEmbeddingsCount, 2);
      final eval = batch.faceEvaluations.single;
      expect(eval.bestCandidatePersonId, 'p_me');
      expect(eval.bestCandidateDisplayName, 'Me');
      expect(eval.bestSimilarity, greaterThan(0.95));
      expect(eval.secondBestCandidatePersonId, 'p_lanchan');
      expect(eval.secondBestCandidateDisplayName, 'Lanchan');
      expect(eval.secondBestSimilarity, greaterThan(0.20));
      expect(eval.candidateMargin, greaterThan(0.70));
      expect(eval.outcome, MatchDecisionOutcome.unidentified);
      expect(eval.acceptedSuggestion, isNull);
      expect(eval.rejectionReason, MatchDecisionRejectionReason.nullThreshold);
    });

    test(
        'independently configured suggestion threshold persists suggestedPersonId with allowAutoConfirm=false and preserves confirmed references on reprocessing',
        () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      await _seedConfirmedPerson(
        db: db,
        personId: 'p_me',
        name: 'Me',
        photoId: 'seed_me',
        embedding: _unitAxisVec(0),
      );
      await _seedConfirmedPerson(
        db: db,
        personId: 'p_lanchan',
        name: 'Lanchan',
        photoId: 'seed_lanchan',
        embedding: _unitAxisVec(1),
      );

      final store = DriftFaceDetectionStore(
        database: db,
        isDebugBuildOverride: false,
      );
      final repo = DriftPeopleRepository(database: db);

      final now = DateTime.now().toUtc();
      await db.into(db.importedPhotos).insert(
            ImportedPhotosCompanion.insert(
              id: 'new_photo',
              sourceAssetId: 'asset_new',
              sourceType: PhotoImportSourceType.filesAndFolders.name,
              displayName: 'duo.jpg',
              capturedAt: now,
              width: 800,
              height: 600,
              thumbnailPath: const Value(''),
              sourceReference: const Value('/tmp/duo.jpg'),
              importedAt: now,
              processingStatus: PhotoProcessingStatus.imported.name,
            ),
          );

      final summary = await store.saveCompletedPhotoDetections(
        photoId: 'new_photo',
        detectorVersion: 'scrfd_10g',
        embeddingModelVersion: 'arcface_w600k_r50',
        suggestionSimilarityThreshold: 0.60,
        allowAutoConfirm: false,
        faces: [
          DetectedFaceRecord(
            faceIndex: 0,
            bboxLeft: 10,
            bboxTop: 10,
            bboxRight: 100,
            bboxBottom: 100,
            confidence: 0.99,
            landmarks: const [],
            embedding: _unitAxisVec(0, 0.15, 1),
            detectorVersion: 'scrfd_10g',
            embeddingModelVersion: 'arcface_w600k_r50',
          ),
          DetectedFaceRecord(
            faceIndex: 1,
            bboxLeft: 200,
            bboxTop: 10,
            bboxRight: 300,
            bboxBottom: 100,
            confidence: 0.98,
            landmarks: const [],
            embedding: _unitAxisVec(2), // unknown low-confidence
            detectorVersion: 'scrfd_10g',
            embeddingModelVersion: 'arcface_w600k_r50',
          ),
        ],
      );

      expect(summary.autoConfirmedCount, 0);
      expect(summary.suggestedCount, 1);
      expect(summary.unidentifiedCount, 1);

      final lib = await repo.loadPeopleLibrary();
      // Auto-confirm remained disabled: Me album does NOT contain new_photo yet.
      expect(
        lib.findById('p_me')!.photos.map((p) => p.id),
        isNot(contains('new_photo')),
      );
      expect(lib.suggestedFacesCount, 1);
      expect(lib.unidentifiedOnlyFacesCount, 1);

      final suggested = lib.unidentifiedFaces.firstWhere((f) => f.hasSuggestion);
      expect(suggested.suggestedPersonId, 'p_me');
      expect(suggested.suggestedPersonName, 'Me');
      expect(suggested.similarityScore, greaterThan(0.95));

      final unknown = lib.unidentifiedFaces.firstWhere((f) => !f.hasSuggestion);
      expect(unknown.suggestedPersonId, isNull);

      // Reprocessing existing confirmed seed_me preserves user_confirmed assignment.
      await store.saveCompletedPhotoDetections(
        photoId: 'seed_me',
        detectorVersion: 'scrfd_10g_v2',
        embeddingModelVersion: 'arcface_w600k_r50',
        suggestionSimilarityThreshold: 0.60,
        allowAutoConfirm: false,
        faces: [
          DetectedFaceRecord(
            faceIndex: 0,
            bboxLeft: 10,
            bboxTop: 10,
            bboxRight: 110,
            bboxBottom: 110,
            confidence: 0.99,
            landmarks: const [],
            embedding: _unitAxisVec(0),
            detectorVersion: 'scrfd_10g_v2',
            embeddingModelVersion: 'arcface_w600k_r50',
          ),
        ],
      );
      final preservedRes = (await (db.select(db.faceRecognitionResults)
                ..where((t) => t.personId.equals('p_me')))
              .get())
          .where((r) => r.matchStatus == 'confirmed')
          .toList();
      expect(preservedRes, isNotEmpty);
      expect(preservedRes.first.assignmentSource, FaceAssignmentSourceValues.userConfirmed);
    });

    testWidgets(
        'FaceReviewScreen displays "Is this Me?" from provider mapping and confirms as user_confirmed',
        (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      await _seedConfirmedPerson(
        db: db,
        personId: 'p_me',
        name: 'Me',
        photoId: 'seed_me',
        embedding: _unitAxisVec(0),
      );

      final now = DateTime.now().toUtc();
      await db.into(db.importedPhotos).insert(
            ImportedPhotosCompanion.insert(
              id: 'review_photo',
              sourceAssetId: 'asset_review',
              sourceType: PhotoImportSourceType.filesAndFolders.name,
              displayName: 'solo_me.jpg',
              capturedAt: now,
              width: 400,
              height: 400,
              thumbnailPath: const Value(''),
              sourceReference: const Value('/tmp/solo_me.jpg'),
              importedAt: now,
              processingStatus: PhotoProcessingStatus.imported.name,
            ),
          );

      final store = DriftFaceDetectionStore(
        database: db,
        isDebugBuildOverride: false,
      );
      await store.saveCompletedPhotoDetections(
        photoId: 'review_photo',
        detectorVersion: 'scrfd_10g',
        embeddingModelVersion: 'arcface_w600k_r50',
        suggestionSimilarityThreshold: 0.60,
        allowAutoConfirm: false,
        faces: [
          DetectedFaceRecord(
            faceIndex: 0,
            bboxLeft: 20,
            bboxTop: 20,
            bboxRight: 180,
            bboxBottom: 180,
            confidence: 0.99,
            landmarks: const [],
            embedding: _unitAxisVec(0, 0.1, 1),
            detectorVersion: 'scrfd_10g',
            embeddingModelVersion: 'arcface_w600k_r50',
          ),
        ],
      );

      final router = GoRouter(
        initialLocation: '/people/review',
        routes: [
          GoRoute(
            path: '/people/review',
            builder: (context, state) => const FaceReviewScreen(),
          ),
          GoRoute(
            path: '/people/album/:id',
            builder: (context, state) =>
                Scaffold(body: Text('Album ${state.pathParameters['id']}')),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            importedPhotosProvider.overrideWith((ref) async => const []),
          ],
          child: MaterialApp.router(
            theme: AppTheme.lightTheme,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Is this Me?'), findsOneWidget);
      expect(find.text('Yes, this is Me'), findsOneWidget);
      expect(find.textContaining('diagnostic score, not probability'), findsOneWidget);

      await tester.tap(find.text('Yes, this is Me'));
      await tester.pumpAndSettle();

      expect(find.text('Album p_me'), findsOneWidget);

      final reviewFace = await (db.select(db.detectedFaces)
            ..where((t) => t.photoId.equals('review_photo')))
          .getSingle();
      final updated = await (db.select(db.faceRecognitionResults)
            ..where((t) => t.faceId.equals(reviewFace.id)))
          .getSingle();
      expect(updated.matchStatus, FaceMatchStatusValues.confirmed);
      expect(updated.assignmentSource, FaceAssignmentSourceValues.userConfirmed);
      expect(updated.personId, 'p_me');
    });
  });
}
