import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pixora/app.dart';
import 'package:pixora/core/database/app_database.dart';
import 'package:pixora/features/photo_import/data/datasources/file_import_datasource.dart';
import 'package:pixora/features/photo_import/data/datasources/local_photo_storage.dart';
import 'package:pixora/features/photo_import/data/datasources/photo_library_datasource.dart';
import 'package:pixora/features/photo_import/data/repositories/photo_import_repository_impl.dart';
import 'package:pixora/features/photo_import/domain/entities/imported_photo.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_asset.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_import_progress.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_permission_status.dart';
import 'package:pixora/features/photo_import/domain/repositories/photo_import_repository.dart';
import 'package:pixora/features/photo_import/domain/services/photo_processing_service.dart';
import 'package:pixora/features/photo_import/presentation/providers/photo_import_providers.dart';
import 'package:pixora/routing/app_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Valid 1x1 transparent PNG bytes for clean in-memory thumbnail tests.
final _samplePngBytes = Uint8List.fromList(<int>[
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

class _FakePhotoLibraryDataSource implements PhotoLibraryDataSource {
  _FakePhotoLibraryDataSource({
    List<PhotoAsset>? assets,
  }) : assets = assets ?? _defaultAssets();

  PhotoPermissionState initialPermission = PhotoPermissionState.notDetermined;
  PhotoPermissionState requestResult = PhotoPermissionState.authorized;
  PhotoPermissionState limitedResult = PhotoPermissionState.limited;
  List<PhotoAsset> assets;
  bool openedSettings = false;
  bool shouldFailFetch = false;

  static List<PhotoAsset> _defaultAssets() {
    return List.generate(
      6,
      (i) => PhotoAsset(
        id: 'lib_asset_$i',
        title: 'IMG_000$i.jpg',
        capturedAt: DateTime(2025, 6, 15 - i),
        width: 1200,
        height: 1200,
        sourceType: PhotoImportSourceType.photoLibrary,
      ),
    );
  }

  @override
  Future<PhotoPermissionState> checkPermission() async => initialPermission;

  @override
  Future<PhotoPermissionState> requestPermission() async {
    initialPermission = requestResult;
    return requestResult;
  }

  @override
  Future<PhotoPermissionState> presentLimitedPicker() async {
    initialPermission = limitedResult;
    return limitedResult;
  }

  @override
  Future<void> openSettings() async {
    openedSettings = true;
  }

  @override
  Future<PhotoLibraryPage> fetchPage({
    required int page,
    required int pageSize,
  }) async {
    if (shouldFailFetch) {
      throw Exception('Gallery read failed');
    }
    final start = page * pageSize;
    if (start >= assets.length) {
      return PhotoLibraryPage(
        assets: const [],
        totalCount: assets.length,
        hasMore: false,
      );
    }
    final end = (start + pageSize).clamp(0, assets.length);
    return PhotoLibraryPage(
      assets: assets.sublist(start, end),
      totalCount: assets.length,
      hasMore: end < assets.length,
    );
  }

  @override
  Future<Uint8List?> fetchThumbnail(String assetId, {int size = 256}) async {
    return _samplePngBytes;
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
}

class _FakeFileImportDataSource implements FileImportDataSource {
  List<PhotoAsset> filesToReturn = const [];
  PhotoAsset? cameraAsset;
  bool shouldThrowOnFiles = false;

  @override
  Future<List<PhotoAsset>> pickFilesOrFolder() async {
    if (shouldThrowOnFiles) {
      throw Exception('Picker unavailable');
    }
    return filesToReturn;
  }

  @override
  Future<PhotoAsset?> capturePhoto() async => cameraAsset;
}

class _TestLocalPhotoStorage extends SharedPrefsLocalPhotoStorage {
  final Set<String> failOnIds = <String>{};
  final List<String> storedThumbnails = <String>[];

  @override
  Future<String?> storeThumbnailBytes(String photoId, Uint8List bytes) async {
    if (failOnIds.contains(photoId)) {
      throw Exception('Simulated disk write failure');
    }
    storedThumbnails.add(photoId);
    return '/app_private/pixora_thumbnails/$photoId.png';
  }

  @override
  Future<Uint8List?> generateOptimizedThumbnail(
    Uint8List sourceBytes, {
    int targetWidth = 360,
  }) async {
    return _samplePngBytes;
  }
}

class _FailingIngestRepository extends PhotoImportRepositoryImpl {
  _FailingIngestRepository({
    required super.libraryDataSource,
    required super.fileDataSource,
    required super.localStorage,
    this.failingAssetId,
  });

  final String? failingAssetId;

  @override
  Future<ImportedPhoto?> ingestSingleAsset(PhotoAsset asset) {
    if (asset.id == failingAssetId) {
      throw Exception('Corrupted asset');
    }
    return super.ingestSingleAsset(asset);
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  const storedProfileJson =
      '{"id":"prof_1","displayName":"Maya","dateOfBirth":"2005-06-14","createdAt":"2026-12-06T10:00:00.000Z"}';

  late _FakePhotoLibraryDataSource fakeLibrary;
  late _FakeFileImportDataSource fakeFiles;
  late _TestLocalPhotoStorage testStorage;

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'pixora_local_user_profile_v1': storedProfileJson,
    });
    fakeLibrary = _FakePhotoLibraryDataSource();
    fakeFiles = _FakeFileImportDataSource();
    testStorage = _TestLocalPhotoStorage();
  });

  Future<ProviderContainer> pumpAtRoute(
    WidgetTester tester,
    String route, {
    Size size = const Size(390, 844),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWith((ref) {
          final db = AppDatabase.forTesting(NativeDatabase.memory());
          ref.onDispose(db.close);
          return db;
        }),
        photoLibraryDataSourceProvider.overrideWithValue(fakeLibrary),
        fileImportDataSourceProvider.overrideWithValue(fakeFiles),
        localPhotoStorageProvider.overrideWithValue(testStorage),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        key: ValueKey('${route}_$size'),
        container: container,
        child: MediaQuery(
          data: MediaQueryData(size: size, disableAnimations: true),
          child: const PixoraApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    container.read(appRouterProvider).go(route);
    await tester.pumpAndSettle();
    return container;
  }

  group('PhotoProcessingService unit tests', () {
    test('reports progress, deduplicates assets, and avoids fake AI counts', () async {
      final repo = PhotoImportRepositoryImpl(
        libraryDataSource: fakeLibrary,
        fileDataSource: fakeFiles,
        localStorage: testStorage,
      );
      final service = PhotoProcessingService(repository: repo);

      final input = [
        fakeLibrary.assets[0],
        fakeLibrary.assets[1],
        fakeLibrary.assets[0], // Duplicate in same batch
      ];

      final events = await service.processAssets(assets: input).toList();
      expect(events.first.stage, PhotoProcessingStage.preparing);
      expect(events.last.stage, PhotoProcessingStage.completed);
      expect(events.last.totalCount, 2);
      expect(events.last.processedCount, 2);
      expect(events.last.importedCount, 2);
      expect(events.last.recognizedPeopleCount, isNull);
      expect(events.last.facesToReviewCount, isNull);

      // Re-importing already saved asset skips duplicate cleanly
      final secondRun =
          await service.processAssets(assets: [fakeLibrary.assets[0]]).toList();
      expect(secondRun.last.importedCount, 0);
      expect(secondRun.last.skippedDuplicateCount, 1);
    });

    test('handles partial asset failure without losing valid imports', () async {
      final repo = _FailingIngestRepository(
        libraryDataSource: fakeLibrary,
        fileDataSource: fakeFiles,
        localStorage: testStorage,
        failingAssetId: 'lib_asset_1',
      );
      final service = PhotoProcessingService(repository: repo);

      final events = await service
          .processAssets(assets: fakeLibrary.assets.take(3).toList())
          .toList();

      expect(events.last.stage, PhotoProcessingStage.completed);
      expect(events.last.importedCount, 2);
      expect(events.last.failedCount, 1);
    });

    test('supports cancellation and recovers interrupted remaining batch', () async {
      final repo = PhotoImportRepositoryImpl(
        libraryDataSource: fakeLibrary,
        fileDataSource: fakeFiles,
        localStorage: testStorage,
      );
      final service = PhotoProcessingService(repository: repo);

      final collected = <PhotoImportProgress>[];
      await for (final event
          in service.processAssets(assets: fakeLibrary.assets.take(4).toList())) {
        collected.add(event);
        if (event.processedCount == 1) {
          service.requestCancel();
        }
      }

      expect(collected.last.stage, PhotoProcessingStage.cancelled);
      expect(collected.last.processedCount, 1);

      final savedProgress = await service.loadRecoverableProgress();
      final remaining = await service.loadRemainingAssets();
      expect(savedProgress, isNotNull);
      expect(remaining.length, 3);

      // Resume from saved checkpoint
      final resumed = await service
          .processAssets(assets: remaining, resumeFrom: savedProgress)
          .toList();
      expect(resumed.last.stage, PhotoProcessingStage.completed);
      expect(resumed.last.processedCount, 4);
      expect(resumed.last.importedCount, 4);
      expect(await service.loadRecoverableProgress(), isNull);
    });
  });

  group('Screens 09–13 widget & navigation tests', () {
    testWidgets('Permission denied stays on Screen 09 without false success', (
      WidgetTester tester,
    ) async {
      fakeLibrary.requestResult = PhotoPermissionState.denied;
      await pumpAtRoute(tester, AppRoutes.importPermission);

      expect(find.text('Let the memories in'), findsOneWidget);
      await tester.tap(find.text('Allow photo access'));
      await tester.pumpAndSettle();

      // Still on permission screen with denial notice
      expect(find.text('Let the memories in'), findsOneWidget);
      expect(
        find.textContaining('Photo access was not granted yet'),
        findsOneWidget,
      );
      expect(find.text('Bring your photos'), findsNothing);
    });

    testWidgets('Permanently denied / revoked permission exposes Open Settings', (
      WidgetTester tester,
    ) async {
      fakeLibrary.initialPermission = PhotoPermissionState.permanentlyDenied;
      await pumpAtRoute(tester, AppRoutes.importPermission);

      expect(find.text('Open Settings'), findsOneWidget);
      await tester.tap(find.text('Open Settings'));
      await tester.pumpAndSettle();
      expect(fakeLibrary.openedSettings, isTrue);
    });

    testWidgets('Limited photo access allows continuing with selected photos', (
      WidgetTester tester,
    ) async {
      fakeLibrary.limitedResult = PhotoPermissionState.limited;
      await pumpAtRoute(tester, AppRoutes.importPermission);

      await tester.tap(find.text('Choose selected photos'));
      await tester.pumpAndSettle();

      // Navigates to Screen 10 Import Source
      expect(find.text('Bring your photos'), findsOneWidget);
    });

    testWidgets(
      'Full flow: Permission -> Import Source -> Selection -> Processing -> Complete -> Home/People',
      (WidgetTester tester) async {
        fakeLibrary.requestResult = PhotoPermissionState.authorized;
        await pumpAtRoute(tester, AppRoutes.importPermission);

        // Screen 09 -> Screen 10
        await tester.tap(find.text('Allow photo access'));
        await tester.pumpAndSettle();
        expect(find.text('Bring your photos'), findsOneWidget);
        expect(find.text('Photo library'), findsOneWidget);
        expect(find.text('Files & folders'), findsOneWidget);
        expect(find.text('Take a photo'), findsOneWidget);

        // Screen 10 -> Screen 11
        await tester.tap(find.text('Continue with photo library'));
        await tester.pumpAndSettle();

        expect(find.text('Select photos'), findsOneWidget);
        expect(find.text('Camera roll · 6 photos'), findsOneWidget);
        expect(find.text('June 2025'), findsOneWidget);
        expect(find.text('0 photos selected'), findsOneWidget);

        // Select all & verify dynamic count
        await tester.tap(find.text('Select all'));
        await tester.pumpAndSettle();
        expect(find.text('6 photos selected'), findsOneWidget);
        expect(find.text('Import 6 photos'), findsOneWidget);

        // Deselect all & verify button disabled
        await tester.tap(find.text('Deselect all'));
        await tester.pumpAndSettle();
        expect(find.text('0 photos selected'), findsOneWidget);
        expect(find.text('Select photos to import'), findsOneWidget);

        // Select 2 specific photos
        await tester.tap(find.bySemanticsLabel('IMG_0000.jpg'));
        await tester.tap(find.bySemanticsLabel('IMG_0001.jpg'));
        await tester.pumpAndSettle();
        expect(find.text('2 photos selected'), findsOneWidget);
        expect(find.text('Import 2 photos'), findsOneWidget);

        // Screen 11 -> Screen 12 -> Screen 13
        await tester.tap(find.text('Import 2 photos'));
        await tester.pump();
        expect(find.text('A little Pixora magic'), findsOneWidget);
        expect(find.text('Finding the familiar'), findsOneWidget);

        await tester.pumpAndSettle(const Duration(seconds: 1));

        // Screen 13: Import Complete
        expect(find.text('All tucked in!'), findsOneWidget);
        expect(find.text('2'), findsOneWidget);
        expect(find.text('Photos'), findsOneWidget);
        expect(find.text('People'), findsOneWidget);
        expect(find.text('To review'), findsOneWidget);
        expect(find.text('Pending AI'), findsNWidgets(2));

        // Navigate to People
        await tester.tap(find.text('Meet my people'));
        await tester.pumpAndSettle();
        expect(find.text('Your people'), findsOneWidget);

        // Navigate to Explore my photos (Home)
        await tester.tap(find.text('Explore my photos'));
        await tester.pumpAndSettle();
        expect(
          find.text('2 photos  ·  0 people  ·  All on device'),
          findsOneWidget,
        );
      },
    );

    testWidgets('Import Source handles Files & folders picker cancellation gracefully', (
      WidgetTester tester,
    ) async {
      fakeFiles.filesToReturn = const [];
      await pumpAtRoute(tester, AppRoutes.importSource);

      await tester.tap(find.text('Files & folders'));
      await tester.pumpAndSettle();

      // Remains cleanly on Import Source with no error
      expect(find.text('Bring your photos'), findsOneWidget);
    });

    testWidgets('Screens 09–13 render without overflow on 320x568 and 430x932', (
      WidgetTester tester,
    ) async {
      for (final viewport in [const Size(320, 568), const Size(430, 932)]) {
        SharedPreferences.setMockInitialValues({
          'pixora_local_user_profile_v1': storedProfileJson,
        });
        fakeLibrary.initialPermission = PhotoPermissionState.authorized;
        await pumpAtRoute(tester, AppRoutes.importPermission, size: viewport);
        expect(find.text('Let the memories in'), findsOneWidget);

        await tester.ensureVisible(find.text('Allow photo access'));
        await tester.tap(find.text('Allow photo access'));
        await tester.pumpAndSettle();
        expect(find.text('Bring your photos'), findsOneWidget);

        await tester.ensureVisible(find.text('Continue with photo library'));
        await tester.tap(find.text('Continue with photo library'));
        await tester.pumpAndSettle();
        expect(find.text('Select photos'), findsOneWidget);

        await tester.tap(find.text('Select all'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Import 6 photos'));
        await tester.tap(find.text('Import 6 photos'));
        await tester.pumpAndSettle(const Duration(seconds: 1));

        expect(find.text('All tucked in!'), findsOneWidget);
      }
    });
  });
}
