import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixora/core/database/app_database.dart';
import 'package:pixora/core/errors/app_exceptions.dart';
import 'package:pixora/features/photo_import/data/datasources/drift_photo_storage.dart';
import 'package:pixora/features/photo_import/data/datasources/file_import_datasource.dart';
import 'package:pixora/features/photo_import/data/datasources/local_photo_storage.dart';
import 'package:pixora/features/photo_import/data/datasources/photo_library_datasource.dart';
import 'package:pixora/features/photo_import/data/repositories/photo_import_repository_impl.dart';
import 'package:pixora/features/photo_import/domain/entities/imported_photo.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_asset.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_permission_status.dart';
import 'package:pixora/features/photo_import/domain/repositories/photo_import_repository.dart';
import 'package:pixora/features/photo_import/domain/services/photo_processing_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StubLibrary implements PhotoLibraryDataSource {
  final Map<String, Uint8List?> thumbnails = <String, Uint8List?>{};

  @override
  Future<PhotoPermissionState> checkPermission() async =>
      PhotoPermissionState.authorized;

  @override
  Future<PhotoLibraryPage> fetchPage({
    required int page,
    required int pageSize,
  }) async =>
      const PhotoLibraryPage(assets: [], totalCount: 0, hasMore: false);

  @override
  Future<Uint8List?> fetchThumbnail(String assetId, {int size = 256}) async {
    return thumbnails[assetId];
  }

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

class _TempDirDriftStorage extends DriftLocalPhotoStorage {
  _TempDirDriftStorage({
    required super.database,
    required this.tempRoot,
  });

  final Directory tempRoot;

  @override
  Future<String?> storeThumbnailBytes(String photoId, Uint8List bytes) async {
    if (bytes.isEmpty) return null;
    final thumbDir = Directory('${tempRoot.path}/pixora_thumbnails');
    if (!await thumbDir.exists()) {
      await thumbDir.create(recursive: true);
    }
    final file = File('${thumbDir.path}/$photoId.png');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }
}

void main() {
  late AppDatabase db;
  late Directory tempDir;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase.forTesting(NativeDatabase.memory());
    tempDir = await Directory.systemTemp.createTemp('pixora_drift_test_');
  });

  tearDown(() async {
    await db.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('Migrates legacy SharedPreferences photos and interrupted batch to Drift', () async {
    SharedPreferences.setMockInitialValues({
      SharedPrefsLocalPhotoStorage.importedPhotosKey: jsonEncode([
        {
          'id': 'img_legacy_1',
          'sourceAssetId': 'asset_legacy_1',
          'sourceType': 'photoLibrary',
          'displayName': 'Sunset.jpg',
          'capturedAt': '2025-06-14T12:00:00.000Z',
          'width': 1200,
          'height': 900,
          'thumbnailPath': '/app_private/pixora_thumbnails/img_legacy_1.png',
          'sourceReference': 'asset_legacy_1',
          'isLimitedAccess': false,
          'importedAt': '2026-12-06T10:00:00.000Z',
          'processingStatus': 'imported',
        },
      ]),
      SharedPrefsLocalPhotoStorage.batchProgressKey: jsonEncode({
        'batchId': 'batch_legacy_1',
        'totalCount': 2,
        'processedCount': 1,
        'importedCount': 1,
        'skippedDuplicateCount': 0,
        'failedCount': 0,
        'stage': 'cancelled',
        'statusMessage': 'Paused after 1 of 2 photos.',
        'previewAssets': ['asset_legacy_2'],
      }),
      SharedPrefsLocalPhotoStorage.batchRemainingKey: jsonEncode([
        {
          'id': 'asset_legacy_2',
          'title': 'Beach.jpg',
          'capturedAt': '2025-06-15T12:00:00.000Z',
          'width': 1000,
          'height': 1000,
          'sourceType': 'photoLibrary',
          'filePath': null,
          'isLimitedAccess': false,
        },
      ]),
    });

    final storage = _TempDirDriftStorage(database: db, tempRoot: tempDir);

    final photos = await storage.readImportedPhotos();
    expect(photos.length, 1);
    expect(photos.first.id, 'img_legacy_1');
    expect(photos.first.sourceAssetId, 'asset_legacy_1');
    expect(
      photos.first.thumbnailPath,
      '/app_private/pixora_thumbnails/img_legacy_1.png',
    );

    final batch = await storage.readBatchProgress();
    expect(batch, isNotNull);
    expect(batch!.batchId, 'batch_legacy_1');
    expect(batch.processedCount, 1);

    final remaining = await storage.readRemainingBatchAssets();
    expect(remaining.length, 1);
    expect(remaining.first.id, 'asset_legacy_2');

    // Legacy keys are cleaned after successful migration
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(DriftLocalPhotoStorage.migrationDoneKey), isTrue);
    expect(prefs.getString(SharedPrefsLocalPhotoStorage.importedPhotosKey), isNull);
  });

  test('Enforces duplicate prevention, pagination, and empty AI tables', () async {
    final storage = _TempDirDriftStorage(database: db, tempRoot: tempDir);

    for (var i = 0; i < 5; i++) {
      await storage.saveImportedPhoto(
        ImportedPhoto(
          id: 'img_$i',
          sourceAssetId: 'src_$i',
          sourceType: PhotoImportSourceType.photoLibrary,
          displayName: 'Photo_$i.jpg',
          capturedAt: DateTime.utc(2025, 6, 10 + i),
          width: 800,
          height: 800,
          thumbnailPath: '/thumb/img_$i.png',
          sourceReference: 'src_$i',
          importedAt: DateTime.utc(2026, 12, 6),
          processingStatus: PhotoProcessingStatus.imported,
        ),
      );
    }

    // Attempt duplicate insert with same sourceAssetId
    await storage.saveImportedPhoto(
      ImportedPhoto(
        id: 'img_dup',
        sourceAssetId: 'src_0',
        sourceType: PhotoImportSourceType.photoLibrary,
        displayName: 'Duplicate.jpg',
        capturedAt: DateTime.utc(2025, 6, 20),
        width: 800,
        height: 800,
        importedAt: DateTime.utc(2026, 12, 6),
        processingStatus: PhotoProcessingStatus.imported,
      ),
    );

    expect(await storage.countImportedPhotos(), 5);
    expect(await storage.hasSourceAsset('src_0'), isTrue);

    final page1 = await storage.readImportedPhotosPage(limit: 2, offset: 0);
    final page2 = await storage.readImportedPhotosPage(limit: 2, offset: 2);
    expect(page1.map((p) => p.id), ['img_4', 'img_3']);
    expect(page2.map((p) => p.id), ['img_2', 'img_1']);

    // AI tables remain clean (no fake records)
    expect(await db.select(db.people).get(), isEmpty);
    expect(await db.select(db.detectedFaces).get(), isEmpty);
    expect(await db.select(db.faceRecognitionResults).get(), isEmpty);
  });

  test('Failed thumbnail generation is recorded as failed and can recover', () async {
    final stubLib = _StubLibrary();
    final storage = _TempDirDriftStorage(database: db, tempRoot: tempDir);
    final repo = PhotoImportRepositoryImpl(
      libraryDataSource: stubLib,
      fileDataSource: _StubFiles(),
      localStorage: storage,
    );
    final service = PhotoProcessingService(repository: repo);

    final asset = PhotoAsset(
      id: 'lib_fail_1',
      title: 'CorruptOrBusy.jpg',
      capturedAt: DateTime.utc(2025, 6, 1),
      width: 1000,
      height: 1000,
      sourceType: PhotoImportSourceType.photoLibrary,
    );

    // Initially thumbnail bytes are unavailable (null)
    final events = await service.processAssets(assets: [asset]).toList();
    expect(events.last.importedCount, 0);
    expect(events.last.failedCount, 1);

    final savedBefore = await storage.readImportedPhotos();
    expect(savedBefore.single.processingStatus, PhotoProcessingStatus.failed);

    // Later source recovers thumbnail bytes
    stubLib.thumbnails['lib_fail_1'] = Uint8List.fromList([1, 2, 3, 4]);
    final recovered = await repo.retryFailedThumbnails();
    expect(recovered, 1);

    final savedAfter = await storage.readImportedPhotos();
    expect(savedAfter.single.processingStatus, PhotoProcessingStatus.imported);
    expect(savedAfter.single.thumbnailPath, isNotNull);
    expect(File(savedAfter.single.thumbnailPath!).existsSync(), isTrue);
  });

  test('Missing local source file raises PhotoImportException without touching originals', () async {
    final storage = _TempDirDriftStorage(database: db, tempRoot: tempDir);
    final repo = PhotoImportRepositoryImpl(
      libraryDataSource: _StubLibrary(),
      fileDataSource: _StubFiles(),
      localStorage: storage,
    );

    final missingAsset = PhotoAsset(
      id: 'missing_1',
      title: 'DeletedByUser.jpg',
      capturedAt: DateTime.utc(2025, 6, 1),
      width: 1000,
      height: 1000,
      sourceType: PhotoImportSourceType.filesAndFolders,
      filePath: '${tempDir.path}/does_not_exist.jpg',
    );

    await expectLater(
      () => repo.ingestSingleAsset(missingAsset),
      throwsA(isA<PhotoImportException>()),
    );
    expect(await storage.readImportedPhotos(), isEmpty);
  });
}
