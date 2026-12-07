import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixora/core/database/app_database.dart';
import 'package:pixora/features/ai_spike/scrfd_arcface_prototype.dart';
import 'package:pixora/features/face_recognition/data/datasources/face_detection_store.dart';
import 'package:pixora/features/face_recognition/data/services/ai_model_readiness_service.dart';
import 'package:pixora/features/face_recognition/data/services/cosine_identity_matcher.dart';
import 'package:pixora/features/face_recognition/data/services/on_device_face_recognition_stage.dart';
import 'package:pixora/features/face_recognition/domain/entities/face_recognition_models.dart';
import 'package:pixora/features/people/data/repositories/drift_people_repository.dart';
import 'package:pixora/features/photo_import/domain/entities/imported_photo.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_asset.dart';

Float32List _basisVec(int index, {double val = 1.0, int dim = 512}) {
  final v = Float32List(dim);
  v[index] = val;
  return v;
}

Float32List _twoAxisVec(double a, double b) {
  final norm = math.sqrt(a * a + b * b);
  final v = Float32List(512);
  v[0] = a / norm;
  v[1] = b / norm;
  return v;
}

class _MatcherStubWorker implements FaceInferenceWorker {
  _MatcherStubWorker(this.embeddingsByPhotoId);

  final Map<String, List<Float32List>> embeddingsByPhotoId;

  @override
  Future<void> initialize(AiModelConfig config) async {}

  @override
  Future<List<PrototypeFaceResult>> processPreparedImage({
    required String photoId,
    required AiPreparedImage image,
    required AiModelConfig config,
    bool Function()? isCancelled,
  }) async {
    final embs = embeddingsByPhotoId[photoId] ?? const [];
    return [
      for (var i = 0; i < embs.length; i++)
        PrototypeFaceResult(
          bbox: [10.0 + i * 20, 10, 90.0 + i * 20, 90],
          score: 0.95,
          landmarks: const [
            [30, 35],
            [70, 35],
            [50, 55],
            [35, 75],
            [65, 75],
          ],
          embedding: embs[i],
          detectMs: 5,
          alignMs: 2,
          embedMs: 8,
        ),
    ];
  }

  @override
  void requestCancel() {}

  @override
  Future<void> dispose() async {}
}

void main() {
  late AppDatabase db;
  late DriftFaceDetectionStore store;
  late DriftPeopleRepository peopleRepo;
  late CosineIdentityMatcher matcher;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    store = DriftFaceDetectionStore(database: db);
    peopleRepo = DriftPeopleRepository(database: db);
    matcher = CosineIdentityMatcher(database: db);

    final now = DateTime.utc(2026, 12, 7, 10, 0);
    for (var i = 1; i <= 6; i++) {
      await db.into(db.importedPhotos).insert(
            ImportedPhotosCompanion.insert(
              id: 'p_$i',
              sourceAssetId: 'src_$i',
              sourceType: 'photoLibrary',
              displayName: 'Photo $i',
              capturedAt: now.add(Duration(minutes: i)),
              width: 800,
              height: 800,
              importedAt: now,
              processingStatus: 'imported',
            ),
          );
    }
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> seedFace({
    required String faceId,
    required String photoId,
    required Float32List embedding,
    required String matchStatus,
    String? personId,
    String modelVersion = 'arcface_w600k_r50',
  }) async {
    final now = DateTime.utc(2026, 12, 7, 11, 0);
    final normed = DriftFaceDetectionStore.validateAndNormalizeEmbedding(embedding);
    await db.into(db.detectedFaces).insert(
          DetectedFacesCompanion.insert(
            id: faceId,
            photoId: photoId,
            faceIndex: const Value(0),
            bboxLeft: 10,
            bboxTop: 10,
            bboxRight: 100,
            bboxBottom: 100,
            confidence: 0.94,
            embeddingBlob:
                Value(DriftFaceDetectionStore.encodeEmbeddingBlob(normed)),
            detectorVersion: 'scrfd_10g',
            embeddingModelVersion: Value(modelVersion),
            createdAt: now,
          ),
        );
    await db.into(db.faceRecognitionResults).insert(
          FaceRecognitionResultsCompanion.insert(
            id: 'res_$faceId',
            faceId: faceId,
            personId: Value(personId),
            matchStatus: matchStatus,
            modelVersion: modelVersion,
            createdAt: now,
          ),
        );
  }

  Future<void> seedPerson(String id, String name, {bool hidden = false}) async {
    final now = DateTime.utc(2026, 12, 7, 10, 0);
    await db.into(db.people).insert(
          PeopleCompanion.insert(
            id: id,
            displayName: Value(name),
            isHidden: Value(hidden),
            createdAt: now,
            updatedAt: now,
          ),
        );
  }

  ImportedPhoto photoEntity(String id) => ImportedPhoto(
        id: id,
        sourceAssetId: 'src_$id',
        sourceType: PhotoImportSourceType.photoLibrary,
        displayName: 'Photo $id',
        capturedAt: DateTime.utc(2026, 12, 7),
        width: 800,
        height: 800,
        importedAt: DateTime.utc(2026, 12, 7),
        processingStatus: PhotoProcessingStatus.imported,
      );

  group('CosineIdentityMatcher pure vector & validation behavior', () {
    test('computes exact cosine similarity for identical, orthogonal, opposite, and angled vectors',
        () {
      final e0 = _basisVec(0);
      final e0Scaled = _basisVec(0, val: 5.0);
      final e1 = _basisVec(1);
      final negE0 = _basisVec(0, val: -1.0);
      final angle = _twoAxisVec(3.0, 4.0); // cos with e0 is 3/5 = 0.6

      expect(CosineIdentityMatcher.cosineSimilarity(e0, e0), closeTo(1.0, 1e-6));
      expect(
        CosineIdentityMatcher.cosineSimilarity(e0, e0Scaled),
        closeTo(1.0, 1e-6),
      );
      expect(CosineIdentityMatcher.cosineSimilarity(e0, e1), closeTo(0.0, 1e-6));
      expect(
        CosineIdentityMatcher.cosineSimilarity(e0, negE0),
        closeTo(-1.0, 1e-6),
      );
      expect(
        CosineIdentityMatcher.cosineSimilarity(e0, angle),
        closeTo(0.6, 1e-6),
      );
    });

    test('rejects invalid dimensions, NaN, infinity, and zero-norm vectors', () {
      final valid = _basisVec(0);
      final wrongDim = Float32List(511)..[0] = 1.0;
      final zeroVec = Float32List(512);
      final nanVec = Float32List(512)..[0] = double.nan;
      final infVec = Float32List(512)..[0] = double.infinity;

      expect(
        () => CosineIdentityMatcher.cosineSimilarity(wrongDim, valid),
        throwsArgumentError,
      );
      expect(
        () => CosineIdentityMatcher.cosineSimilarity(zeroVec, valid),
        throwsArgumentError,
      );
      expect(
        () => CosineIdentityMatcher.cosineSimilarity(nanVec, valid),
        throwsArgumentError,
      );
      expect(
        () => CosineIdentityMatcher.cosineSimilarity(valid, infVec),
        throwsArgumentError,
      );
      expect(
        () => CosineIdentityMatcher.matchAgainstReferences(
          queryEmbedding: nanVec,
          referencesByPersonId: {'p': [valid]},
          similarityThreshold: 0.7,
        ),
        throwsArgumentError,
      );
    });

    test('null threshold returns no candidate match', () {
      final candidate = CosineIdentityMatcher.matchAgainstReferences(
        queryEmbedding: _basisVec(0),
        referencesByPersonId: {
          'person_maya': [_basisVec(0)],
        },
        similarityThreshold: null,
      );
      expect(candidate, isNull);
    });
  });

  group('CosineIdentityMatcher SQLite reference filtering', () {
    test(
        'considers only confirmed non-hidden faces matching active modelVersion',
        () async {
      await seedPerson('person_maya', 'Maya Patel');
      await seedPerson('person_hidden', 'Hidden', hidden: true);
      await seedPerson('person_suggested', 'SuggestedOnly');
      await seedPerson('person_old_model', 'OldModel');

      // Qualifying confirmed reference on active model
      await seedFace(
        faceId: 'f_maya',
        photoId: 'p_1',
        embedding: _basisVec(0),
        matchStatus: 'confirmed',
        personId: 'person_maya',
        modelVersion: 'arcface_w600k_r50',
      );
      // Non-qualifying statuses pointing at other vectors or people:
      await seedFace(
        faceId: 'f_sugg',
        photoId: 'p_2',
        embedding: _basisVec(1),
        matchStatus: 'suggested',
        personId: 'person_suggested',
      );
      await seedFace(
        faceId: 'f_dismissed',
        photoId: 'p_3',
        embedding: _basisVec(1),
        matchStatus: 'dismissed',
        personId: 'person_suggested',
      );
      await seedFace(
        faceId: 'f_hidden',
        photoId: 'p_4',
        embedding: _basisVec(1),
        matchStatus: 'confirmed',
        personId: 'person_hidden',
      );
      await seedFace(
        faceId: 'f_old_model',
        photoId: 'p_5',
        embedding: _basisVec(1),
        matchStatus: 'confirmed',
        personId: 'person_old_model',
        modelVersion: 'arcface_v0_legacy',
      );
      await seedFace(
        faceId: 'f_unidentified',
        photoId: 'p_6',
        embedding: _basisVec(1),
        matchStatus: 'unidentified',
        personId: null,
      );

      // Query matching basis(1) must NOT match suggested/dismissed/hidden/oldModel/unidentified
      final nonConfirmedQuery = await matcher.findBestConfirmedMatch(
        queryEmbedding: _basisVec(1),
        embeddingModelVersion: 'arcface_w600k_r50',
        similarityThreshold: 0.7,
      );
      expect(nonConfirmedQuery, isNull);

      // Query matching Maya's confirmed embedding (basis(0)) must return Maya
      final mayaMatch = await matcher.findBestConfirmedMatch(
        queryEmbedding: _twoAxisVec(0.95, 0.31),
        embeddingModelVersion: 'arcface_w600k_r50',
        similarityThreshold: 0.7,
      );
      expect(mayaMatch, isNotNull);
      expect(mayaMatch!.personId, 'person_maya');
      expect(mayaMatch.similarity, greaterThan(0.9));
      expect(mayaMatch.exemplarCount, 1);
    });
  });

  group('OnDeviceFaceRecognitionStage + Drift persistence & People integration',
      () {
    test(
        'null production threshold keeps faces unidentified while injected threshold emits suggested (not confirmed) and excludes from Photo Details & People counts',
        () async {
      await seedPerson('person_maya', 'Maya Patel');
      await seedFace(
        faceId: 'f_maya_ref',
        photoId: 'p_1',
        embedding: _basisVec(0),
        matchStatus: 'confirmed',
        personId: 'person_maya',
      );

      final worker = _MatcherStubWorker({
        'p_2': [_basisVec(0), _basisVec(2)], // 1 matches Maya, 1 unknown
        'p_3': [_basisVec(0)], // tested with null threshold
      });

      // 1. Default null threshold -> stays unidentified
      final defaultCfg = const AiModelConfig(
        scrfdModelPath: '',
        arcfaceModelPath: '',
      );
      expect(defaultCfg.recognitionSimilarityThreshold, isNull);

      await store.saveCompletedPhotoDetections(
        photoId: 'p_3',
        faces: [
          DetectedFaceRecord(
            faceIndex: 0,
            bboxLeft: 10,
            bboxTop: 10,
            bboxRight: 100,
            bboxBottom: 100,
            confidence: 0.92,
            landmarks: const [
              [30, 35],
              [70, 35],
              [50, 55],
              [35, 75],
              [65, 75],
            ],
            embedding: _basisVec(0),
            detectorVersion: defaultCfg.detectorVersion,
            embeddingModelVersion: defaultCfg.embeddingModelVersion,
          ),
        ],
        detectorVersion: defaultCfg.detectorVersion,
        embeddingModelVersion: defaultCfg.embeddingModelVersion,
        recognitionSimilarityThreshold:
            defaultCfg.recognitionSimilarityThreshold,
      );

      final p3Res = await store.readFaceResultsForPhoto('p_3');
      expect(p3Res.single.matchStatus, FaceMatchStatusValues.unidentified);
      expect(p3Res.single.personId, isNull);
      expect(p3Res.single.similarityScore, isNull);

      // 2. Explicit injected threshold -> face 0 becomes 'suggested', face 1 stays 'unidentified'
      await store.saveCompletedPhotoDetections(
        photoId: 'p_2',
        faces: [
          for (var i = 0; i < 2; i++)
            DetectedFaceRecord(
              faceIndex: i,
              bboxLeft: 10.0 + i * 20,
              bboxTop: 10,
              bboxRight: 90.0 + i * 20,
              bboxBottom: 90,
              confidence: 0.94,
              landmarks: const [
                [30, 35],
                [70, 35],
                [50, 55],
                [35, 75],
                [65, 75],
              ],
              embedding: worker.embeddingsByPhotoId['p_2']![i],
              detectorVersion: defaultCfg.detectorVersion,
              embeddingModelVersion: defaultCfg.embeddingModelVersion,
            ),
        ],
        detectorVersion: defaultCfg.detectorVersion,
        embeddingModelVersion: defaultCfg.embeddingModelVersion,
        recognitionSimilarityThreshold: 0.75,
      );

      final p2Results = await store.readFaceResultsForPhoto('p_2');
      p2Results.sort((a, b) => a.faceId.compareTo(b.faceId));
      expect(p2Results, hasLength(2));

      // Face 0: suggested Maya, never confirmed automatically!
      expect(p2Results[0].matchStatus, FaceMatchStatusValues.suggested);
      expect(p2Results[0].personId, 'person_maya');
      expect(p2Results[0].similarityScore, closeTo(1.0, 1e-5));

      // Face 1: unmatched -> unidentified
      expect(p2Results[1].matchStatus, FaceMatchStatusValues.unidentified);
      expect(p2Results[1].personId, isNull);
      expect(p2Results[1].similarityScore, isNull);

      // People album count stays 1 (only p_1, NOT unconfirmed p_2), Photo Details shows [] for p_2!
      final libBeforeAccept = await peopleRepo.loadPeopleLibrary();
      expect(libBeforeAccept.findById('person_maya')!.photoCount, 1);
      expect(libBeforeAccept.unidentifiedFaces, hasLength(3)); // p_3, p_2_0, p_2_1
      expect(await peopleRepo.getPeopleForPhoto('p_2'), isEmpty);

      // Existing confirmed assignment on p_1 untouched
      final p1Res = await store.readFaceResultsForPhoto('p_1');
      expect(p1Res.single.matchStatus, FaceMatchStatusValues.confirmed);
      expect(p1Res.single.personId, 'person_maya');

      // Explicitly accepting suggestion moves p_2 into Maya's People album cleanly
      await peopleRepo.confirmFaceAssignment(
        faceId: p2Results[0].faceId,
        targetPersonId: 'person_maya',
      );
      final libAfterAccept = await peopleRepo.loadPeopleLibrary();
      expect(libAfterAccept.findById('person_maya')!.photoCount, 2);
      expect(await peopleRepo.getPeopleForPhoto('p_2'), hasLength(1));

      // Embedder upgrade preserves confirmed p_1 & p_2 without creating duplicate results
      await store.saveCompletedPhotoDetections(
        photoId: 'p_2',
        faces: [
          for (var i = 0; i < 2; i++)
            DetectedFaceRecord(
              faceIndex: i,
              bboxLeft: 10.0 + i * 20,
              bboxTop: 10,
              bboxRight: 90.0 + i * 20,
              bboxBottom: 90,
              confidence: 0.94,
              landmarks: const [
                [30, 35],
                [70, 35],
                [50, 55],
                [35, 75],
                [65, 75],
              ],
              embedding: worker.embeddingsByPhotoId['p_2']![i],
              detectorVersion: defaultCfg.detectorVersion,
              embeddingModelVersion: 'arcface_v2',
            ),
        ],
        detectorVersion: defaultCfg.detectorVersion,
        embeddingModelVersion: 'arcface_v2',
        recognitionSimilarityThreshold: 0.75,
      );
      final p2AfterUpgrade = await store.readFaceResultsForPhoto('p_2');
      expect(p2AfterUpgrade, hasLength(2));
      expect(p2AfterUpgrade[0].matchStatus, FaceMatchStatusValues.confirmed);
      expect(p2AfterUpgrade[0].personId, 'person_maya');
      expect(p2AfterUpgrade[0].modelVersion, 'arcface_v2');
      // Sanity check photoEntity helper compiles cleanly
      expect(photoEntity('p_1').id, 'p_1');
    });

    test(
        'OnDeviceFaceRecognitionStage.analyzeExplicitBatch emits suggested match when config threshold is injected',
        () async {
      await seedPerson('person_leo', 'Leo Chen');
      await seedFace(
        faceId: 'f_leo_ref',
        photoId: 'p_1',
        embedding: _basisVec(4),
        matchStatus: 'confirmed',
        personId: 'person_leo',
      );

      final tmpDir = await Directory.systemTemp.createTemp('pixora_matcher_');
      try {
        final scrfdFile = File('${tmpDir.path}/scrfd.onnx')..writeAsBytesSync([1]);
        final arcFile = File('${tmpDir.path}/arc.onnx')..writeAsBytesSync([1]);
        final cfg = AiModelConfig(
          scrfdModelPath: scrfdFile.path,
          arcfaceModelPath: arcFile.path,
          recognitionSimilarityThreshold: 0.8,
        );
        final stage = OnDeviceFaceRecognitionStage(
          store: store,
          config: cfg,
          workerFactory: () => _MatcherStubWorker({
            'p_4': [_basisVec(4)],
          }),
          loadPhotoBytes: (p, {inlineBytes}) async => Uint8List.fromList([1]),
          prepareEncodedImage: (
            b, {
            required maxDimension,
            knownWidth,
            knownHeight,
          }) async =>
              AiPreparedImage(
            rgba: Uint8List(4),
            width: 1,
            height: 1,
            originalWidth: 1,
            originalHeight: 1,
          ),
        );

        final res = await stage.analyzeExplicitBatch(photos: [photoEntity('p_4')]);
        expect(res.processedPhotos, 1);
        expect(res.detectedFacesCount, 1);

        final p4Res = await store.readFaceResultsForPhoto('p_4');
        expect(p4Res.single.matchStatus, FaceMatchStatusValues.suggested);
        expect(p4Res.single.personId, 'person_leo');
        expect(p4Res.single.similarityScore, closeTo(1.0, 1e-5));
      } finally {
        if (tmpDir.existsSync()) tmpDir.deleteSync(recursive: true);
      }
    });
  });

  group('Phase 2A: Debug threshold injection, decoupled scoring, and safe diagnostics', () {
    test('production default threshold remains null and release builds ignore debug override',
        () async {
      const prodCfg = AiModelConfig(
        scrfdModelPath: '/tmp/scrfd.onnx',
        arcfaceModelPath: '/tmp/arcface.onnx',
      );
      expect(prodCfg.recognitionSimilarityThreshold, isNull);
      expect(AiModelReadinessService.resolveDebugThresholdOverride(), isNull);

      // Simulate release build (`isDebugBuild = false`) even with --dart-define supplied.
      expect(
        AiModelReadinessService.resolveDebugThresholdOverride(
          rawDefine: '0.62',
          isDebugBuild: false,
        ),
        isNull,
      );

      final modelDir = await Directory.systemTemp.createTemp('pixora_rel_cfg_');
      try {
        File('${modelDir.path}/${AiModelReadinessService.scrfdFileName}')
            .writeAsBytesSync(List<int>.filled(32, 0x08));
        File('${modelDir.path}/${AiModelReadinessService.arcfaceFileName}')
            .writeAsBytesSync(List<int>.filled(32, 0x08));

        final releaseLogs = <String>[];
        final releaseService = AiModelReadinessService(
          modelDirectoryProvider: () async => modelDir.path,
          minValidModelBytes: 16,
          isDebugBuildOverride: false,
          debugThresholdDefineOverride: '0.62',
          debugLogSink: releaseLogs.add,
        );
        final releaseReport = await releaseService.checkReadiness();
        expect(releaseReport.isReady, isTrue);
        expect(releaseReport.config!.recognitionSimilarityThreshold, isNull);
        expect(releaseLogs, isEmpty);

        // Invalid override values in debug mode also fall back safely to null.
        final warnLogs = <String>[];
        expect(
          AiModelReadinessService.resolveDebugThresholdOverride(
            rawDefine: '1.5',
            isDebugBuild: true,
            debugLogSink: warnLogs.add,
          ),
          isNull,
        );
        expect(
          AiModelReadinessService.resolveDebugThresholdOverride(
            rawDefine: 'not_a_number',
            isDebugBuild: true,
            debugLogSink: warnLogs.add,
          ),
          isNull,
        );
        expect(warnLogs, hasLength(2));
      } finally {
        if (modelDir.existsSync()) modelDir.deleteSync(recursive: true);
      }
    });

    test('debug override preserves discovered ONNX model paths and injects threshold',
        () async {
      final modelDir = await Directory.systemTemp.createTemp('pixora_dbg_cfg_');
      try {
        final expectedScrfd =
            '${modelDir.path}/${AiModelReadinessService.scrfdFileName}';
        final expectedArc =
            '${modelDir.path}/${AiModelReadinessService.arcfaceFileName}';
        File(expectedScrfd).writeAsBytesSync(List<int>.filled(32, 0x08));
        File(expectedArc).writeAsBytesSync(List<int>.filled(32, 0x08));

        final logs = <String>[];
        final debugService = AiModelReadinessService(
          modelDirectoryProvider: () async => modelDir.path,
          minValidModelBytes: 16,
          isDebugBuildOverride: true,
          debugThresholdDefineOverride: '0.72',
          debugLogSink: logs.add,
        );
        final report = await debugService.checkReadiness();

        expect(report.isReady, isTrue);
        expect(report.config!.scrfdModelPath, expectedScrfd);
        expect(report.config!.arcfaceModelPath, expectedArc);
        expect(report.config!.recognitionSimilarityThreshold, closeTo(0.72, 1e-9));
        expect(
          logs.single,
          contains('recognition_threshold=0.72'),
        );
      } finally {
        if (modelDir.existsSync()) modelDir.deleteSync(recursive: true);
      }
    });

    test('candidate scoring works independently of null threshold and rejection reasons are explicit',
        () async {
      // Static scoring with null threshold
      final staticEval = CosineIdentityMatcher.evaluateAgainstReferences(
        queryEmbedding: _twoAxisVec(4.0, 3.0), // cos with e0 is 0.8
        referencesByPersonId: {
          'p_maya': [_basisVec(0)],
          'p_leo': [_basisVec(1)],
        },
        displayNamesByPersonId: const {
          'p_maya': 'Maya Patel',
          'p_leo': 'Leo Chen',
        },
        similarityThreshold: null,
      );
      expect(staticEval.bestCandidatePersonId, 'p_maya');
      expect(staticEval.bestCandidateDisplayName, 'Maya Patel');
      expect(staticEval.bestSimilarity, closeTo(0.8, 1e-5));
      expect(staticEval.acceptedSuggestion, isNull);
      expect(
        staticEval.rejectionReason,
        MatchDecisionRejectionReason.nullThreshold,
      );

      // DB-backed evaluation: missing references -> tie -> insufficient -> accepted
      final emptyEval = await matcher.evaluateBatchAgainstConfirmed(
        queryEmbeddings: [_basisVec(0)],
        embeddingModelVersion: 'arcface_w600k_r50',
        similarityThreshold: null,
      );
      expect(emptyEval.confirmedIdentitiesCount, 0);
      expect(emptyEval.validReferenceEmbeddingsCount, 0);
      expect(
        emptyEval.faceEvaluations.single.rejectionReason,
        MatchDecisionRejectionReason.missingReferences,
      );

      await seedPerson('person_maya', 'Maya Patel');
      await seedFace(
        faceId: 'f_maya_1',
        photoId: 'p_1',
        embedding: _basisVec(0),
        matchStatus: 'confirmed',
        personId: 'person_maya',
      );
      await seedFace(
        faceId: 'f_maya_2',
        photoId: 'p_2',
        embedding: _basisVec(0),
        matchStatus: 'confirmed',
        personId: 'person_maya',
      );
      await seedPerson('person_sofia', 'Sofia Khan');
      await seedFace(
        faceId: 'f_sofia_1',
        photoId: 'p_3',
        embedding: _basisVec(1),
        matchStatus: 'confirmed',
        personId: 'person_sofia',
      );

      final debugLogs = <String>[];
      final diagMatcher = CosineIdentityMatcher(
        database: db,
        isDebugBuildOverride: true,
        debugLogSink: debugLogs.add,
      );

      // 1) Null threshold scores Maya (~0.8) yet rejects suggestion with nullThreshold
      final nullThreshEval = await diagMatcher.evaluateBatchAgainstConfirmed(
        queryEmbeddings: [_twoAxisVec(4.0, 3.0)],
        embeddingModelVersion: 'arcface_w600k_r50',
        similarityThreshold: null,
        excludePhotoId: 'p_4',
      );
      expect(nullThreshEval.confirmedIdentitiesCount, 2);
      expect(nullThreshEval.validReferenceEmbeddingsCount, 3);
      expect(nullThreshEval.evaluatedFacesCount, 1);
      expect(nullThreshEval.faceEvaluations.single.bestCandidatePersonId, 'person_maya');
      expect(nullThreshEval.faceEvaluations.single.bestCandidateDisplayName, 'Maya Patel');
      expect(nullThreshEval.faceEvaluations.single.bestSimilarity, closeTo(0.8, 1e-5));
      expect(nullThreshEval.faceEvaluations.single.acceptedSuggestion, isNull);
      expect(
        nullThreshEval.faceEvaluations.single.rejectionReason,
        MatchDecisionRejectionReason.nullThreshold,
      );

      // 2) Tie between Maya (e0) and Sofia (e1) on equal-angle query
      final tieEval = await diagMatcher.evaluateBatchAgainstConfirmed(
        queryEmbeddings: [_twoAxisVec(1.0, 1.0)],
        embeddingModelVersion: 'arcface_w600k_r50',
        similarityThreshold: 0.5,
      );
      expect(tieEval.faceEvaluations.single.acceptedSuggestion, isNull);
      expect(
        tieEval.faceEvaluations.single.rejectionReason,
        MatchDecisionRejectionReason.tie,
      );

      // 3) Insufficient similarity
      final lowEval = await diagMatcher.evaluateBatchAgainstConfirmed(
        queryEmbeddings: [_twoAxisVec(4.0, 3.0)],
        embeddingModelVersion: 'arcface_w600k_r50',
        similarityThreshold: 0.9,
      );
      expect(lowEval.faceEvaluations.single.bestSimilarity, closeTo(0.8, 1e-5));
      expect(lowEval.faceEvaluations.single.acceptedSuggestion, isNull);
      expect(
        lowEval.faceEvaluations.single.rejectionReason,
        MatchDecisionRejectionReason.insufficientSimilarity,
      );

      // 4) Accepted
      final okEval = await diagMatcher.evaluateBatchAgainstConfirmed(
        queryEmbeddings: [_twoAxisVec(4.0, 3.0)],
        embeddingModelVersion: 'arcface_w600k_r50',
        similarityThreshold: 0.75,
      );
      expect(okEval.faceEvaluations.single.isAccepted, isTrue);
      expect(okEval.faceEvaluations.single.acceptedSuggestion!.personId, 'person_maya');
      expect(okEval.faceEvaluations.single.rejectionReason, isNull);
    });

    test('null threshold never persists suggestions, preserves confirmed assignments, and emits non-biometric debug logs',
        () async {
      await seedPerson('person_maya', 'Maya Patel');
      await seedFace(
        faceId: 'f_ref_maya',
        photoId: 'p_1',
        embedding: _basisVec(0),
        matchStatus: 'confirmed',
        personId: 'person_maya',
      );

      // Distinctive synthetic embedding values that must NEVER leak into logs.
      final queryEmb = Float32List(512);
      queryEmb[0] = 0.918273;
      queryEmb[1] = 0.314159;
      queryEmb[2] = 0.271828;

      final logs = <String>[];
      final diagStore = DriftFaceDetectionStore(
        database: db,
        isDebugBuildOverride: true,
        debugLogSink: logs.add,
      );

      final modelDir = await Directory.systemTemp.createTemp('pixora_p2a_null_');
      try {
        File('${modelDir.path}/${AiModelReadinessService.scrfdFileName}')
            .writeAsBytesSync(List<int>.filled(32, 0x08));
        File('${modelDir.path}/${AiModelReadinessService.arcfaceFileName}')
            .writeAsBytesSync(List<int>.filled(32, 0x08));

        final readiness = await AiModelReadinessService(
          modelDirectoryProvider: () async => modelDir.path,
          minValidModelBytes: 16,
          isDebugBuildOverride: true,
          debugThresholdDefineOverride: '',
        ).checkReadiness();

        // Production default threshold from readiness is null.
        expect(readiness.config!.recognitionSimilarityThreshold, isNull);

        final stage = OnDeviceFaceRecognitionStage(
          store: diagStore,
          config: readiness.config,
          workerFactory: () => _MatcherStubWorker({'p_4': [queryEmb]}),
          loadPhotoBytes: (p, {inlineBytes}) async => Uint8List.fromList([1]),
          prepareEncodedImage: (
            b, {
            required maxDimension,
            knownWidth,
            knownHeight,
          }) async =>
              AiPreparedImage(
            rgba: Uint8List(4),
            width: 1,
            height: 1,
            originalWidth: 1,
            originalHeight: 1,
          ),
          isDebugBuildOverride: true,
          debugLogSink: logs.add,
        );

        await stage.analyzeExplicitBatch(photos: [photoEntity('p_4')]);

        // Null threshold: face persisted as unidentified with no personId/similarityScore.
        final p4Res = await diagStore.readFaceResultsForPhoto('p_4');
        expect(p4Res.single.matchStatus, FaceMatchStatusValues.unidentified);
        expect(p4Res.single.personId, isNull);
        expect(p4Res.single.similarityScore, isNull);

        // Existing confirmed identity remains intact.
        final p1Res = await diagStore.readFaceResultsForPhoto('p_1');
        expect(p1Res.single.matchStatus, FaceMatchStatusValues.confirmed);
        expect(p1Res.single.personId, 'person_maya');

        // Diagnostics observed ONNX completion, detected faces, confirmed refs,
        // candidate identity + similarity, null_threshold rejection, and persistence.
        final joined = logs.join('\n');
        expect(joined, contains('onnx_inference_complete'));
        expect(joined, contains('detected_faces=1'));
        expect(joined, contains('confirmed_identities=1'));
        expect(joined, contains('valid_reference_embeddings=1'));
        expect(joined, contains('evaluated_faces=1'));
        expect(joined, contains('candidate_person_id=person_maya'));
        expect(joined, contains('candidate_name="Maya Patel"'));
        expect(joined, contains('decision=rejected'));
        expect(joined, contains('reason=null_threshold'));
        expect(joined, contains('final_match_status=unidentified'));
        expect(joined, contains('persistence_complete'));

        // Strictly verify NO biometric vector values or image bytes leak into logs.
        expect(joined, isNot(contains('0.314159')));
        expect(joined, isNot(contains('0.271828')));
        expect(joined, isNot(contains('0.918273')));
        expect(joined, isNot(contains('Float32List')));
        expect(joined, isNot(contains('embeddingBlob')));
        expect(joined, isNot(contains('landmarks')));
        expect(joined, isNot(contains('rgba')));
      } finally {
        if (modelDir.existsSync()) modelDir.deleteSync(recursive: true);
      }
    });

    test('debug threshold enables suggestions via discovered ONNX paths while release mode silences all diagnostic logs',
        () async {
      await seedPerson('person_maya', 'Maya Patel');
      await seedFace(
        faceId: 'f_ref_maya',
        photoId: 'p_1',
        embedding: _basisVec(0),
        matchStatus: 'confirmed',
        personId: 'person_maya',
      );

      final modelDir = await Directory.systemTemp.createTemp('pixora_p2a_dbg_');
      try {
        File('${modelDir.path}/${AiModelReadinessService.scrfdFileName}')
            .writeAsBytesSync(List<int>.filled(32, 0x08));
        File('${modelDir.path}/${AiModelReadinessService.arcfaceFileName}')
            .writeAsBytesSync(List<int>.filled(32, 0x08));

        // Part A: Debug mode with override enables 'suggested' match cleanly
        final dbgLogs = <String>[];
        final dbgReadiness = await AiModelReadinessService(
          modelDirectoryProvider: () async => modelDir.path,
          minValidModelBytes: 16,
          isDebugBuildOverride: true,
          debugThresholdDefineOverride: '0.75',
          debugLogSink: dbgLogs.add,
        ).checkReadiness();

        final dbgStore = DriftFaceDetectionStore(
          database: db,
          isDebugBuildOverride: true,
          debugLogSink: dbgLogs.add,
        );
        final dbgStage = OnDeviceFaceRecognitionStage(
          store: dbgStore,
          config: dbgReadiness.config,
          workerFactory: () => _MatcherStubWorker({
            'p_5': [_twoAxisVec(4.0, 3.0)], // 0.8 similarity >= 0.75
          }),
          loadPhotoBytes: (p, {inlineBytes}) async => Uint8List.fromList([1]),
          prepareEncodedImage: (
            b, {
            required maxDimension,
            knownWidth,
            knownHeight,
          }) async =>
              AiPreparedImage(
            rgba: Uint8List(4),
            width: 1,
            height: 1,
            originalWidth: 1,
            originalHeight: 1,
          ),
          isDebugBuildOverride: true,
          debugLogSink: dbgLogs.add,
        );

        await dbgStage.analyzeExplicitBatch(photos: [photoEntity('p_5')]);

        final p5Res = await dbgStore.readFaceResultsForPhoto('p_5');
        expect(p5Res.single.matchStatus, FaceMatchStatusValues.suggested);
        expect(p5Res.single.personId, 'person_maya');
        expect(p5Res.single.similarityScore, closeTo(0.8, 1e-5));
        // Must remain unconfirmed in People albums until user accepts
        final lib = await peopleRepo.loadPeopleLibrary();
        expect(lib.findById('person_maya')!.photoCount, 1);

        final dbgJoined = dbgLogs.join('\n');
        expect(dbgJoined, contains('decision=accepted'));
        expect(dbgJoined, contains('final_match_status=suggested'));

        // Part B: Release mode suppresses logs AND ignores debug override
        final relLogs = <String>[];
        final relReadiness = await AiModelReadinessService(
          modelDirectoryProvider: () async => modelDir.path,
          minValidModelBytes: 16,
          isDebugBuildOverride: false,
          debugThresholdDefineOverride: '0.75',
          debugLogSink: relLogs.add,
        ).checkReadiness();
        expect(relReadiness.config!.recognitionSimilarityThreshold, isNull);

        final relStore = DriftFaceDetectionStore(
          database: db,
          isDebugBuildOverride: false,
          debugLogSink: relLogs.add,
        );
        final relStage = OnDeviceFaceRecognitionStage(
          store: relStore,
          config: relReadiness.config,
          workerFactory: () => _MatcherStubWorker({
            'p_6': [_twoAxisVec(4.0, 3.0)],
          }),
          loadPhotoBytes: (p, {inlineBytes}) async => Uint8List.fromList([1]),
          prepareEncodedImage: (
            b, {
            required maxDimension,
            knownWidth,
            knownHeight,
          }) async =>
              AiPreparedImage(
            rgba: Uint8List(4),
            width: 1,
            height: 1,
            originalWidth: 1,
            originalHeight: 1,
          ),
          isDebugBuildOverride: false,
          debugLogSink: relLogs.add,
        );

        await relStage.analyzeExplicitBatch(photos: [photoEntity('p_6')]);

        final p6Res = await relStore.readFaceResultsForPhoto('p_6');
        expect(p6Res.single.matchStatus, FaceMatchStatusValues.unidentified);
        expect(p6Res.single.personId, isNull);
        expect(relLogs, isEmpty);
      } finally {
        if (modelDir.existsSync()) modelDir.deleteSync(recursive: true);
      }
    });
  });
}
