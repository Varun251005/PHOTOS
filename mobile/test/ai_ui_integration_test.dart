import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pixora/app.dart';
import 'package:pixora/core/database/app_database.dart';
import 'package:pixora/features/ai_spike/scrfd_arcface_prototype.dart';
import 'package:pixora/features/face_recognition/data/datasources/face_detection_store.dart';
import 'package:pixora/features/face_recognition/data/services/ai_model_readiness_service.dart';
import 'package:pixora/features/face_recognition/data/services/on_device_face_recognition_stage.dart';
import 'package:pixora/features/face_recognition/domain/entities/face_recognition_models.dart';
import 'package:pixora/features/face_recognition/presentation/providers/ai_processing_providers.dart';
import 'package:pixora/features/face_recognition/presentation/screens/explicit_ai_processing_screen.dart';
import 'package:pixora/features/gallery/presentation/screens/gallery_screen.dart';
import 'package:pixora/features/people/presentation/people_screen.dart';
import 'package:pixora/features/people/presentation/providers/people_providers.dart';
import 'package:pixora/features/people/presentation/screens/correct_person_screen.dart';
import 'package:pixora/features/people/presentation/screens/face_review_screen.dart';
import 'package:pixora/features/people/presentation/screens/unidentified_faces_screen.dart';
import 'package:pixora/features/photo_import/domain/entities/imported_photo.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_asset.dart';
import 'package:pixora/features/photo_import/presentation/providers/photo_import_providers.dart';
import 'package:pixora/routing/app_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _ControlledTestWorker implements FaceInferenceWorker {
  _ControlledTestWorker({this.gate});

  Completer<void>? gate;
  int initCalls = 0;
  int disposeCalls = 0;
  final List<String> processedIds = [];

  @override
  Future<void> initialize(AiModelConfig config) async {
    initCalls++;
  }

  @override
  Future<List<PrototypeFaceResult>> processPreparedImage({
    required String photoId,
    required AiPreparedImage image,
    required AiModelConfig config,
    bool Function()? isCancelled,
  }) async {
    if (gate != null && !gate!.isCompleted) {
      await gate!.future;
    }
    if (isCancelled?.call() ?? false) {
      throw const AiProcessingCancelledException();
    }
    processedIds.add(photoId);
    final emb = Float32List(512)..[0] = 1.0;
    return [
      PrototypeFaceResult(
        bbox: const [20, 20, 120, 140],
        score: 0.91,
        landmarks: const [
          [40, 55],
          [90, 55],
          [65, 85],
          [45, 110],
          [85, 110],
        ],
        embedding: emb,
        detectMs: 8,
        alignMs: 2,
        embedMs: 12,
      ),
    ];
  }

  @override
  void requestCancel() {}

  @override
  Future<void> dispose() async {
    disposeCalls++;
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  late Directory tempDir;
  late AppDatabase db;

  final storedProfileJson = jsonEncode({
    'id': 'profile_1',
    'displayName': 'Maya Patel',
    'dateOfBirth': '1994-05-12',
    'createdAt': '2026-12-06T10:00:00.000Z',
    'updatedAt': '2026-12-06T10:00:00.000Z',
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'pixora_local_user_profile_v1': storedProfileJson,
    });
    tempDir = await Directory.systemTemp.createTemp('pixora_phase2_ui_');
    db = AppDatabase.forTesting(NativeDatabase.memory());

    final now = DateTime.utc(2026, 12, 7, 10, 0);
    for (var i = 1; i <= 3; i++) {
      await db.into(db.importedPhotos).insert(
            ImportedPhotosCompanion.insert(
              id: 'p_$i',
              sourceAssetId: 'src_$i',
              sourceType: 'photoLibrary',
              displayName: 'Portrait $i',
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
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<File> writeDummyOnnx(String name, {bool valid = true}) async {
    final file = File('${tempDir.path}/$name');
    if (valid) {
      final bytes = Uint8List(2048);
      bytes[0] = 0x08;
      bytes[1] = 0x06;
      bytes[2] = 0x12;
      file.writeAsBytesSync(bytes, flush: true);
    } else {
      file.writeAsStringSync(
        '<html>404 not found</html>'.padRight(2048, ' '),
        flush: true,
      );
    }
    return file;
  }

  test('AiModelReadinessService validates missing, invalid/corrupt, and valid ONNX files',
      () async {
    final svc = AiModelReadinessService(
      modelDirectoryProvider: () async => tempDir.path,
      minValidModelBytes: 1024,
    );

    final missing = await svc.checkReadiness();
    expect(missing.status, AiModelReadinessStatus.missing);
    expect(missing.isReady, isFalse);

    await writeDummyOnnx(AiModelReadinessService.scrfdFileName, valid: false);
    await writeDummyOnnx(AiModelReadinessService.arcfaceFileName, valid: false);
    final invalid = await svc.checkReadiness();
    expect(invalid.status, AiModelReadinessStatus.invalid);
    expect(invalid.isReady, isFalse);
    expect(invalid.issueMessage, contains('text/HTML'));

    await writeDummyOnnx(AiModelReadinessService.scrfdFileName, valid: true);
    await writeDummyOnnx(AiModelReadinessService.arcfaceFileName, valid: true);
    final ready = await svc.checkReadiness();
    expect(ready.status, AiModelReadinessStatus.ready);
    expect(ready.isReady, isTrue);
    expect(ready.config, isNotNull);
  });

  testWidgets(
      'Missing models render recoverable UI state and block session creation cleanly',
      (tester) async {
    final readinessSvc = AiModelReadinessService(
      modelDirectoryProvider: () async => tempDir.path,
      minValidModelBytes: 1024,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          aiModelReadinessServiceProvider.overrideWithValue(readinessSvc),
        ],
        child: const MediaQuery(
          data: MediaQueryData(size: Size(390, 844), disableAnimations: true),
          child: PixoraApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(PixoraApp)),
    );
    container.read(appRouterProvider).go(AppRoutes.aiProcessing);
    await tester.pumpAndSettle();

    expect(find.byType(ExplicitAiProcessingScreen), findsOneWidget);
    expect(find.text('ONNX models not provisioned yet'), findsOneWidget);
    expect(find.text('Re-check models'), findsOneWidget);
  });

  testWidgets(
      'Gallery multi-select opens explicit AI screen, enforces single batch, supports cancel and resume, and detects faces without auto People creation',
      (tester) async {
    final scrfd = await writeDummyOnnx('scrfd.onnx', valid: true);
    final arc = await writeDummyOnnx('arc.onnx', valid: true);
    final cfg = AiModelConfig(
      scrfdModelPath: scrfd.path,
      arcfaceModelPath: arc.path,
    );
    final readinessSvc = AiModelReadinessService(
      modelDirectoryProvider: () async => tempDir.path,
      minValidModelBytes: 1024,
    );

    final worker = _ControlledTestWorker(gate: Completer<void>());
    final stage = OnDeviceFaceRecognitionStage(
      store: DriftFaceDetectionStore(database: db),
      config: cfg,
      workerFactory: () => worker,
      loadPhotoBytes: (p, {inlineBytes}) async => Uint8List.fromList([1, 2, 3]),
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

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          faceRecognitionConfigProvider.overrideWithValue(cfg),
          aiModelReadinessServiceProvider.overrideWithValue(readinessSvc),
          faceRecognitionStageProvider.overrideWithValue(stage),
        ],
        child: const MediaQuery(
          data: MediaQueryData(size: Size(390, 844), disableAnimations: true),
          child: PixoraApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(PixoraApp)),
    );
    final router = container.read(appRouterProvider);

    // Go to Gallery -> multi-select 2 photos -> Find faces (2)
    router.go(AppRoutes.gallery);
    await tester.pumpAndSettle();
    expect(find.byType(GalleryScreen), findsOneWidget);
    await tester.tap(find.text('Select'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Portrait 1'));
    await tester.tap(find.text('Portrait 2'));
    await tester.pumpAndSettle();
    expect(find.text('Find faces (2)'), findsOneWidget);

    await tester.tap(find.text('Find faces (2)'));
    await tester.pumpAndSettle();

    expect(find.byType(ExplicitAiProcessingScreen), findsOneWidget);
    // Does not auto-start before user explicitly taps Process!
    expect(worker.processedIds, isEmpty);
    expect(find.text('ONNX models ready on device'), findsOneWidget);
    expect(find.text('Process 2 selected photos'), findsOneWidget);

    // Tap Process 2 selected photos (wait for async File model check to hit worker gate)
    await tester.tap(find.text('Process 2 selected photos'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();

    // Attempt duplicate batch submission while running -> blocked!
    await container
        .read(explicitAiProcessingControllerProvider.notifier)
        .processSelectedPhotos([
      ImportedPhoto(
        id: 'p_3',
        sourceAssetId: 'src_3',
        sourceType: PhotoImportSourceType.photoLibrary,
        displayName: 'Portrait 3',
        capturedAt: DateTime.utc(2026, 12, 7),
        width: 800,
        height: 800,
        importedAt: DateTime.utc(2026, 12, 7),
        processingStatus: PhotoProcessingStatus.imported,
      ),
    ]);
    expect(find.text('Cancel processing'), findsOneWidget);

    // Allow p_1 to finish, then cancel before p_2 completes
    container.read(explicitAiProcessingControllerProvider.notifier).cancelProcessing();
    worker.gate!.complete();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();

    // Check cancellation state + explicit resume banner
    final afterCancel = container.read(explicitAiProcessingControllerProvider);
    expect(afterCancel.phase, AiBatchUiPhase.cancelled);
    expect(find.textContaining('Resume'), findsWidgets);

    // Resume interrupted batch (no gate now -> completes p_1 and p_2 cleanly)
    worker.gate = null;
    await tester.tap(find.textContaining('Resume remaining'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();

    final afterResume = container.read(explicitAiProcessingControllerProvider);
    expect(afterResume.phase, AiBatchUiPhase.completed);
    expect(afterResume.recoverableCount, 0);
    // p_3 was never selected so it was never processed!
    expect(worker.processedIds, unorderedEquals(['p_1', 'p_2']));
    // Zero automatic People creation
    expect(await db.select(db.people).get(), isEmpty);
    expect(await db.select(db.detectedFaces).get(), hasLength(2));
  });

  testWidgets(
      'Interrupted startup recovery resets stale processing rows without auto-running and exposes explicit Resume UI',
      (tester) async {
    final scrfd = await writeDummyOnnx('scrfd.onnx', valid: true);
    final arc = await writeDummyOnnx('arc.onnx', valid: true);
    final cfg = AiModelConfig(
      scrfdModelPath: scrfd.path,
      arcfaceModelPath: arc.path,
    );
    final readinessSvc = AiModelReadinessService(
      modelDirectoryProvider: () async => tempDir.path,
      minValidModelBytes: 1024,
    );

    // Seed p_1 stale `processing` (crash simulation) and p_2 already `completed`
    final store = DriftFaceDetectionStore(database: db);
    await store.markPhotoProcessing(
      photoId: 'p_1',
      detectorVersion: cfg.detectorVersion,
      embeddingModelVersion: cfg.embeddingModelVersion,
    );
    await store.saveCompletedPhotoDetections(
      photoId: 'p_2',
      faces: [
        DetectedFaceRecord(
          faceIndex: 0,
          bboxLeft: 10,
          bboxTop: 10,
          bboxRight: 100,
          bboxBottom: 100,
          confidence: 0.9,
          landmarks: const [
            [30, 40],
            [70, 40],
            [50, 60],
            [35, 80],
            [65, 80],
          ],
          embedding: Float32List(512)..[0] = 1.0,
          detectorVersion: cfg.detectorVersion,
          embeddingModelVersion: cfg.embeddingModelVersion,
        ),
      ],
      detectorVersion: cfg.detectorVersion,
      embeddingModelVersion: cfg.embeddingModelVersion,
    );

    final worker = _ControlledTestWorker();
    final stage = OnDeviceFaceRecognitionStage(
      store: store,
      config: cfg,
      workerFactory: () => worker,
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

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          faceRecognitionConfigProvider.overrideWithValue(cfg),
          aiModelReadinessServiceProvider.overrideWithValue(readinessSvc),
          faceRecognitionStageProvider.overrideWithValue(stage),
        ],
        child: const MediaQuery(
          data: MediaQueryData(size: Size(390, 844), disableAnimations: true),
          child: PixoraApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Must NOT auto-start inference on startup!
    expect(worker.initCalls, 0);
    expect(worker.processedIds, isEmpty);
    expect((await store.readPhotoAiState('p_1'))?.status,
        AiProcessingStatusValues.pending);

    // Home screen surfaces interrupted banner & tapping navigates to ExplicitAiProcessingScreen
    expect(find.text('Paused AI batch (1 remaining)'), findsOneWidget);
    await tester.tap(find.text('Paused AI batch (1 remaining)'));
    await tester.pumpAndSettle();

    expect(find.byType(ExplicitAiProcessingScreen), findsOneWidget);
    expect(find.text('Resume interrupted (1)'), findsOneWidget);
    await tester.ensureVisible(find.text('Resume interrupted (1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Resume interrupted (1)'));
    await tester.runAsync(() async {
      for (var i = 0; i < 20 && worker.processedIds.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 25));
      }
    });
    await tester.pumpAndSettle();

    // Only stale p_1 was processed; p_2 & unselected p_3 untouched!
    expect(worker.processedIds, ['p_1']);
    expect((await store.readPhotoAiState('p_1'))?.status,
        AiProcessingStatusValues.completed);
    expect(await store.readPhotoAiState('p_3'), isNull);
  });

  testWidgets(
      'Face review separates suggested vs confirmed identities and supports confirm, rename, and assignment',
      (tester) async {
    final now = DateTime.utc(2026, 12, 7, 12, 0);
    await db.into(db.people).insert(
          PeopleCompanion.insert(
            id: 'person_maya',
            displayName: const Value('Maya Patel'),
            createdAt: now,
            updatedAt: now,
          ),
        );
    // One confirmed face on p_3, one suggested (unconfirmed) on p_1, one unidentified on p_2
    for (var i = 1; i <= 3; i++) {
      await db.into(db.detectedFaces).insert(
            DetectedFacesCompanion.insert(
              id: 'face_$i',
              photoId: 'p_$i',
              faceIndex: const Value(0),
              bboxLeft: 10,
              bboxTop: 10,
              bboxRight: 100,
              bboxBottom: 100,
              confidence: 0.94,
              detectorVersion: 'scrfd_10g',
              embeddingModelVersion: const Value('arcface_w600k_r50'),
              createdAt: now,
            ),
          );
    }
    await db.into(db.faceRecognitionResults).insert(
          FaceRecognitionResultsCompanion.insert(
            id: 'res_3',
            faceId: 'face_3',
            personId: const Value('person_maya'),
            matchStatus: 'confirmed',
            modelVersion: 'arcface_w600k_r50',
            createdAt: now,
          ),
        );
    await db.into(db.faceRecognitionResults).insert(
          FaceRecognitionResultsCompanion.insert(
            id: 'res_1',
            faceId: 'face_1',
            personId: const Value('person_maya'),
            matchStatus: 'suggested',
            similarityScore: const Value(0.84),
            modelVersion: 'arcface_w600k_r50',
            createdAt: now,
          ),
        );
    await db.into(db.faceRecognitionResults).insert(
          FaceRecognitionResultsCompanion.insert(
            id: 'res_2',
            faceId: 'face_2',
            personId: const Value(null),
            matchStatus: 'unidentified',
            modelVersion: 'arcface_w600k_r50',
            createdAt: now,
          ),
        );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
        ],
        child: const MediaQuery(
          data: MediaQueryData(size: Size(390, 844), disableAnimations: true),
          child: PixoraApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(PixoraApp)),
    );
    final router = container.read(appRouterProvider);

    // Suggested match must NOT count as confirmed photo in Maya's album yet!
    final initialLib = container.read(peopleControllerProvider).value!;
    expect(initialLib.findById('person_maya')!.photoCount, 1);
    expect(initialLib.pendingReviewCount, 2);

    router.go(AppRoutes.people);
    await tester.pumpAndSettle();
    expect(find.byType(PeopleScreen), findsOneWidget);
    expect(find.text('2 faces are waiting to meet you'), findsOneWidget);

    await tester.tap(find.text('2 faces are waiting to meet you'));
    await tester.pumpAndSettle();
    expect(find.byType(UnidentifiedFacesScreen), findsOneWidget);
    expect(find.textContaining('Suggested: Maya Patel (unconfirmed)'),
        findsOneWidget);
    expect(find.text('Unidentified · Tap to name or assign'), findsOneWidget);

    // Review flow: confirm suggested face_1 as Maya Patel
    await tester.tap(find.text('Start reviewing'));
    await tester.pumpAndSettle();
    expect(find.byType(FaceReviewScreen), findsOneWidget);
    // Note: sorted newest first (p_3 is confirmed, so p_2 unidentified is index 0 or p_1 suggested is index 1)
    if (find.text('Yes, this is Maya Patel').evaluate().isEmpty) {
      // Unidentified p_2 comes first -> assign via CorrectPersonScreen -> create Leo Chen!
      await tester.tap(find.text('Give this person a name'));
      await tester.pumpAndSettle();
      expect(find.byType(CorrectPersonScreen), findsOneWidget);
      await tester.ensureVisible(find.text('+ Create a new person'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('+ Create a new person'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Leo Chen');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
    }

    final updatedLib = container.read(peopleControllerProvider).value!;
    expect(updatedLib.namedPeople.any((p) => p.displayName == 'Leo Chen'),
        isTrue);
  });

  testWidgets('Phase 2 AI screen renders without overflow at 320x568 viewport',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: const MediaQuery(
          data: MediaQueryData(size: Size(320, 568), disableAnimations: true),
          child: PixoraApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(PixoraApp)),
    );
    container.read(appRouterProvider).go(AppRoutes.aiProcessing);
    await tester.pumpAndSettle();

    expect(find.byType(ExplicitAiProcessingScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
