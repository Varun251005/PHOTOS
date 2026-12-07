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
import 'package:pixora/features/gallery/data/services/photo_deletion_service.dart';
import 'package:pixora/features/gallery/presentation/screens/album_photo_viewer_screen.dart';
import 'package:pixora/features/people/data/repositories/drift_people_repository.dart';
import 'package:pixora/features/people/presentation/people_screen.dart';
import 'package:pixora/features/people/presentation/screens/correct_person_screen.dart';
import 'package:pixora/features/people/presentation/screens/face_review_screen.dart';
import 'package:pixora/features/people/presentation/screens/person_album_screen.dart';
import 'package:pixora/features/people/presentation/screens/unidentified_faces_screen.dart';
import 'package:pixora/features/photo_import/data/datasources/drift_photo_storage.dart';
import 'package:pixora/features/photo_import/data/datasources/file_import_datasource.dart';
import 'package:pixora/features/photo_import/data/datasources/photo_library_datasource.dart';
import 'package:pixora/features/photo_import/data/repositories/photo_import_repository_impl.dart';
import 'package:pixora/features/photo_import/domain/entities/imported_photo.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_asset.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_permission_status.dart';
import 'package:pixora/features/photo_import/domain/repositories/photo_import_repository.dart';
import 'package:pixora/features/photo_import/domain/services/photo_processing_service.dart';
import 'package:pixora/features/photo_import/presentation/providers/photo_import_providers.dart';
import 'package:pixora/routing/app_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 1x1 PNG bytes for real file-backed thumbnail & viewer tests.
final _validPngBytes = Uint8List.fromList(<int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
  0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
  0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
  0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
  0x42, 0x60, 0x82,
]);

class _ConfigurablePhotoLibrary implements PhotoLibraryDataSource {
  Future<DeviceAssetDeleteResult> Function(List<String> ids)? deleteHandler;
  final Map<String, Uint8List?> originalBytesById = {};

  @override
  Future<PhotoPermissionState> checkPermission() async =>
      PhotoPermissionState.authorized;
  @override
  Future<PhotoPermissionState> requestPermission() async =>
      PhotoPermissionState.authorized;
  @override
  Future<PhotoPermissionState> presentLimitedPicker() async =>
      PhotoPermissionState.limited;
  @override
  Future<void> openSettings() async {}
  @override
  Future<PhotoLibraryPage> fetchPage({
    required int page,
    required int pageSize,
  }) async =>
      const PhotoLibraryPage(assets: [], totalCount: 0, hasMore: false);
  @override
  Future<Uint8List?> fetchThumbnail(String assetId, {int size = 256}) async =>
      _validPngBytes;
  @override
  Future<String?> fetchOriginalFilePath(String assetId) async => null;
  @override
  Future<Uint8List?> fetchOriginalBytes(String assetId) async =>
      originalBytesById[assetId];
  @override
  Future<DeviceAssetDeleteResult> deleteOriginalAssets(
    List<String> assetIds,
  ) async {
    if (deleteHandler != null) return deleteHandler!(assetIds);
    return DeviceAssetDeleteResult(
      deletedIds: assetIds.toSet(),
      missingIds: const {},
      failedIds: const {},
      outcome: DeviceAssetDeleteOutcome.deleted,
    );
  }
}

class _NoopFileDataSource implements FileImportDataSource {
  @override
  Future<PhotoAsset?> capturePhoto() async => null;
  @override
  Future<List<PhotoAsset>> pickFilesOrFolder() async => const [];
}

class _TempDriftStorage extends DriftLocalPhotoStorage {
  _TempDriftStorage({required super.database, required this.thumbRoot});
  final Directory thumbRoot;

  @override
  Future<String?> storeThumbnailBytes(String photoId, Uint8List bytes) async {
    final thumbDir = Directory('${thumbRoot.path}/pixora_thumbnails');
    if (!thumbDir.existsSync()) thumbDir.createSync(recursive: true);
    final file = File('${thumbDir.path}/$photoId.png');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  @override
  Future<Uint8List?> generateOptimizedThumbnail(
    Uint8List sourceBytes, {
    int targetWidth = 360,
  }) async =>
      _validPngBytes;
}

class _TrackingWorker implements FaceInferenceWorker {
  _TrackingWorker({this.gate});
  Completer<void>? gate;
  final List<String> processedPhotoIds = [];
  int activeCount = 0;
  int maxConcurrent = 0;

  @override
  Future<void> initialize(AiModelConfig config) async {}

  @override
  Future<List<PrototypeFaceResult>> processPreparedImage({
    required String photoId,
    required AiPreparedImage image,
    required AiModelConfig config,
    bool Function()? isCancelled,
  }) async {
    activeCount++;
    if (activeCount > maxConcurrent) maxConcurrent = activeCount;
    try {
      if (gate != null && !gate!.isCompleted) {
        await gate!.future;
      }
      processedPhotoIds.add(photoId);
      final emb = Float32List(512)..[0] = 1.0;
      return [
        PrototypeFaceResult(
          bbox: const [20, 20, 120, 120],
          score: 0.95,
          landmarks: const [
            [40, 50],
            [90, 50],
            [65, 75],
            [45, 95],
            [85, 95],
          ],
          embedding: emb,
          detectMs: 5,
          alignMs: 2,
          embedMs: 8,
        ),
      ];
    } finally {
      activeCount--;
    }
  }

  @override
  void requestCancel() {}

  @override
  Future<void> dispose() async {}
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  final storedProfileJson = jsonEncode({
    'id': 'profile_1',
    'displayName': 'Maya Patel',
    'dateOfBirth': '1994-05-12',
    'createdAt': '2026-12-06T10:00:00.000Z',
    'updatedAt': '2026-12-06T10:00:00.000Z',
  });

  late Directory tempDir;
  late AppDatabase db;
  late _ConfigurablePhotoLibrary fakeLibrary;
  late _TempDriftStorage storage;
  late PhotoImportRepositoryImpl importRepo;
  late DriftPeopleRepository peopleRepo;
  late DriftFaceDetectionStore detectionStore;

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'pixora_local_user_profile_v1': storedProfileJson,
    });
    tempDir = await Directory.systemTemp.createTemp('pixora_milestone_');
    db = AppDatabase.forTesting(NativeDatabase.memory());
    fakeLibrary = _ConfigurablePhotoLibrary();
    storage = _TempDriftStorage(database: db, thumbRoot: tempDir);
    importRepo = PhotoImportRepositoryImpl(
      libraryDataSource: fakeLibrary,
      fileDataSource: _NoopFileDataSource(),
      localStorage: storage,
    );
    peopleRepo = DriftPeopleRepository(database: db);
    detectionStore = DriftFaceDetectionStore(database: db);
  });

  tearDown(() async {
    await db.close();
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  Future<ImportedPhoto> seedPhoto({
    required String id,
    required DateTime capturedAt,
    PhotoImportSourceType sourceType = PhotoImportSourceType.filesAndFolders,
    String? sourceReference,
    String? thumbnailPath,
    int width = 800,
    int height = 600,
  }) async {
    final now = DateTime.utc(2026, 12, 7, 10, 0);
    final photo = ImportedPhoto(
      id: id,
      sourceAssetId: 'src_$id',
      sourceType: sourceType,
      displayName: 'Photo_$id.png',
      capturedAt: capturedAt,
      width: width,
      height: height,
      thumbnailPath: thumbnailPath,
      sourceReference: sourceReference,
      importedAt: now,
      processingStatus: PhotoProcessingStatus.imported,
    );
    await db.into(db.importedPhotos).insert(
          ImportedPhotosCompanion.insert(
            id: photo.id,
            sourceAssetId: photo.sourceAssetId,
            sourceType: photo.sourceType.name,
            displayName: photo.displayName,
            capturedAt: photo.capturedAt,
            width: photo.width,
            height: photo.height,
            thumbnailPath: Value(photo.thumbnailPath),
            sourceReference: Value(photo.sourceReference),
            importedAt: photo.importedAt,
            processingStatus: photo.processingStatus.name,
          ),
        );
    return photo;
  }

  Future<void> seedPerson(
    String id,
    String name, {
    String? repFaceId,
  }) async {
    final now = DateTime.utc(2026, 12, 7, 10, 0);
    await db.into(db.people).insert(
          PeopleCompanion.insert(
            id: id,
            displayName: Value(name),
            representativeFaceId: Value(repFaceId),
            createdAt: now,
            updatedAt: now,
          ),
        );
  }

  Future<void> seedFaceAndResult({
    required String faceId,
    required String photoId,
    int faceIndex = 0,
    String? personId,
    required String matchStatus,
    double? similarity,
    double left = 100,
    double top = 100,
    double right = 250,
    double bottom = 250,
  }) async {
    final now = DateTime.utc(2026, 12, 7, 11, 0);
    final emb = DriftFaceDetectionStore.validateAndNormalizeEmbedding(
      Float32List(512)..[faceIndex % 10] = 1.0,
    );
    await db.into(db.detectedFaces).insert(
          DetectedFacesCompanion.insert(
            id: faceId,
            photoId: photoId,
            faceIndex: Value(faceIndex),
            bboxLeft: left,
            bboxTop: top,
            bboxRight: right,
            bboxBottom: bottom,
            confidence: 0.96,
            embeddingBlob:
                Value(DriftFaceDetectionStore.encodeEmbeddingBlob(emb)),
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
            matchStatus: matchStatus,
            similarityScore: Value(similarity),
            modelVersion: 'arcface_w600k_r50',
            createdAt: now,
          ),
        );
  }

  group('People albums & safe deletion integrity', () {
    test(
        'multi-person photo appears in both albums, prevents duplicates, and Pixora-only delete updates all albums without deleting originals or People',
        () async {
      final origFile = File('${tempDir.path}/originals/shared_orig.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(_validPngBytes);
      final thumbPath = await storage.storeThumbnailBytes('p_shared', _validPngBytes);
      final soloThumb = await storage.storeThumbnailBytes('p_solo', _validPngBytes);

      final sharedPhoto = await seedPhoto(
        id: 'p_shared',
        capturedAt: DateTime.utc(2026, 12, 5),
        sourceReference: origFile.path,
        thumbnailPath: thumbPath,
      );
      await seedPhoto(
        id: 'p_solo',
        capturedAt: DateTime.utc(2026, 12, 4),
        thumbnailPath: soloThumb,
      );

      await seedPerson('person_a', 'Alice', repFaceId: 'f_shared_a');
      await seedPerson('person_b', 'Bob', repFaceId: 'f_shared_b');

      // One photo has 2 confirmed faces for Alice + 1 confirmed face for Bob.
      await seedFaceAndResult(
        faceId: 'f_shared_a',
        photoId: 'p_shared',
        faceIndex: 0,
        personId: 'person_a',
        matchStatus: 'confirmed',
      );
      await seedFaceAndResult(
        faceId: 'f_shared_a2',
        photoId: 'p_shared',
        faceIndex: 1,
        personId: 'person_a',
        matchStatus: 'confirmed',
      );
      await seedFaceAndResult(
        faceId: 'f_shared_b',
        photoId: 'p_shared',
        faceIndex: 2,
        personId: 'person_b',
        matchStatus: 'confirmed',
      );
      await seedFaceAndResult(
        faceId: 'f_solo_a',
        photoId: 'p_solo',
        faceIndex: 0,
        personId: 'person_a',
        matchStatus: 'confirmed',
      );

      final initialLib = await peopleRepo.loadPeopleLibrary();
      // Deduplicated per person: Alice has 2 photos (not 3!), Bob has 1 photo.
      expect(initialLib.findById('person_a')!.photoCount, 2);
      expect(initialLib.findById('person_b')!.photoCount, 1);

      final deletionSvc = PhotoDeletionService(repository: importRepo);
      final report = await deletionSvc.deleteFromPixoraOnly([sharedPhoto]);
      expect(report.pixoraRemovedCount, 1);
      expect(report.deviceDeletedCount, 0);

      // Original file on disk must stay untouched!
      expect(origFile.existsSync(), isTrue);
      // Pixora-owned thumbnail must be removed safely.
      expect(File(thumbPath!).existsSync(), isFalse);
      // Unrelated solo thumbnail untouched.
      expect(File(soloThumb!).existsSync(), isTrue);

      // Zero orphaned faces/results/AI states for deleted photo.
      expect(await detectionStore.readDetectedFacesForPhoto('p_shared'), isEmpty);
      expect(await detectionStore.readFaceResultsForPhoto('p_shared'), isEmpty);
      expect(await detectionStore.readPhotoAiState('p_shared'), isNull);

      // Both People albums updated; Bob still exists with 0 photos; Alice keeps p_solo!
      final afterLib = await peopleRepo.loadPeopleLibrary();
      final aliceAfter = afterLib.findById('person_a')!;
      final bobAfter = afterLib.findById('person_b')!;
      expect(aliceAfter.photoCount, 1);
      expect(aliceAfter.photos.single.id, 'p_solo');
      expect(bobAfter.photoCount, 0);
      expect(bobAfter.displayName, 'Bob');

      // Check representativeFaceId cleared cleanly so no dangling pointer remains
      final bobRow = await (db.select(db.people)
            ..where((t) => t.id.equals('person_b')))
          .getSingle();
      expect(bobRow.representativeFaceId, isNull);
    });

    test(
        'device-original deletion preserves Pixora DB record when denied, cancelled, missing, or failed, and removes both on success',
        () async {
      final localOrig = File('${tempDir.path}/local_orig.png')
        ..writeAsBytesSync(_validPngBytes);
      final pLib = await seedPhoto(
        id: 'p_lib',
        capturedAt: DateTime.utc(2026, 12, 1),
        sourceType: PhotoImportSourceType.photoLibrary,
      );
      final pFile = await seedPhoto(
        id: 'p_file',
        capturedAt: DateTime.utc(2026, 12, 2),
        sourceType: PhotoImportSourceType.filesAndFolders,
        sourceReference: localOrig.path,
      );
      final pMissing = await seedPhoto(
        id: 'p_missing',
        capturedAt: DateTime.utc(2026, 12, 3),
        sourceType: PhotoImportSourceType.filesAndFolders,
        sourceReference: '${tempDir.path}/does_not_exist.png',
      );
      await seedPerson('person_maya', 'Maya');
      await seedFaceAndResult(
        faceId: 'f_lib',
        photoId: 'p_lib',
        personId: 'person_maya',
        matchStatus: 'confirmed',
      );

      final svc = PhotoDeletionService(repository: importRepo);

      // 1) Permission denied -> DB record preserved
      fakeLibrary.deleteHandler = (_) async => const DeviceAssetDeleteResult(
            deletedIds: {},
            missingIds: {},
            failedIds: {'src_p_lib'},
            outcome: DeviceAssetDeleteOutcome.permissionDenied,
          );
      final denied = await svc.deleteOriginalFromDeviceAndPixora([pLib]);
      expect(denied.permissionDenied, isTrue);
      expect(denied.pixoraRemovedCount, 0);
      expect((await importRepo.getImportedPhotos()).any((p) => p.id == 'p_lib'), isTrue);

      // 2) User cancelled OS confirmation -> DB record preserved
      fakeLibrary.deleteHandler = (_) async => const DeviceAssetDeleteResult(
            deletedIds: {},
            missingIds: {},
            failedIds: {'src_p_lib'},
            outcome: DeviceAssetDeleteOutcome.cancelled,
          );
      final cancelled = await svc.deleteOriginalFromDeviceAndPixora([pLib]);
      expect(cancelled.cancelled, isTrue);
      expect(cancelled.pixoraRemovedCount, 0);
      expect((await importRepo.getImportedPhotos()).any((p) => p.id == 'p_lib'), isTrue);

      // 3) Already missing original -> kept in Pixora until explicitly removed
      final missingRes = await svc.deleteOriginalFromDeviceAndPixora([pMissing]);
      expect(missingRes.hasMissingOriginals, isTrue);
      expect(missingRes.pixoraRemovedCount, 0);
      expect((await importRepo.getImportedPhotos()).any((p) => p.id == 'p_missing'), isTrue);

      // Explicit Pixora cleanup for already-missing asset succeeds
      final cleanupRes = await svc.deleteFromPixoraOnly([pMissing]);
      expect(cleanupRes.pixoraRemovedCount, 1);
      expect((await importRepo.getImportedPhotos()).any((p) => p.id == 'p_missing'), isFalse);

      // 4) Successful device deletion removes both device file/asset and Pixora DB record
      fakeLibrary.deleteHandler = (ids) async => DeviceAssetDeleteResult(
            deletedIds: ids.toSet(),
            missingIds: const {},
            failedIds: const {},
            outcome: DeviceAssetDeleteOutcome.deleted,
          );
      final ok = await svc.deleteOriginalFromDeviceAndPixora([pLib, pFile]);
      expect(ok.deviceDeletedCount, 2);
      expect(ok.pixoraRemovedCount, 2);
      expect(localOrig.existsSync(), isFalse);
      expect(await importRepo.getImportedPhotos(), isEmpty);
      // Person profile preserved
      expect((await peopleRepo.loadPeopleLibrary()).findById('person_maya'), isNotNull);
    });
  });

  group('PersonAlbumScreen redesign, layout alignment, and multi-select deletion', () {
    testWidgets(
        'PersonAlbumScreen is top-aligned cleanly (no large empty top gap), responsive at 320x568 & 430x932, and multi-select removes across all affected albums',
        (tester) async {
      final orig1 = File('${tempDir.path}/orig_1.png')..writeAsBytesSync(_validPngBytes);
      final orig2 = File('${tempDir.path}/orig_2.png')..writeAsBytesSync(_validPngBytes);
      await seedPhoto(
        id: 'p_1',
        capturedAt: DateTime.utc(2026, 12, 6),
        sourceReference: orig1.path,
      );
      await seedPhoto(
        id: 'p_2',
        capturedAt: DateTime.utc(2026, 11, 20),
        sourceReference: orig2.path,
      );
      await seedPerson('person_maya', 'Maya Patel');
      await seedPerson('person_leo', 'Leo Chen');

      // p_1 belongs to both Maya and Leo; p_2 belongs to Maya.
      await seedFaceAndResult(
        faceId: 'f_1_maya',
        photoId: 'p_1',
        faceIndex: 0,
        personId: 'person_maya',
        matchStatus: 'confirmed',
      );
      await seedFaceAndResult(
        faceId: 'f_1_leo',
        photoId: 'p_1',
        faceIndex: 1,
        personId: 'person_leo',
        matchStatus: 'confirmed',
      );
      await seedFaceAndResult(
        faceId: 'f_2_maya',
        photoId: 'p_2',
        faceIndex: 0,
        personId: 'person_maya',
        matchStatus: 'confirmed',
      );

      for (final size in const [Size(320, 568), Size(430, 932)]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              photoImportRepositoryProvider.overrideWithValue(importRepo),
            ],
            child: MediaQuery(
              data: MediaQueryData(size: size, disableAnimations: true),
              child: const MaterialApp(
                home: PersonAlbumScreen(personId: 'person_maya'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Merge'), findsOneWidget);
        expect(find.text('Split'), findsOneWidget);
        expect(find.text('Edit name'), findsOneWidget);
        expect(find.text('December 2026'), findsOneWidget);
        expect(find.text('November 2026'), findsOneWidget);

        // Verify top-bar is anchored near top of screen (not vertically centered!).
        final headerTop = tester.getTopLeft(find.text('Maya')).dy;
        expect(headerTop, lessThan(80.0));
      }

      // Multi-select deletion on PersonAlbumScreen
      await tester.tap(find.byTooltip('Select photos'));
      await tester.pumpAndSettle();
      expect(find.text('0 selected'), findsOneWidget);

      await tester.tap(find.text('Select all'));
      await tester.pumpAndSettle();
      expect(find.text('2 selected'), findsOneWidget);

      await tester.tap(find.text('Remove (2)'));
      await tester.pumpAndSettle();
      expect(find.text('Remove 2 photos from Pixora?'), findsOneWidget);

      await tester.tap(find.text('Remove from Pixora'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();

      // Both Maya and Leo albums updated; originals untouched; Person profiles preserved
      final lib = await peopleRepo.loadPeopleLibrary();
      expect(lib.findById('person_maya')!.photoCount, 0);
      expect(lib.findById('person_leo')!.photoCount, 0);
      expect(orig1.existsSync(), isTrue);
      expect(orig2.existsSync(), isTrue);
      expect(find.text('No photos in this album yet'), findsOneWidget);
    });
  });

  group('AlbumPhotoViewerScreen navigation, zoom reset, loading/error & deletion', () {
    testWidgets(
        'renders original image, keeps navigation scoped to album with position indicator, resets zoom on swipe, handles errors, and deletes safely',
        (tester) async {
      final orig1 = File('${tempDir.path}/v1.png')..writeAsBytesSync(_validPngBytes);
      final orig2 = File('${tempDir.path}/v2.png')..writeAsBytesSync(_validPngBytes);
      final orig3 = File('${tempDir.path}/v3.png')..writeAsBytesSync(_validPngBytes);

      final albumPhotos = [
        await seedPhoto(id: 'v_1', capturedAt: DateTime.utc(2026, 12, 3), sourceReference: orig1.path),
        await seedPhoto(id: 'v_2', capturedAt: DateTime.utc(2026, 12, 2), sourceReference: orig2.path),
        await seedPhoto(id: 'v_3', capturedAt: DateTime.utc(2026, 12, 1), sourceReference: orig3.path),
      ];
      // Unrelated photo outside album must NOT be included in viewer navigation.
      await seedPhoto(id: 'v_unrelated', capturedAt: DateTime.utc(2026, 12, 4));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            photoImportRepositoryProvider.overrideWithValue(importRepo),
          ],
          child: MediaQuery(
            data: const MediaQueryData(size: Size(390, 844), disableAnimations: true),
            child: MaterialApp(
              home: AlbumPhotoViewerScreen(
                photos: albumPhotos,
                initialIndex: 1,
                personId: 'person_maya',
                albumTitle: 'Maya Patel',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Opens on index 1 -> "2 / 3"
      expect(find.text('2 / 3'), findsOneWidget);
      expect(find.text('Photo_v_2.png'), findsOneWidget);

      // Next / previous navigation
      await tester.tap(find.byTooltip('Next photo'));
      await tester.pumpAndSettle();
      expect(find.text('3 / 3'), findsOneWidget);
      expect(find.text('Photo_v_3.png'), findsOneWidget);

      // Zoom in via double tap, verify InteractiveViewer scales up, then tap Previous
      // and confirm zoom resets cleanly on page switch!
      await tester.tap(find.byType(InteractiveViewer));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.byType(InteractiveViewer));
      await tester.pumpAndSettle();
      final zoomedViewer = tester.widget<InteractiveViewer>(find.byType(InteractiveViewer));
      expect(zoomedViewer.transformationController!.value.getMaxScaleOnAxis(), greaterThan(1.5));

      await tester.tap(find.byTooltip('Previous photo'));
      await tester.pumpAndSettle();
      expect(find.text('2 / 3'), findsOneWidget);
      final resetViewer = tester.widget<InteractiveViewer>(find.byType(InteractiveViewer));
      expect(resetViewer.transformationController!.value.getMaxScaleOnAxis(), closeTo(1.0, 1e-4));

      // Swipe horizontally to verify PageView swipe works when unzoomed
      await tester.fling(find.byType(PageView), const Offset(350, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.text('1 / 3'), findsOneWidget);
      await tester.fling(find.byType(PageView), const Offset(-350, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.text('2 / 3'), findsOneWidget);

      // Delete current photo (v_2) -> stays safely inside album viewer at "2 / 2" (Photo_v_3)
      await tester.tap(find.byTooltip('Delete photo'));
      await tester.pumpAndSettle();
      expect(find.text('Remove from Pixora?'), findsOneWidget);
      await tester.tap(find.text('Remove from Pixora'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();

      expect(find.text('2 / 2'), findsOneWidget);
      expect(find.text('Photo_v_3.png'), findsOneWidget);
      expect(orig2.existsSync(), isTrue); // Original stayed safe

      // Verify missing/error original loader renders clean error state without crash
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            photoImportRepositoryProvider.overrideWithValue(importRepo),
          ],
          child: MaterialApp(
            home: AlbumPhotoViewerScreen(
              photos: [albumPhotos.first],
              initialIndex: 0,
              originalImageLoaderOverride: (_) async => null,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Original image unavailable'), findsOneWidget);
    });
  });

  group('Review queue, multi-face tagging, manual_user_tag survival & scoped import AI', () {
    testWidgets(
        'FaceReviewScreen does not skip next face when confirming, distinguishes pending counts, preserves suggestedPersonId, and supports multi-face selection in CorrectPersonScreen',
        (tester) async {
      final p1 = await seedPhoto(id: 'r_1', capturedAt: DateTime.utc(2026, 12, 3));
      final p2 = await seedPhoto(id: 'r_2', capturedAt: DateTime.utc(2026, 12, 2));
      final pMulti = await seedPhoto(id: 'r_multi', capturedAt: DateTime.utc(2026, 12, 1));

      await seedPerson('person_maya', 'Maya Patel');
      await seedPerson('person_leo', 'Leo Chen');

      // Confirmed baseline so Maya & Leo are namedPeople
      await seedFaceAndResult(
        faceId: 'f_base_maya',
        photoId: 'r_multi',
        faceIndex: 0,
        personId: 'person_maya',
        matchStatus: 'confirmed',
      );
      // Multi-face second face in r_multi is unidentified
      await seedFaceAndResult(
        faceId: 'f_multi_2',
        photoId: 'r_multi',
        faceIndex: 1,
        personId: null,
        matchStatus: 'unidentified',
      );
      // Suggested items for review queue: r_1 (suggested Maya) & r_2 (suggested Leo)
      await seedFaceAndResult(
        faceId: 'f_r1',
        photoId: 'r_1',
        personId: 'person_maya',
        matchStatus: 'suggested',
        similarity: 0.88,
      );
      await seedFaceAndResult(
        faceId: 'f_r2',
        photoId: 'r_2',
        personId: 'person_leo',
        matchStatus: 'suggested',
        similarity: 0.85,
      );

      final lib = await peopleRepo.loadPeopleLibrary();
      expect(lib.pendingReviewCount, 3);
      expect(lib.suggestedFacesCount, 2);
      expect(lib.unidentifiedOnlyFacesCount, 1);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            photoImportRepositoryProvider.overrideWithValue(importRepo),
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

      // PeopleScreen & UnidentifiedFacesScreen distinguish suggested vs unidentified
      router.go(AppRoutes.people);
      await tester.pumpAndSettle();
      expect(find.byType(PeopleScreen), findsOneWidget);
      expect(find.text('2 suggested matches · 1 unidentified face'), findsOneWidget);

      router.push('/people/unidentified');
      await tester.pumpAndSettle();
      expect(find.byType(UnidentifiedFacesScreen), findsOneWidget);
      expect(find.textContaining('2 suggested · 1 unidentified'), findsOneWidget);

      // Tapping suggested face card preserves suggestedPersonId preselected!
      await tester.tap(find.textContaining('Photo_r_1.png'));
      await tester.pumpAndSettle();
      expect(find.byType(CorrectPersonScreen), findsOneWidget);
      expect(find.text('Save as Maya'), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();

      // Open FaceReviewScreen via Start reviewing -> confirm r_1 -> must NOT skip r_2!
      await tester.tap(find.text('Start reviewing'));
      await tester.pumpAndSettle();
      expect(find.byType(FaceReviewScreen), findsOneWidget);
      expect(find.text('Is this Maya Patel?'), findsOneWidget);

      await tester.tap(find.text('Yes, this is Maya Patel'));
      await tester.pumpAndSettle();
      // Immediately lands on r_2 (Leo Chen), NOT skipping it to r_multi!
      expect(find.text('Is this Leo Chen?'), findsOneWidget);

      // Verify multi-face selection in CorrectPersonScreen from PhotoDetailsScreen (r_multi)
      router.go('/people/correct', extra: <String, String?>{'photoId': pMulti.id});
      await tester.pumpAndSettle();
      expect(find.text('Choose face in this photo'), findsOneWidget);
      expect(find.text('Face #2'), findsOneWidget);

      // Assign Face #2 to Leo without overwriting Face #1 (Maya)
      await tester.tap(find.text('Face #2'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Leo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Leo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save as Leo'));
      await tester.pumpAndSettle();

      final multiPeople = await peopleRepo.getPeopleForPhoto(pMulti.id);
      expect(multiPeople.map((p) => p.id), unorderedEquals(['person_maya', 'person_leo']));
      expect(p1.id, 'r_1');
      expect(p2.id, 'r_2');
    });

    test(
        'manual_user_tag confirmation survives subsequent SCRFD AI processing cleanly',
        () async {
      await seedPhoto(id: 'p_manual', capturedAt: DateTime.utc(2026, 12, 1));
      await peopleRepo.assignPersonToPhoto(
        photoId: 'p_manual',
        newPersonName: 'Sofia Reyes',
      );

      final beforeFaces = await detectionStore.readDetectedFacesForPhoto('p_manual');
      expect(beforeFaces.single.detectorVersion, 'manual_user_tag');
      expect(beforeFaces.single.bboxRight, closeTo(640.0, 1e-4)); // pixel space 0.8 * 800

      // Simulate subsequent SCRFD + ArcFace processing on p_manual with smaller bbox
      final scrfdDir = Directory('${tempDir.path}/models')..createSync();
      final scrfdFile = File('${scrfdDir.path}/scrfd_10g.onnx')..writeAsBytesSync([1]);
      final arcFile = File('${scrfdDir.path}/arcface_w600k_r50.onnx')..writeAsBytesSync([1]);

      final stage = OnDeviceFaceRecognitionStage(
        store: detectionStore,
        config: AiModelConfig(
          scrfdModelPath: scrfdFile.path,
          arcfaceModelPath: arcFile.path,
        ),
        workerFactory: () => _TrackingWorker(),
        loadPhotoBytes: (_, {inlineBytes}) async => _validPngBytes,
        prepareEncodedImage: (_, {required maxDimension, knownWidth, knownHeight}) async =>
            AiPreparedImage(
          rgba: Uint8List(4),
          width: 800,
          height: 600,
          originalWidth: 800,
          originalHeight: 600,
        ),
      );

      await stage.analyzeExplicitBatch(
        photos: [
          ImportedPhoto(
            id: 'p_manual',
            sourceAssetId: 'src_p_manual',
            sourceType: PhotoImportSourceType.photoLibrary,
            displayName: 'Photo_p_manual.png',
            capturedAt: DateTime.utc(2026, 12, 1),
            width: 800,
            height: 600,
            importedAt: DateTime.utc(2026, 12, 7),
            processingStatus: PhotoProcessingStatus.imported,
          ),
        ],
      );

      // User confirmation preserved AND real SCRFD face + 512-D embedding now persisted!
      final afterRes = await detectionStore.readFaceResultsForPhoto('p_manual');
      final afterFaces = await detectionStore.readDetectedFacesForPhoto('p_manual');
      expect(afterRes.single.matchStatus, 'confirmed');
      expect(afterFaces.single.detectorVersion, 'scrfd_10g');
      expect(afterFaces.single.embeddingBlob, isNotNull);
      expect(afterFaces.single.embeddingBlob!.lengthInBytes, 2048);
    });

    test(
        'import processing scans only the new batch via readiness resolver, prevents overlapping batches, and skips PhotoAiStates when models unavailable',
        () async {
      // Pre-existing library photo NOT in the new import batch
      await seedPhoto(id: 'existing_old', capturedAt: DateTime.utc(2026, 11, 1));

      // Case 1: Models NOT ready -> recoverable fallback leaves PhotoAiStates untouched
      final missingDir = Directory('${tempDir.path}/missing_models');
      final missingReadiness = AiModelReadinessService(
        modelDirectoryProvider: () async => missingDir.path,
      );
      final worker1 = _TrackingWorker();
      final stageUnavailable = OnDeviceFaceRecognitionStage(
        store: detectionStore,
        readinessResolver: () => missingReadiness.checkReadiness(),
        workerFactory: () => worker1,
      );
      final svcUnavailable = PhotoProcessingService(
        repository: importRepo,
        faceStage: stageUnavailable,
      );

      final resUnavailable = await svcUnavailable
          .processAssets(
            assets: [
              PhotoAsset(
                id: 'new_a1',
                title: 'New 1',
                capturedAt: DateTime.utc(2026, 12, 7),
                width: 800,
                height: 600,
                sourceType: PhotoImportSourceType.photoLibrary,
                inlinePreviewBytes: _validPngBytes,
              ),
            ],
          )
          .toList();
      expect(resUnavailable.last.recognizedPeopleCount, isNull);
      expect(resUnavailable.last.facesToReviewCount, isNull);
      expect(worker1.processedPhotoIds, isEmpty);
      expect(await db.select(db.photoAiStates).get(), isEmpty);

      // Case 2: Valid ONNX models ready -> processes ONLY new batch & serializes on gate!
      final readyDir = Directory('${tempDir.path}/ready_models')..createSync();
      File('${readyDir.path}/scrfd_10g.onnx')
          .writeAsBytesSync(List<int>.filled(32, 0x08));
      File('${readyDir.path}/arcface_w600k_r50.onnx')
          .writeAsBytesSync(List<int>.filled(32, 0x08));
      final readySvc = AiModelReadinessService(
        modelDirectoryProvider: () async => readyDir.path,
        minValidModelBytes: 16,
      );
      final gate = AiBatchExecutionGate();
      final pauseGate = Completer<void>();
      final worker2 = _TrackingWorker(gate: pauseGate);

      final stageReady = OnDeviceFaceRecognitionStage(
        store: detectionStore,
        readinessResolver: () => readySvc.checkReadiness(),
        executionGate: gate,
        workerFactory: () => worker2,
        loadPhotoBytes: (_, {inlineBytes}) async => _validPngBytes,
        prepareEncodedImage: (_, {required maxDimension, knownWidth, knownHeight}) async =>
            AiPreparedImage(
          rgba: Uint8List(4),
          width: 1,
          height: 1,
          originalWidth: 1,
          originalHeight: 1,
        ),
      );

      final explicitOther = await seedPhoto(
        id: 'explicit_item',
        capturedAt: DateTime.utc(2026, 12, 6),
      );
      final importSvc = PhotoProcessingService(
        repository: importRepo,
        faceStage: stageReady,
      );

      // Launch import batch and overlapping explicit batch concurrently on shared gate
      final fImport = importSvc
          .processAssets(
            assets: [
              PhotoAsset(
                id: 'new_a2',
                title: 'New 2',
                capturedAt: DateTime.utc(2026, 12, 7),
                width: 800,
                height: 600,
                sourceType: PhotoImportSourceType.photoLibrary,
                inlinePreviewBytes: _validPngBytes,
              ),
            ],
          )
          .toList();
      final fExplicit = stageReady.analyzeExplicitBatch(
        photos: [explicitOther],
        overrideConfig: (await readySvc.checkReadiness()).config,
      );

      await Future<void>.delayed(const Duration(milliseconds: 50));
      pauseGate.complete();

      final importEvents = await fImport;
      final explicitRes = await fExplicit;

      // Neither overlapped (maxConcurrent == 1), pre-existing 'existing_old' was NOT scanned!
      expect(worker2.maxConcurrent, 1);
      expect(await detectionStore.readPhotoAiState('existing_old'), isNull);
      expect(importEvents.last.facesToReviewCount, greaterThanOrEqualTo(1));
      expect(explicitRes.processedPhotos, 1);
    });
  });
}
