import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pixora/app.dart';
import 'package:pixora/core/database/app_database.dart';
import 'package:pixora/features/ai_spike/scrfd_arcface_prototype.dart';
import 'package:pixora/features/face_recognition/data/datasources/face_detection_store.dart';
import 'package:pixora/features/face_recognition/data/services/ai_model_provisioning_service.dart';
import 'package:pixora/features/face_recognition/data/services/ai_model_readiness_service.dart';
import 'package:pixora/features/face_recognition/data/services/on_device_face_recognition_stage.dart';
import 'package:pixora/features/face_recognition/domain/entities/ai_model_manifest.dart';
import 'package:pixora/features/face_recognition/domain/entities/face_recognition_models.dart';
import 'package:pixora/features/face_recognition/presentation/providers/ai_processing_providers.dart';
import 'package:pixora/features/face_recognition/presentation/screens/explicit_ai_processing_screen.dart';
import 'package:pixora/features/people/presentation/providers/people_providers.dart';
import 'package:pixora/features/photo_import/presentation/providers/photo_import_providers.dart';
import 'package:pixora/routing/app_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeModelClient implements ModelDownloadClient {
  _FakeModelClient({
    required this.payloadsByUrl,
    this.pauseAfterChunks,
  });

  final Map<String, Uint8List> payloadsByUrl;
  final int? pauseAfterChunks;

  final List<int> requestedRangeStarts = [];
  bool closed = false;

  @override
  Future<ModelHttpStreamResponse> openStream({
    required Uri url,
    int rangeStart = 0,
  }) async {
    if (url.scheme.toLowerCase() != 'https') {
      throw const ModelProvisioningException(
        'Only HTTPS allowed',
        code: ModelProvisioningErrorCode.insecureUrl,
      );
    }
    requestedRangeStarts.add(rangeStart);
    final bytes = payloadsByUrl[url.toString()] ?? Uint8List(0);
    final slice = rangeStart > 0 && rangeStart <= bytes.length
        ? bytes.sublist(rangeStart)
        : bytes;

    final chunks = <List<int>>[];
    const chunkSize = 512;
    for (var i = 0; i < slice.length; i += chunkSize) {
      final end = (i + chunkSize < slice.length) ? i + chunkSize : slice.length;
      chunks.add(slice.sublist(i, end));
    }

    final controller = StreamController<List<int>>();
    () async {
      var sent = 0;
      for (final c in chunks) {
        if (closed) break;
        controller.add(c);
        sent++;
        await Future<void>.delayed(Duration.zero);
        if (pauseAfterChunks != null && sent >= pauseAfterChunks!) {
          controller.addError(const SocketException('Connection interrupted'));
          await controller.close();
          return;
        }
      }
      await controller.close();
    }();

    final isPartial = rangeStart > 0;
    return ModelHttpStreamResponse(
      statusCode: isPartial ? HttpStatus.partialContent : HttpStatus.ok,
      contentLength: slice.length,
      acceptsByteRange: true,
      stream: controller.stream,
    );
  }

  @override
  void close() {
    closed = true;
  }
}

class _E2ETestWorker implements FaceInferenceWorker {
  _E2ETestWorker({this.embeddingSeed = 1.0});

  double embeddingSeed;
  final List<String> processedIds = [];
  bool cancelTriggered = false;

  @override
  Future<void> initialize(AiModelConfig config) async {}

  @override
  Future<List<PrototypeFaceResult>> processPreparedImage({
    required String photoId,
    required AiPreparedImage image,
    required AiModelConfig config,
    bool Function()? isCancelled,
  }) async {
    if (cancelTriggered || (isCancelled?.call() ?? false)) {
      throw const AiProcessingCancelledException();
    }
    processedIds.add(photoId);
    final emb = Float32List(512)..[0] = embeddingSeed;
    return [
      PrototypeFaceResult(
        bbox: const [20, 20, 120, 140],
        score: 0.93,
        landmarks: const [
          [40, 55],
          [90, 55],
          [65, 85],
          [45, 110],
          [85, 110],
        ],
        embedding: emb,
        detectMs: 7,
        alignMs: 2,
        embedMs: 11,
      ),
    ];
  }

  @override
  void requestCancel() {
    cancelTriggered = true;
  }

  @override
  Future<void> dispose() async {}
}

Uint8List _makeOnnxPayload(int length, int markerByte) {
  final bytes = Uint8List(length);
  bytes[0] = 0x08;
  bytes[1] = 0x06;
  bytes[2] = 0x12;
  for (var i = 3; i < length; i++) {
    bytes[i] = (i + markerByte) & 0xFF;
  }
  return bytes;
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  late Directory tempDir;
  late Directory modelDir;
  late AppDatabase db;

  final scrfdBytesV1 = _makeOnnxPayload(2048, 1);
  final arcBytesV1 = _makeOnnxPayload(3072, 2);
  final scrfdShaV1 = sha256.convert(scrfdBytesV1).toString();
  final arcShaV1 = sha256.convert(arcBytesV1).toString();

  final scrfdUrlV1 = Uri.parse('https://models.pixora.local/v1/scrfd_10g.onnx');
  final arcUrlV1 =
      Uri.parse('https://models.pixora.local/v1/arcface_w600k_r50.onnx');

  AiModelManifest makeManifest({
    String version = 'buffalo_l_v1',
    String detectorVersion = 'scrfd_10g_v1',
    String embedderVersion = 'arcface_v1',
    bool commercialApproved = true,
    Uri? scrfdUri,
    Uri? arcUri,
    String? expectedScrfdSha,
    String? expectedArcSha,
    int? expectedArcBytes,
  }) {
    return AiModelManifest(
      manifestVersion: version,
      commercialLicenseVerified: commercialApproved,
      detector: AiModelArtifactSpec(
        id: 'scrfd',
        fileName: 'scrfd_10g.onnx',
        modelVersion: detectorVersion,
        downloadUrl: scrfdUri ?? scrfdUrlV1,
        expectedSha256: expectedScrfdSha ?? scrfdShaV1,
        expectedBytes: scrfdBytesV1.length,
      ),
      embedder: AiModelArtifactSpec(
        id: 'arcface',
        fileName: 'arcface_w600k_r50.onnx',
        modelVersion: embedderVersion,
        downloadUrl: arcUri ?? arcUrlV1,
        expectedSha256: expectedArcSha ?? arcShaV1,
        expectedBytes: expectedArcBytes ?? arcBytesV1.length,
      ),
    );
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'pixora_local_user_profile_v1': jsonEncode({
        'id': 'profile_1',
        'displayName': 'Maya Patel',
        'dateOfBirth': '1994-05-12',
        'createdAt': '2026-12-06T10:00:00.000Z',
        'updatedAt': '2026-12-06T10:00:00.000Z',
      }),
    });
    tempDir = await Directory.systemTemp.createTemp('pixora_release_e2e_');
    modelDir = Directory('${tempDir.path}/models')..createSync(recursive: true);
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
      tempDir.deleteSync(recursive: true);
    }
  });

  group('Phase D: Production Model Provisioning', () {
    test('blocks commercial distribution until commercialLicenseVerified is true',
        () async {
      final readiness = AiModelReadinessService(
        modelDirectoryProvider: () async => modelDir.path,
        minValidModelBytes: 1024,
      );
      final svc = AiModelProvisioningService(readinessService: readiness);
      final unapproved = makeManifest(commercialApproved: false);

      final result = await svc.downloadAndInstall(unapproved);
      expect(result.phase, ModelProvisioningPhase.licenseBlocked);
      expect(result.errorCode, ModelProvisioningErrorCode.licenseUnverified);
      expect(File('${modelDir.path}/scrfd_10g.onnx').existsSync(), isFalse);
    });

    test('rejects cleartext HTTP download URLs', () async {
      final readiness = AiModelReadinessService(
        modelDirectoryProvider: () async => modelDir.path,
        minValidModelBytes: 1024,
      );
      final svc = AiModelProvisioningService(readinessService: readiness);
      final insecure = makeManifest(
        scrfdUri: Uri.parse('http://insecure.example.com/scrfd.onnx'),
      );

      final result = await svc.downloadAndInstall(insecure);
      expect(result.phase, ModelProvisioningPhase.error);
      expect(result.errorCode, ModelProvisioningErrorCode.insecureUrl);
    });

    test('detects insufficient device storage before downloading', () async {
      final readiness = AiModelReadinessService(
        modelDirectoryProvider: () async => modelDir.path,
        minValidModelBytes: 1024,
      );
      final svc = AiModelProvisioningService(
        readinessService: readiness,
        availableBytesProvider: (_) async => 1024, // smaller than 5KB * 1.1
      );

      final result = await svc.downloadAndInstall(makeManifest());
      expect(result.phase, ModelProvisioningPhase.error);
      expect(result.errorCode, ModelProvisioningErrorCode.insufficientStorage);
    });

    test('rejects SHA-256 mismatch and leaves target directory clean', () async {
      final readiness = AiModelReadinessService(
        modelDirectoryProvider: () async => modelDir.path,
        minValidModelBytes: 1024,
      );
      final client = _FakeModelClient(
        payloadsByUrl: {
          scrfdUrlV1.toString(): scrfdBytesV1,
          arcUrlV1.toString(): arcBytesV1,
        },
      );
      final svc = AiModelProvisioningService(
        readinessService: readiness,
        clientFactory: () => client,
        availableBytesProvider: (_) async => 100 * 1024 * 1024,
      );

      final badManifest = makeManifest(
        expectedScrfdSha: '0'.padLeft(64, '0'),
      );
      final result = await svc.downloadAndInstall(badManifest);
      expect(result.phase, ModelProvisioningPhase.error);
      expect(result.errorCode, ModelProvisioningErrorCode.checksumMismatch);
      expect(File('${modelDir.path}/scrfd_10g.onnx').existsSync(), isFalse);
      expect(File('${modelDir.path}/installed_manifest.json').existsSync(), isFalse);
    });

    test(
        'recovers interrupted downloads via HTTP Range 206, installs atomically, supports updates and deletion',
        () async {
      final readiness = AiModelReadinessService(
        modelDirectoryProvider: () async => modelDir.path,
        minValidModelBytes: 1024,
      );
      final payloads = {
        scrfdUrlV1.toString(): scrfdBytesV1,
        arcUrlV1.toString(): arcBytesV1,
      };
      final interruptClient = _FakeModelClient(
        payloadsByUrl: payloads,
        pauseAfterChunks: 1,
      );
      final svcInterrupted = AiModelProvisioningService(
        readinessService: readiness,
        clientFactory: () => interruptClient,
        availableBytesProvider: (_) async => 100 * 1024 * 1024,
      );

      final manifest = makeManifest();
      final interrupted = await svcInterrupted.downloadAndInstall(manifest);
      expect(interrupted.phase, ModelProvisioningPhase.error);
      expect(interrupted.partialBytesOnDisk, greaterThan(0));
      expect(File('${modelDir.path}/scrfd_10g.onnx').existsSync(), isFalse);

      // Resume from partial .part file cleanly using HTTP 206 Range header
      final resumeClient = _FakeModelClient(payloadsByUrl: payloads);
      final svcResume = AiModelProvisioningService(
        readinessService: readiness,
        clientFactory: () => resumeClient,
        availableBytesProvider: (_) async => 100 * 1024 * 1024,
      );

      final progressUpdates = <ModelProvisioningPhase>[];
      final installed = await svcResume.downloadAndInstall(
        manifest,
        onProgress: (s) => progressUpdates.add(s.phase),
      );
      expect(installed.phase, ModelProvisioningPhase.installed);
      expect(resumeClient.requestedRangeStarts.first, greaterThan(0));
      expect(progressUpdates, contains(ModelProvisioningPhase.verifying));

      // Offline readiness reads installed manifest versions without network
      final offlineReady = await readiness.checkReadiness();
      expect(offlineReady.isReady, isTrue);
      expect(offlineReady.config!.detectorVersion, 'scrfd_10g_v1');
      expect(offlineReady.config!.embeddingModelVersion, 'arcface_v1');

      // New manifest triggers updateAvailable
      final manifestV2 = makeManifest(
        version: 'buffalo_l_v2',
        embedderVersion: 'arcface_v2',
      );
      final updateCheck = await svcResume.inspectProvisioningState(manifestV2);
      expect(updateCheck.updateAvailable, isTrue);

      // Model deletion clears weight binaries cleanly for re-download
      await svcResume.deleteInstalledModels(manifest: manifest);
      final afterDelete = await readiness.checkReadiness();
      expect(afterDelete.status, AiModelReadinessStatus.missing);
    });
  });

  group('Phase E & F: End-to-End Workflow, Upgrades & Biometric Reset', () {
    testWidgets(
        'Full provisioning -> explicit AI -> confirm identity -> upgrade preserves confirmed People -> reset clears PhotoAiStates',
        (tester) async {
      final readiness = AiModelReadinessService(
        modelDirectoryProvider: () async => modelDir.path,
        minValidModelBytes: 1024,
      );
      final manifestV1 = makeManifest();
      final client = _FakeModelClient(
        payloadsByUrl: {
          scrfdUrlV1.toString(): scrfdBytesV1,
          arcUrlV1.toString(): arcBytesV1,
        },
      );
      final provisioningSvc = AiModelProvisioningService(
        readinessService: readiness,
        clientFactory: () => client,
        availableBytesProvider: (_) async => 100 * 1024 * 1024,
      );

      final worker = _E2ETestWorker(embeddingSeed: 1.0);
      final store = DriftFaceDetectionStore(database: db);
      final cfgV1 = AiModelConfig(
        scrfdModelPath: '${modelDir.path}/scrfd_10g.onnx',
        arcfaceModelPath: '${modelDir.path}/arcface_w600k_r50.onnx',
        detectorVersion: 'scrfd_10g_v1',
        embeddingModelVersion: 'arcface_v1',
      );
      final stage = OnDeviceFaceRecognitionStage(
        store: store,
        config: cfgV1,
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

      // 1. Download/install verified models cleanly before starting UI
      await tester.runAsync(() async {
        final res = await provisioningSvc.downloadAndInstall(manifestV1);
        expect(res.phase, ModelProvisioningPhase.installed);
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            aiModelManifestProvider.overrideWithValue(manifestV1),
            aiModelReadinessServiceProvider.overrideWithValue(readiness),
            aiModelProvisioningServiceProvider
                .overrideWithValue(provisioningSvc),
            faceRecognitionConfigProvider.overrideWithValue(cfgV1),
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
      container.read(appRouterProvider).go(AppRoutes.aiProcessing);
      await tester.pumpAndSettle();

      expect(find.byType(ExplicitAiProcessingScreen), findsOneWidget);
      expect(find.text('ONNX models ready on device'), findsOneWidget);
      // Models installed -> neither auto scan nor auto worker started
      expect(worker.processedIds, isEmpty);

      // Explicit selection: select Portrait 1 & Portrait 2 (p_3 stays untouched!)
      await tester.ensureVisible(find.text('Portrait 1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Portrait 1'));
      await tester.ensureVisible(find.text('Portrait 2'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Portrait 2'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Process 2 selected photos'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 60)),
      );
      await tester.pumpAndSettle();

      expect(worker.processedIds, unorderedEquals(['p_1', 'p_2']));
      expect(await store.readPhotoAiState('p_3'), isNull);
      // No confirmed People auto-created!
      expect(await db.select(db.people).get(), isEmpty);

      // Confirm p_1 face as new confirmed person 'Sofia Reyes'
      final p1Faces = await store.readDetectedFacesForPhoto('p_1');
      expect(p1Faces, hasLength(1));
      final sofiaId = await container
          .read(peopleControllerProvider.notifier)
          .confirmFaceAssignment(
            faceId: p1Faces.single.id,
            newPersonName: 'Sofia Reyes',
          );
      expect(sofiaId, isNotEmpty);

      // Upgrade model version (arcface_v1 -> arcface_v2): confirmed person survives!
      worker.embeddingSeed = 2.0;
      final cfgV2 = AiModelConfig(
        scrfdModelPath: '${modelDir.path}/scrfd_10g.onnx',
        arcfaceModelPath: '${modelDir.path}/arcface_w600k_r50.onnx',
        detectorVersion: 'scrfd_10g_v1',
        embeddingModelVersion: 'arcface_v2',
      );
      final stageV2 = OnDeviceFaceRecognitionStage(
        store: store,
        config: cfgV2,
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
      final recoverableAfterUpgrade = await store.readRecoverableAiPhotos(
        detectorVersion: cfgV2.detectorVersion,
        embeddingModelVersion: cfgV2.embeddingModelVersion,
      );
      expect(recoverableAfterUpgrade.map((p) => p.id),
          unorderedEquals(['p_1', 'p_2']));

      await tester.runAsync(() async {
        await stageV2.recoverInterruptedBatch();
      });

      final p1ResultsV2 = await store.readFaceResultsForPhoto('p_1');
      expect(p1ResultsV2.single.matchStatus, FaceMatchStatusValues.confirmed);
      expect(p1ResultsV2.single.personId, sofiaId);
      expect(p1ResultsV2.single.modelVersion, 'arcface_v2');

      // Reset all face data clears People, DetectedFaces, Results, AND PhotoAiStates
      // while preserving original ImportedPhotos!
      await container.read(peopleControllerProvider.notifier).resetAllFaceData();
      expect(await db.select(db.people).get(), isEmpty);
      expect(await db.select(db.detectedFaces).get(), isEmpty);
      expect(await db.select(db.faceRecognitionResults).get(), isEmpty);
      expect(await db.select(db.photoAiStates).get(), isEmpty);
      expect(await db.select(db.importedPhotos).get(), hasLength(3));
    });
  });
}
