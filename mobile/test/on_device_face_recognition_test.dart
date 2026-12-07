import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixora/core/database/app_database.dart';
import 'package:pixora/features/ai_spike/persistent_ai_worker.dart';
import 'package:pixora/features/ai_spike/scrfd_arcface_prototype.dart';
import 'package:pixora/features/face_recognition/data/datasources/face_detection_store.dart';
import 'package:pixora/features/face_recognition/data/services/image_decoder_preparer.dart';
import 'package:pixora/features/face_recognition/data/services/on_device_face_recognition_stage.dart';
import 'package:pixora/features/face_recognition/domain/entities/face_recognition_models.dart';
import 'package:pixora/features/photo_import/data/datasources/drift_photo_storage.dart';
import 'package:pixora/features/photo_import/data/datasources/file_import_datasource.dart';
import 'package:pixora/features/photo_import/data/datasources/photo_library_datasource.dart';
import 'package:pixora/features/photo_import/data/repositories/photo_import_repository_impl.dart';
import 'package:pixora/features/photo_import/domain/entities/imported_photo.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_asset.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_import_progress.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_permission_status.dart';
import 'package:pixora/features/photo_import/domain/repositories/photo_import_repository.dart';
import 'package:pixora/features/photo_import/domain/services/photo_processing_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeInferenceWorker implements FaceInferenceWorker {
  _FakeInferenceWorker({
    this.perPhotoDelay = Duration.zero,
  });

  final Duration perPhotoDelay;

  int initializeCalls = 0;
  int disposeCalls = 0;
  int cancelCalls = 0;
  final List<String> processedOrder = [];
  bool failNext = false;
  String? failPhotoId;
  bool _cancelled = false;
  int _inFlight = 0;
  int maxConcurrent = 0;

  @override
  Future<void> initialize(AiModelConfig config) async {
    initializeCalls++;
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }

  @override
  Future<List<PrototypeFaceResult>> processPreparedImage({
    required String photoId,
    required AiPreparedImage image,
    required AiModelConfig config,
    bool Function()? isCancelled,
  }) async {
    _inFlight++;
    maxConcurrent = math.max(maxConcurrent, _inFlight);
    try {
      if (isCancelled?.call() ?? false) {
        throw const AiProcessingCancelledException('Cancelled before worker inference.');
      }
      if (perPhotoDelay > Duration.zero) {
        await Future<void>.delayed(perPhotoDelay);
      }
      if (_cancelled || (isCancelled?.call() ?? false)) {
        throw const AiProcessingCancelledException('Cancelled during worker inference.');
      }
      if (failNext || photoId == failPhotoId) {
        failNext = false;
        throw StateError('Simulated inference failure on $photoId');
      }
      processedOrder.add(photoId);

      // Return an unnormalized vector to verify normalization & 512-D validation.
      final emb = Float32List(512);
      emb[0] = 3.0;
      emb[1] = 4.0;
      return [
        PrototypeFaceResult(
          bbox: [10.0, 20.0, 110.0, 140.0],
          score: 0.92,
          landmarks: const [
            [35.0, 50.0],
            [80.0, 50.0],
            [58.0, 75.0],
            [40.0, 105.0],
            [76.0, 105.0],
          ],
          embedding: emb,
          detectMs: 12.0,
          alignMs: 2.0,
          embedMs: 18.0,
        ),
      ];
    } finally {
      _inFlight--;
    }
  }

  @override
  void requestCancel() {
    cancelCalls++;
    _cancelled = true;
  }

  @override
  Future<void> dispose() async {
    disposeCalls++;
  }
}

class _StubLibrary implements PhotoLibraryDataSource {
  @override
  Future<PhotoPermissionState> checkPermission() async =>
      PhotoPermissionState.authorized;
  @override
  Future<PhotoLibraryPage> fetchPage({required int page, required int pageSize}) async =>
      const PhotoLibraryPage(assets: [], totalCount: 0, hasMore: false);
  @override
  Future<Uint8List?> fetchThumbnail(String assetId, {int size = 256}) async =>
      null;
  @override
  Future<String?> fetchOriginalFilePath(String assetId) async => null;
  @override
  Future<Uint8List?> fetchOriginalBytes(String assetId) async => null;
  @override
  Future<DeviceAssetDeleteResult> deleteOriginalAssets(
    List<String> assetIds,
  ) async =>
      const DeviceAssetDeleteResult(
        deletedIds: {},
        missingIds: {},
        failedIds: {},
        outcome: DeviceAssetDeleteOutcome.failed,
      );
  @override
  Future<void> openSettings() async {}
  @override
  Future<PhotoPermissionState> presentLimitedPicker() async =>
      PhotoPermissionState.limited;
  @override
  Future<PhotoPermissionState> requestPermission() async =>
      PhotoPermissionState.authorized;
}

class _StubFiles implements FileImportDataSource {
  @override
  Future<PhotoAsset?> capturePhoto() async => null;
  @override
  Future<List<PhotoAsset>> pickFilesOrFolder() async => const [];
}

class _TestDriftStorage extends DriftLocalPhotoStorage {
  _TestDriftStorage({
    required super.database,
    required this.tempRoot,
  });

  final Directory tempRoot;

  @override
  Future<Uint8List?> generateOptimizedThumbnail(
    Uint8List sourceBytes, {
    int targetWidth = 360,
  }) async {
    return sourceBytes;
  }

  @override
  Future<String> storeThumbnailBytes(String photoId, Uint8List bytes) async {
    final file = File('${tempRoot.path}/$photoId.png');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }
}

Future<void> _insertDummyPhoto(AppDatabase db, String id, String srcId) async {
  final now = DateTime.utc(2026, 12, 7);
  await db.into(db.importedPhotos).insert(
        ImportedPhotosCompanion.insert(
          id: id,
          sourceAssetId: srcId,
          sourceType: PhotoImportSourceType.filesAndFolders.name,
          displayName: '$id.png',
          capturedAt: now,
          width: 2048,
          height: 1024,
          importedAt: now,
          processingStatus: 'imported',
        ),
      );
}

ImportedPhoto _makePhotoEntity(String id, String srcId) {
  final now = DateTime.utc(2026, 12, 7);
  return ImportedPhoto(
    id: id,
    sourceAssetId: srcId,
    sourceType: PhotoImportSourceType.filesAndFolders,
    displayName: '$id.png',
    capturedAt: now,
    width: 2048,
    height: 1024,
    importedAt: now,
    processingStatus: PhotoProcessingStatus.imported,
  );
}

Future<Uint8List> _createValidPngBytes(int width, int height) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawRect(
    ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    ui.Paint()..color = const ui.Color(0xFF336699),
  );
  final pic = recorder.endRecording();
  final img = await pic.toImage(width, height);
  final bd = await img.toByteData(format: ui.ImageByteFormat.png);
  img.dispose();
  pic.dispose();
  return bd!.buffer.asUint8List();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late DriftFaceDetectionStore store;
  late Directory tempDir;
  late AiModelConfig validModelConfig;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase.forTesting(NativeDatabase.memory());
    store = DriftFaceDetectionStore(database: db);
    tempDir = await Directory.systemTemp.createTemp('pixora_face_stage_test_');

    final dummyScrfd = File('${tempDir.path}/scrfd.onnx')
      ..writeAsBytesSync([1, 2, 3]);
    final dummyArc = File('${tempDir.path}/arc.onnx')
      ..writeAsBytesSync([4, 5, 6]);
    validModelConfig = AiModelConfig(
      scrfdModelPath: dummyScrfd.path,
      arcfaceModelPath: dummyArc.path,
      maxDecodeDimension: 1024,
    );
  });

  tearDown(() async {
    await db.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('falls back to PlaceholderFaceRecognitionStage when models are absent',
      () async {
    final fakeWorker = _FakeInferenceWorker();
    final stage = OnDeviceFaceRecognitionStage(
      store: store,
      config: AiModelConfig(
        scrfdModelPath: '${tempDir.path}/missing_scrfd.onnx',
        arcfaceModelPath: '${tempDir.path}/missing_arc.onnx',
      ),
      workerFactory: () => fakeWorker,
    );

    final result = await stage.analyzeBatch(
      importedCount: 2,
      importedPhotos: [_makePhotoEntity('p1', 's1')],
    );
    expect(result.recognizedPeopleCount, isNull);
    expect(result.facesToReviewCount, isNull);
    expect(fakeWorker.initializeCalls, 0);
    expect(await db.select(db.detectedFaces).get(), isEmpty);
  });

  test(
      'initializes worker once, runs sequentially, downsamples coordinates, normalizes embeddings, and shuts down cleanly',
      () async {
    await _insertDummyPhoto(db, 'p1', 's1');
    await _insertDummyPhoto(db, 'p2', 's2');

    final createdWorkers = <_FakeInferenceWorker>[];
    final stage = OnDeviceFaceRecognitionStage(
      store: store,
      config: validModelConfig,
      workerFactory: () {
        final w = _FakeInferenceWorker(
          perPhotoDelay: const Duration(milliseconds: 10),
        );
        createdWorkers.add(w);
        return w;
      },
      loadPhotoBytes: (photo, {inlineBytes}) async =>
          Uint8List.fromList([1, 2, 3, 4]),
      prepareEncodedImage: (
        encodedBytes, {
        required maxDimension,
        knownWidth,
        knownHeight,
      }) async {
        // Simulate 2048x1024 downsampled to 1024x512 (2.0x scale factor)
        return AiPreparedImage(
          rgba: Uint8List(1024 * 512 * 4),
          width: 1024,
          height: 512,
          originalWidth: 2048,
          originalHeight: 1024,
        );
      },
    );

    final summary = await stage.analyzeExplicitBatch(
      photos: [_makePhotoEntity('p1', 's1'), _makePhotoEntity('p2', 's2')],
    );

    expect(summary.usedFallback, isFalse);
    expect(summary.processedPhotos, 2);
    expect(summary.detectedFacesCount, 2);
    expect(summary.skippedCompletedPhotos, 0);
    expect(summary.cancelled, isFalse);

    // Single worker init, strict sequential processing, clean shutdown at batch end.
    expect(createdWorkers, hasLength(1));
    final worker = createdWorkers.single;
    expect(worker.initializeCalls, 1);
    expect(worker.disposeCalls, 1);
    expect(worker.maxConcurrent, 1);
    expect(worker.processedOrder, ['p1', 'p2']);
    expect(stage.isWorkerActive, isFalse);

    // Drift persistence check: bbox scaled 2x back to 2048x1024 space
    final facesP1 = await store.readDetectedFacesForPhoto('p1');
    expect(facesP1, hasLength(1));
    expect(facesP1.single.bboxLeft, closeTo(20.0, 1e-6));
    expect(facesP1.single.bboxTop, closeTo(40.0, 1e-6));
    expect(facesP1.single.bboxRight, closeTo(220.0, 1e-6));
    expect(facesP1.single.bboxBottom, closeTo(280.0, 1e-6));
    expect(facesP1.single.detectorVersion, 'scrfd_10g');
    expect(facesP1.single.embeddingModelVersion, 'arcface_w600k_r50');

    // Embedding 512-D normalized check: [3, 4, 0...] -> [0.6, 0.8, 0...]
    final emb = DriftFaceDetectionStore.decodeEmbeddingBlob(
      facesP1.single.embeddingBlob!,
    );
    expect(emb.length, 512);
    expect(emb[0], closeTo(0.6, 1e-5));
    expect(emb[1], closeTo(0.8, 1e-5));
    final norm = math.sqrt(emb.fold<double>(0, (s, v) => s + v * v));
    expect(norm, closeTo(1.0, 1e-5));

    // Unidentified status and zero auto-created People profiles
    final resP1 = await store.readFaceResultsForPhoto('p1');
    expect(resP1.single.personId, isNull);
    expect(resP1.single.matchStatus, FaceMatchStatusValues.unidentified);
    expect(resP1.single.similarityScore, isNull);
    expect(await db.select(db.people).get(), isEmpty);

    final stateP1 = await store.readPhotoAiState('p1');
    expect(stateP1?.status, AiProcessingStatusValues.completed);
    expect(stateP1?.completedAt, isNotNull);
  });

  test('prevents duplicate worker initialization across concurrent calls',
      () async {
    await _insertDummyPhoto(db, 'p1', 's1');
    await _insertDummyPhoto(db, 'p2', 's2');

    final workers = <_FakeInferenceWorker>[];
    final stage = OnDeviceFaceRecognitionStage(
      store: store,
      config: validModelConfig,
      disposeWorkerAfterBatch: false,
      workerFactory: () {
        final w = _FakeInferenceWorker();
        workers.add(w);
        return w;
      },
      loadPhotoBytes: (photo, {inlineBytes}) async =>
          Uint8List.fromList([1, 2, 3]),
      prepareEncodedImage: (
        encodedBytes, {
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

    await Future.wait([
      stage.analyzeExplicitBatch(photos: [_makePhotoEntity('p1', 's1')]),
      stage.analyzeExplicitBatch(photos: [_makePhotoEntity('p2', 's2')]),
    ]);

    expect(workers, hasLength(1));
    expect(workers.single.initializeCalls, 1);
    expect(stage.workerInitCount, 1);

    await stage.dispose();
    expect(workers.single.disposeCalls, 1);
  });

  test(
      'recovers from single-image failure, prevents duplicates on re-run, and supports cancellation',
      () async {
    await _insertDummyPhoto(db, 'p_ok1', 's1');
    await _insertDummyPhoto(db, 'p_bad', 's2');
    await _insertDummyPhoto(db, 'p_ok2', 's3');

    final workers = <_FakeInferenceWorker>[];
    var failBad = true;
    final stage = OnDeviceFaceRecognitionStage(
      store: store,
      config: validModelConfig,
      workerFactory: () {
        final w = _FakeInferenceWorker()..failPhotoId = failBad ? 'p_bad' : null;
        workers.add(w);
        return w;
      },
      loadPhotoBytes: (photo, {inlineBytes}) async =>
          Uint8List.fromList([1, 2, 3]),
      prepareEncodedImage: (
        encodedBytes, {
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

    // Run 1: p_ok1 succeeds, p_bad fails, p_ok2 succeeds on same worker.
    final first = await stage.analyzeExplicitBatch(
      photos: [
        _makePhotoEntity('p_ok1', 's1'),
        _makePhotoEntity('p_bad', 's2'),
        _makePhotoEntity('p_ok2', 's3'),
      ],
    );
    expect(first.processedPhotos, 2);
    expect(first.failedPhotos, 1);
    expect(workers.single.initializeCalls, 1);
    expect((await store.readPhotoAiState('p_bad'))?.status,
        AiProcessingStatusValues.failed);

    // Run 2 (recovery + duplicate prevention): p_ok1 and p_ok2 are skipped, only p_bad retried!
    failBad = false;
    final retry = await stage.analyzeExplicitBatch(
      photos: [
        _makePhotoEntity('p_ok1', 's1'),
        _makePhotoEntity('p_bad', 's2'),
        _makePhotoEntity('p_ok2', 's3'),
      ],
    );
    expect(retry.skippedCompletedPhotos, 2);
    expect(retry.processedPhotos, 1);
    expect(retry.failedPhotos, 0);
    expect((await store.readDetectedFacesForPhoto('p_ok1')), hasLength(1));
    expect((await store.readDetectedFacesForPhoto('p_ok2')), hasLength(1));
    expect((await store.readDetectedFacesForPhoto('p_bad')), hasLength(1));

    // Run 3: cancellation mid-batch skips completed p_ok1 and stops before p_cancel2
    await _insertDummyPhoto(db, 'p_c1', 'sc1');
    await _insertDummyPhoto(db, 'p_c2', 'sc2');
    final cancelSummary = await stage.analyzeExplicitBatch(
      photos: [_makePhotoEntity('p_c1', 'sc1'), _makePhotoEntity('p_c2', 'sc2')],
      onProgress: (completed, total, photo) {
        if (photo.id == 'p_c1') {
          stage.requestCancel();
        }
      },
    );
    expect(cancelSummary.cancelled, isTrue);
    expect(cancelSummary.processedPhotos, 1);
    expect((await store.readPhotoAiState('p_c1'))?.status,
        AiProcessingStatusValues.completed);
    expect((await store.readPhotoAiState('p_c2'))?.status,
        AiProcessingStatusValues.cancelled);
  });

  test('image decoder probes headers and downsamples oversized images safely',
      () async {
    final largePng = await _createValidPngBytes(1600, 800);
    final probed = probeImageDimensions(largePng);
    expect(probed, isNotNull);
    expect(probed!.width, 1600);
    expect(probed.height, 800);

    final prepared = await defaultPrepareEncodedImage(
      largePng,
      maxDimension: 1024,
    );
    expect(prepared.originalWidth, 1600);
    expect(prepared.originalHeight, 800);
    expect(prepared.width, 1024);
    expect(prepared.height, 512);
    expect(prepared.wasDownsampled, isTrue);
    expect(prepared.rgba.lengthInBytes, 1024 * 512 * 4);
  });

  test('PhotoProcessingService integrates OnDeviceFaceRecognitionStage without auto People creation',
      () async {
    final storage = _TestDriftStorage(database: db, tempRoot: tempDir);
    final repo = PhotoImportRepositoryImpl(
      libraryDataSource: _StubLibrary(),
      fileDataSource: _StubFiles(),
      localStorage: storage,
    );
    final pngBytes = await _createValidPngBytes(360, 360);
    final stage = OnDeviceFaceRecognitionStage(
      store: store,
      config: validModelConfig,
      workerFactory: () => _FakeInferenceWorker(),
    );
    final service = PhotoProcessingService(repository: repo, faceStage: stage);

    final events = await service.processAssets(
      assets: [
        PhotoAsset(
          id: 'explicit_1',
          title: 'maya.png',
          capturedAt: DateTime.utc(2026, 12, 7),
          width: 360,
          height: 360,
          sourceType: PhotoImportSourceType.filesAndFolders,
          inlinePreviewBytes: pngBytes,
        ),
      ],
    ).toList();

    expect(events.last.stage, PhotoProcessingStage.completed);
    expect(events.last.importedCount, 1);
    expect(events.last.recognizedPeopleCount, 0);
    expect(events.last.facesToReviewCount, 1);
    expect(await db.select(db.people).get(), isEmpty);
    expect(await db.select(db.detectedFaces).get(), hasLength(1));
  });

  test('AppDatabase migrates schema v1 cleanly to v2 with photo_ai_states',
      () async {
    final dbFile = File('${tempDir.path}/legacy_v1.sqlite');
    final raw = NativeDatabase(dbFile, setup: (database) {
      database.execute('PRAGMA user_version = 1;');
      database.execute('''
        CREATE TABLE imported_photos (
          id TEXT PRIMARY KEY NOT NULL,
          source_asset_id TEXT NOT NULL UNIQUE,
          source_type TEXT NOT NULL,
          display_name TEXT NOT NULL,
          captured_at INTEGER NOT NULL,
          width INTEGER NOT NULL,
          height INTEGER NOT NULL,
          thumbnail_path TEXT,
          source_reference TEXT,
          is_limited_access INTEGER NOT NULL DEFAULT 0,
          imported_at INTEGER NOT NULL,
          processing_status TEXT NOT NULL,
          last_error TEXT
        );
        CREATE TABLE import_batches (
          id TEXT PRIMARY KEY NOT NULL,
          source_type TEXT NOT NULL,
          total_count INTEGER NOT NULL,
          processed_count INTEGER NOT NULL,
          imported_count INTEGER NOT NULL,
          skipped_duplicate_count INTEGER NOT NULL,
          failed_count INTEGER NOT NULL,
          stage TEXT NOT NULL,
          status_message TEXT NOT NULL,
          preview_asset_ids_json TEXT NOT NULL,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL
        );
        CREATE TABLE processing_jobs (
          id TEXT PRIMARY KEY NOT NULL,
          batch_id TEXT NOT NULL,
          source_asset_id TEXT NOT NULL,
          asset_payload_json TEXT NOT NULL,
          job_type TEXT NOT NULL,
          status TEXT NOT NULL,
          attempt_count INTEGER NOT NULL DEFAULT 0,
          error_message TEXT,
          sort_order INTEGER NOT NULL,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL
        );
        CREATE TABLE people (
          id TEXT PRIMARY KEY NOT NULL,
          display_name TEXT,
          is_hidden INTEGER NOT NULL DEFAULT 0,
          representative_face_id TEXT,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL
        );
        CREATE TABLE detected_faces (
          id TEXT PRIMARY KEY NOT NULL,
          photo_id TEXT NOT NULL,
          bbox_left REAL NOT NULL,
          bbox_top REAL NOT NULL,
          bbox_right REAL NOT NULL,
          bbox_bottom REAL NOT NULL,
          confidence REAL NOT NULL,
          landmarks_json TEXT,
          embedding_blob BLOB,
          detector_version TEXT NOT NULL,
          created_at INTEGER NOT NULL
        );
        CREATE TABLE face_recognition_results (
          id TEXT PRIMARY KEY NOT NULL,
          face_id TEXT NOT NULL UNIQUE,
          person_id TEXT,
          match_status TEXT NOT NULL,
          similarity_score REAL,
          model_version TEXT NOT NULL,
          reviewed_at INTEGER,
          created_at INTEGER NOT NULL
        );
      ''');
    });

    final migratedDb = AppDatabase.forTesting(raw);
    addTearDown(migratedDb.close);

    final imported = await migratedDb.select(migratedDb.importedPhotos).get();
    expect(imported, isEmpty);
    final aiStates = await migratedDb.select(migratedDb.photoAiStates).get();
    expect(aiStates, isEmpty);
    final faces = await migratedDb.select(migratedDb.detectedFaces).get();
    expect(faces, isEmpty);

    final cols = await migratedDb
        .customSelect('PRAGMA table_info(detected_faces)')
        .get();
    final colNames = cols.map((r) => r.read<String>('name')).toSet();
    expect(colNames, containsAll(['face_index', 'embedding_model_version']));
  });

  group('Phase 1.5 Reliability & Crash Recovery', () {
    test('recovers stale processing records without touching completed or unselected photos',
        () async {
      await _insertDummyPhoto(db, 'p_done', 's_done');
      await _insertDummyPhoto(db, 'p_stale', 's_stale');
      await _insertDummyPhoto(db, 'p_queued', 's_queued');
      await _insertDummyPhoto(db, 'p_unselected', 's_unselected');

      // Seed p_done as completed
      final completedEmb = Float32List(512)..[0] = 1.0;
      await store.saveCompletedPhotoDetections(
        photoId: 'p_done',
        faces: [
          DetectedFaceRecord(
            faceIndex: 0,
            bboxLeft: 10,
            bboxTop: 10,
            bboxRight: 100,
            bboxBottom: 100,
            confidence: 0.95,
            landmarks: const [
              [30, 40],
              [70, 40],
              [50, 60],
              [35, 80],
              [65, 80],
            ],
            embedding: completedEmb,
            detectorVersion: 'scrfd_10g',
            embeddingModelVersion: 'arcface_w600k_r50',
          ),
        ],
        detectorVersion: 'scrfd_10g',
        embeddingModelVersion: 'arcface_w600k_r50',
      );

      // Simulate mid-crash state: p_stale left in `processing` with an
      // uncommitted unconfirmed face, and p_queued left in `pending`.
      await store.markPhotoProcessing(
        photoId: 'p_stale',
        detectorVersion: 'scrfd_10g',
        embeddingModelVersion: 'arcface_w600k_r50',
      );
      await db.into(db.detectedFaces).insert(
            DetectedFacesCompanion.insert(
              id: 'stale_partial_face',
              photoId: 'p_stale',
              bboxLeft: 0,
              bboxTop: 0,
              bboxRight: 50,
              bboxBottom: 50,
              confidence: 0.8,
              detectorVersion: 'scrfd_10g',
              createdAt: DateTime.utc(2026, 12, 7),
            ),
          );
      await store.ensureBatchPhotosQueued(
        photos: [_makePhotoEntity('p_queued', 's_queued')],
        detectorVersion: 'scrfd_10g',
        embeddingModelVersion: 'arcface_w600k_r50',
      );

      final fakeWorker = _FakeInferenceWorker();
      final stage = OnDeviceFaceRecognitionStage(
        store: store,
        config: validModelConfig,
        workerFactory: () => fakeWorker,
        loadPhotoBytes: (photo, {inlineBytes}) async =>
            Uint8List.fromList([1, 2, 3]),
        prepareEncodedImage: (
          encodedBytes, {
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

      final recovered = await stage.recoverInterruptedBatch();
      expect(recovered.processedPhotos, 2);
      expect(recovered.skippedCompletedPhotos, 0);
      expect(fakeWorker.processedOrder, unorderedEquals(['p_stale', 'p_queued']));

      // Unselected photo never touched; p_done preserved cleanly without duplicate faces.
      expect(await store.readPhotoAiState('p_unselected'), isNull);
      expect(await store.readDetectedFacesForPhoto('p_done'), hasLength(1));
      expect(await store.readDetectedFacesForPhoto('p_stale'), hasLength(1));
      expect(
        (await store.readDetectedFacesForPhoto('p_stale')).single.id,
        'p_stale_face_0',
      );
      expect((await store.readPhotoAiState('p_stale'))?.status,
          AiProcessingStatusValues.completed);
    });

    test('supports granular cooperative cancellation before read, after decode, during infer, and before DB write',
        () async {
      await _insertDummyPhoto(db, 'p_read_cancel', 's1');
      await _insertDummyPhoto(db, 'p_dec_cancel', 's2');
      await _insertDummyPhoto(db, 'p_inf_cancel', 's3');
      await _insertDummyPhoto(db, 'p_db_cancel', 's4');
      await _insertDummyPhoto(db, 'p_never_started', 's5');

      // 1. Cancel before reading photo
      var workerCalls = 0;
      late OnDeviceFaceRecognitionStage stage1;
      stage1 = OnDeviceFaceRecognitionStage(
        store: store,
        config: validModelConfig,
        workerFactory: () => _FakeInferenceWorker(),
        loadPhotoBytes: (photo, {inlineBytes}) async {
          workerCalls++;
          return Uint8List.fromList([1]);
        },
      );
      final s1 = await stage1.analyzeExplicitBatch(
        photos: [_makePhotoEntity('p_read_cancel', 's1'), _makePhotoEntity('p_never_started', 's5')],
        isCancelled: () => true,
      );
      expect(s1.cancelled, isTrue);
      expect(s1.processedPhotos, 0);
      expect(workerCalls, 0);
      expect((await store.readPhotoAiState('p_read_cancel'))?.status,
          AiProcessingStatusValues.cancelled);
      expect((await store.readPhotoAiState('p_never_started'))?.status,
          AiProcessingStatusValues.pending);

      // 2. Cancel right after image decoding (before SCRFD inference)
      final inferWorker2 = _FakeInferenceWorker();
      late OnDeviceFaceRecognitionStage stage2;
      stage2 = OnDeviceFaceRecognitionStage(
        store: store,
        config: validModelConfig,
        workerFactory: () => inferWorker2,
        loadPhotoBytes: (photo, {inlineBytes}) async => Uint8List.fromList([1]),
        prepareEncodedImage: (b, {required maxDimension, knownWidth, knownHeight}) async {
          stage2.requestCancel();
          return AiPreparedImage(
            rgba: Uint8List(4),
            width: 1,
            height: 1,
            originalWidth: 1,
            originalHeight: 1,
          );
        },
      );
      final s2 = await stage2.analyzeExplicitBatch(
        photos: [_makePhotoEntity('p_dec_cancel', 's2')],
      );
      expect(s2.cancelled, isTrue);
      expect(s2.failedPhotos, 0);
      expect(inferWorker2.processedOrder, isEmpty);
      expect((await store.readPhotoAiState('p_dec_cancel'))?.status,
          AiProcessingStatusValues.cancelled);

      // 3. Cancel during worker inference (`AiProcessingCancelledException` -> cancelled, not failed)
      final inferWorker3 = _FakeInferenceWorker(
        perPhotoDelay: const Duration(milliseconds: 30),
      );
      final stage3 = OnDeviceFaceRecognitionStage(
        store: store,
        config: validModelConfig,
        workerFactory: () => inferWorker3,
        loadPhotoBytes: (photo, {inlineBytes}) async => Uint8List.fromList([1]),
        prepareEncodedImage: (b, {required maxDimension, knownWidth, knownHeight}) async =>
            AiPreparedImage(
          rgba: Uint8List(4),
          width: 1,
          height: 1,
          originalWidth: 1,
          originalHeight: 1,
        ),
      );
      Future<void>.delayed(
        const Duration(milliseconds: 15),
        stage3.requestCancel,
      );
      final s3 = await stage3.analyzeExplicitBatch(
        photos: [_makePhotoEntity('p_inf_cancel', 's3')],
      );
      expect(s3.cancelled, isTrue);
      expect(s3.failedPhotos, 0);
      expect(s3.processedPhotos, 0);
      expect((await store.readPhotoAiState('p_inf_cancel'))?.status,
          AiProcessingStatusValues.cancelled);
      expect(await store.readDetectedFacesForPhoto('p_inf_cancel'), isEmpty);

      // 4. Cancel before DB persistence (after worker inference returns)
      final inferWorker4 = _FakeInferenceWorker();
      late OnDeviceFaceRecognitionStage spyCancelled;
      spyCancelled = OnDeviceFaceRecognitionStage(
        store: store,
        config: validModelConfig,
        workerFactory: () => _CancelAfterInferWorker(
          delegate: inferWorker4,
          onAfterInfer: () => spyCancelled.requestCancel(),
        ),
        loadPhotoBytes: (photo, {inlineBytes}) async => Uint8List.fromList([1]),
        prepareEncodedImage: (b, {required maxDimension, knownWidth, knownHeight}) async =>
            AiPreparedImage(
          rgba: Uint8List(4),
          width: 1,
          height: 1,
          originalWidth: 1,
          originalHeight: 1,
        ),
      );
      final s4 = await spyCancelled.analyzeExplicitBatch(
        photos: [_makePhotoEntity('p_db_cancel', 's4')],
      );
      expect(s4.cancelled, isTrue);
      expect(s4.processedPhotos, 0);
      expect(s4.failedPhotos, 0);
      expect(await store.readDetectedFacesForPhoto('p_db_cancel'), isEmpty);
      expect((await store.readPhotoAiState('p_db_cancel'))?.status,
          AiProcessingStatusValues.cancelled);
    });

    test('rolls back Drift transaction cleanly on database error without partial state',
        () async {
      await _insertDummyPhoto(db, 'p_tx_fail', 's_tx');

      var shouldThrowInCommit = true;
      final failingStore = DriftFaceDetectionStore(
        database: db,
        beforeTransactionCommitHook: () {
          if (shouldThrowInCommit) {
            throw StateError('Simulated SQLite disk full before commit');
          }
        },
      );

      final stage = OnDeviceFaceRecognitionStage(
        store: failingStore,
        config: validModelConfig,
        workerFactory: () => _FakeInferenceWorker(),
        loadPhotoBytes: (photo, {inlineBytes}) async => Uint8List.fromList([1]),
        prepareEncodedImage: (b, {required maxDimension, knownWidth, knownHeight}) async =>
            AiPreparedImage(
          rgba: Uint8List(4),
          width: 1,
          height: 1,
          originalWidth: 1,
          originalHeight: 1,
        ),
      );

      final failRun = await stage.analyzeExplicitBatch(
        photos: [_makePhotoEntity('p_tx_fail', 's_tx')],
      );
      expect(failRun.failedPhotos, 1);
      expect(failRun.processedPhotos, 0);
      expect(await failingStore.readDetectedFacesForPhoto('p_tx_fail'), isEmpty);
      expect(await failingStore.readFaceResultsForPhoto('p_tx_fail'), isEmpty);
      expect((await failingStore.readPhotoAiState('p_tx_fail'))?.status,
          AiProcessingStatusValues.failed);

      // Recovery succeeds without duplicates once DB error resolves.
      shouldThrowInCommit = false;
      final okRun = await stage.analyzeExplicitBatch(
        photos: [_makePhotoEntity('p_tx_fail', 's_tx')],
      );
      expect(okRun.processedPhotos, 1);
      expect(await failingStore.readDetectedFacesForPhoto('p_tx_fail'), hasLength(1));
      expect((await failingStore.readPhotoAiState('p_tx_fail'))?.status,
          AiProcessingStatusValues.completed);
    });

    test('handles model-version changes while preserving user-confirmed identity assignments',
        () async {
      await _insertDummyPhoto(db, 'p_ver', 's_ver');
      await db.into(db.people).insert(
            PeopleCompanion.insert(
              id: 'person_maya',
              displayName: const Value('Maya'),
              createdAt: DateTime.utc(2026, 12, 7),
              updatedAt: DateTime.utc(2026, 12, 7),
            ),
          );

      // Initial v1 run (`scrfd_10g` + `arcface_w600k_r50`)
      final stageV1 = OnDeviceFaceRecognitionStage(
        store: store,
        config: validModelConfig,
        workerFactory: () => _FakeInferenceWorker(),
        loadPhotoBytes: (photo, {inlineBytes}) async => Uint8List.fromList([1]),
        prepareEncodedImage: (b, {required maxDimension, knownWidth, knownHeight}) async =>
            AiPreparedImage(
          rgba: Uint8List(4),
          width: 1,
          height: 1,
          originalWidth: 1,
          originalHeight: 1,
        ),
      );
      await stageV1.analyzeExplicitBatch(
        photos: [_makePhotoEntity('p_ver', 's_ver')],
      );

      // Simulate user confirming identity for that detected face.
      final v1Face = (await store.readDetectedFacesForPhoto('p_ver')).single;
      final confirmedAt = DateTime.utc(2026, 12, 7, 15, 30);
      await (db.update(db.faceRecognitionResults)
            ..where((t) => t.faceId.equals(v1Face.id)))
          .write(
        FaceRecognitionResultsCompanion(
          personId: const Value('person_maya'),
          matchStatus: const Value(FaceMatchStatusValues.confirmed),
          reviewedAt: Value(confirmedAt),
        ),
      );

      // 1) Same detector + different embedding model -> regenerate embeddings, preserve confirmed person!
      final stageEmbedV2 = OnDeviceFaceRecognitionStage(
        store: store,
        config: AiModelConfig(
          scrfdModelPath: validModelConfig.scrfdModelPath,
          arcfaceModelPath: validModelConfig.arcfaceModelPath,
          detectorVersion: 'scrfd_10g',
          embeddingModelVersion: 'arcface_v2',
          maxDecodeDimension: 1024,
        ),
        workerFactory: () => _FakeInferenceWorker(),
        loadPhotoBytes: (photo, {inlineBytes}) async => Uint8List.fromList([1]),
        prepareEncodedImage: (b, {required maxDimension, knownWidth, knownHeight}) async =>
            AiPreparedImage(
          rgba: Uint8List(4),
          width: 1,
          height: 1,
          originalWidth: 1,
          originalHeight: 1,
        ),
      );
      final rEmbed = await stageEmbedV2.analyzeExplicitBatch(
        photos: [_makePhotoEntity('p_ver', 's_ver')],
      );
      expect(rEmbed.regeneratedEmbeddingPhotos, 1);
      final faceAfterEmbed =
          (await store.readDetectedFacesForPhoto('p_ver')).single;
      expect(faceAfterEmbed.embeddingModelVersion, 'arcface_v2');
      final resAfterEmbed =
          (await store.readFaceResultsForPhoto('p_ver')).single;
      expect(resAfterEmbed.personId, 'person_maya');
      expect(resAfterEmbed.matchStatus, FaceMatchStatusValues.confirmed);
      expect(resAfterEmbed.modelVersion, 'arcface_v2');

      // 2) Changed detector version -> redo detection & preserve overlapping confirmed identity!
      final stageDetV2 = OnDeviceFaceRecognitionStage(
        store: store,
        config: AiModelConfig(
          scrfdModelPath: validModelConfig.scrfdModelPath,
          arcfaceModelPath: validModelConfig.arcfaceModelPath,
          detectorVersion: 'scrfd_20g',
          embeddingModelVersion: 'arcface_v2',
          maxDecodeDimension: 1024,
        ),
        workerFactory: () => _FakeInferenceWorker(),
        loadPhotoBytes: (photo, {inlineBytes}) async => Uint8List.fromList([1]),
        prepareEncodedImage: (b, {required maxDimension, knownWidth, knownHeight}) async =>
            AiPreparedImage(
          rgba: Uint8List(4),
          width: 1,
          height: 1,
          originalWidth: 1,
          originalHeight: 1,
        ),
      );
      final rDet = await stageDetV2.analyzeExplicitBatch(
        photos: [_makePhotoEntity('p_ver', 's_ver')],
      );
      expect(rDet.redetectedPhotos, 1);
      final faceAfterDet =
          (await store.readDetectedFacesForPhoto('p_ver')).single;
      expect(faceAfterDet.detectorVersion, 'scrfd_20g');
      final resAfterDet =
          (await store.readFaceResultsForPhoto('p_ver')).single;
      expect(resAfterDet.personId, 'person_maya');
      expect(resAfterDet.matchStatus, FaceMatchStatusValues.confirmed);
    });

    test('serializes concurrent batches, safely reinitializes after dispose, and handles duplicate dispose',
        () async {
      await _insertDummyPhoto(db, 'p_a', 'sa');
      await _insertDummyPhoto(db, 'p_b', 'sb');

      final workers = <_FakeInferenceWorker>[];
      final stage = OnDeviceFaceRecognitionStage(
        store: store,
        config: validModelConfig,
        workerFactory: () {
          final w = _FakeInferenceWorker(
            perPhotoDelay: const Duration(milliseconds: 10),
          );
          workers.add(w);
          return w;
        },
        loadPhotoBytes: (photo, {inlineBytes}) async => Uint8List.fromList([1]),
        prepareEncodedImage: (b, {required maxDimension, knownWidth, knownHeight}) async =>
            AiPreparedImage(
          rgba: Uint8List(4),
          width: 1,
          height: 1,
          originalWidth: 1,
          originalHeight: 1,
        ),
      );

      // Launch two overlapping batches concurrently: must serialize cleanly!
      final results = await Future.wait([
        stage.analyzeExplicitBatch(photos: [_makePhotoEntity('p_a', 'sa')]),
        stage.analyzeExplicitBatch(photos: [_makePhotoEntity('p_b', 'sb')]),
      ]);
      expect(results[0].processedPhotos, 1);
      expect(results[1].processedPhotos, 1);
      expect(workers, hasLength(2));
      expect(workers[0].maxConcurrent, 1);
      expect(workers[1].maxConcurrent, 1);

      // Reinitialize after explicit duplicate dispose is safe & works.
      await Future.wait([stage.dispose(), stage.dispose()]);
      expect(stage.isWorkerActive, isFalse);

      await _insertDummyPhoto(db, 'p_c', 'sc');
      final r3 = await stage.analyzeExplicitBatch(
        photos: [_makePhotoEntity('p_c', 'sc')],
      );
      expect(r3.processedPhotos, 1);
      expect(workers, hasLength(3));

      // Guard direct PersistentAiWorker API against commands on terminated worker.
      final pw = PersistentAiWorker();
      expect(() => pw.processBatch(const []), throwsStateError);
      await Future.wait([pw.dispose(), pw.dispose()]);
      expect(pw.isDisposed, isTrue);
    });
  });
}

class _CancelAfterInferWorker implements FaceInferenceWorker {
  _CancelAfterInferWorker({
    required this.delegate,
    required this.onAfterInfer,
  });

  final FaceInferenceWorker delegate;
  final void Function() onAfterInfer;

  @override
  Future<void> initialize(AiModelConfig config) => delegate.initialize(config);

  @override
  Future<List<PrototypeFaceResult>> processPreparedImage({
    required String photoId,
    required AiPreparedImage image,
    required AiModelConfig config,
    bool Function()? isCancelled,
  }) async {
    final res = await delegate.processPreparedImage(
      photoId: photoId,
      image: image,
      config: config,
      isCancelled: isCancelled,
    );
    onAfterInfer();
    return res;
  }

  @override
  void requestCancel() => delegate.requestCancel();

  @override
  Future<void> dispose() => delegate.dispose();
}
