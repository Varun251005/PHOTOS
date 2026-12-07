import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/core/database/app_database.dart';
import 'package:pixora/core/theme/app_theme.dart';
import 'package:pixora/features/gallery/data/services/photo_deletion_service.dart';
import 'package:pixora/features/gallery/presentation/home_screen.dart';
import 'package:pixora/features/gallery/presentation/screens/album_photo_viewer_screen.dart';
import 'package:pixora/features/photo_import/data/datasources/photo_library_datasource.dart';
import 'package:pixora/features/photo_import/domain/entities/imported_photo.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_asset.dart';
import 'package:pixora/features/photo_import/domain/repositories/photo_import_repository.dart';
import 'package:pixora/features/photo_import/presentation/providers/photo_import_providers.dart';
import 'package:pixora/features/profile/domain/models/user_profile.dart';
import 'package:pixora/features/profile/presentation/providers/profile_providers.dart';
import 'package:pixora/features/search/presentation/screens/search_results_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TrackingPhotoImportRepo extends Fake implements PhotoImportRepository {
  _TrackingPhotoImportRepo({
    required this.photos,
  });

  final List<ImportedPhoto> photos;
  int deleteOriginalCalls = 0;

  @override
  Future<List<ImportedPhoto>> getImportedPhotos() async =>
      List<ImportedPhoto>.from(photos);

  @override
  Future<int> deleteImportedPhotosFromPixora(List<String> photoIds) async {
    final removeSet = photoIds.toSet();
    final before = photos.length;
    photos.removeWhere((p) => removeSet.contains(p.id));
    return before - photos.length;
  }

  @override
  Future<DeviceAssetDeleteResult> deleteOriginalLibraryAssets(
    List<String> assetIds,
  ) async {
    deleteOriginalCalls++;
    return const DeviceAssetDeleteResult(
      deletedIds: {},
      missingIds: {},
      failedIds: {},
      outcome: DeviceAssetDeleteOutcome.cancelled,
    );
  }
}

ImportedPhoto _makePhoto({
  required String id,
  required String name,
  required DateTime importedAt,
  required DateTime capturedAt,
  String? filePath,
}) {
  return ImportedPhoto(
    id: id,
    sourceAssetId: 'asset_$id',
    sourceType: PhotoImportSourceType.filesAndFolders,
    displayName: name,
    capturedAt: capturedAt,
    width: 800,
    height: 600,
    thumbnailPath: '',
    sourceReference: filePath ?? '/tmp/$id.jpg',
    isLimitedAccess: false,
    importedAt: importedAt,
    processingStatus: PhotoProcessingStatus.imported,
  );
}

GoRouter _buildTestRouter({
  required String initialLocation,
}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: '/home',
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: '/search',
        builder: (context, state) => const SearchResultsScreen(
          initialQuery: 'beach',
          monthYear: 'June 2026',
        ),
      ),
      GoRoute(
        path: '/viewer',
        builder: (context, state) {
          final args = state.extra as AlbumPhotoViewerArgs;
          return AlbumPhotoViewerScreen(
            photos: args.photos,
            initialIndex: args.initialIndex,
            source: args.source,
            personId: args.personId,
            albumTitle: args.albumTitle,
            searchParams: args.searchParams,
            originalImageLoaderOverride: args.originalImageLoaderOverride,
          );
        },
      ),
      GoRoute(
        path: '/people/album/:id/viewer',
        builder: (context, state) {
          final args = state.extra as AlbumPhotoViewerArgs;
          return AlbumPhotoViewerScreen(
            photos: args.photos,
            initialIndex: args.initialIndex,
            source: args.source,
            personId: args.personId,
            albumTitle: args.albumTitle,
            searchParams: args.searchParams,
            originalImageLoaderOverride: args.originalImageLoaderOverride,
          );
        },
      ),
    ],
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Shared Viewer — Recently Added', () {
    testWidgets(
        'opens selected Recently Added photo, swipes newest-to-oldest, toggles favorite, and deletes without touching device original',
        (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      final tmpDir = await Directory.systemTemp.createTemp('pixora_recent_');
      addTearDown(() => tmpDir.delete(recursive: true));
      final origFile = File('${tmpDir.path}/recent_2.jpg')
        ..writeAsBytesSync(const [1, 2, 3, 4]);

      final base = DateTime.utc(2026, 6, 10);
      final photos = [
        _makePhoto(
          id: 'p1',
          name: 'oldest_excluded.jpg',
          importedAt: base.add(const Duration(hours: 1)),
          capturedAt: base.add(const Duration(hours: 1)),
        ),
        _makePhoto(
          id: 'p2',
          name: 'recent_3.jpg',
          importedAt: base.add(const Duration(hours: 2)),
          capturedAt: base.add(const Duration(hours: 2)),
        ),
        _makePhoto(
          id: 'p3',
          name: 'recent_2.jpg',
          importedAt: base.add(const Duration(hours: 3)),
          capturedAt: base.add(const Duration(hours: 3)),
          filePath: origFile.path,
        ),
        _makePhoto(
          id: 'p4',
          name: 'recent_1.jpg',
          importedAt: base.add(const Duration(hours: 4)),
          capturedAt: base.add(const Duration(hours: 4)),
        ),
      ];

      final repo = _TrackingPhotoImportRepo(photos: photos);
      final router = _buildTestRouter(initialLocation: '/home');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            photoImportRepositoryProvider.overrideWithValue(repo),
            profileControllerProvider.overrideWith(
              () => _FixedProfileController(
                UserProfile(
                  id: 'u1',
                  displayName: 'Alex',
                  dateOfBirth: DateTime(1998, 1, 1),
                  createdAt: base,
                ),
              ),
            ),
          ],
          child: MaterialApp.router(
            theme: AppTheme.lightTheme,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // HomeScreen Recently Added shows newest 3: recent_1, recent_2, recent_3.
      // Tap the 2nd item (recent_2.jpg -> index 1 of 3).
      final recentTile = find.text('recent_2.jpg');
      await tester.ensureVisible(recentTile);
      await tester.tap(recentTile);
      await tester.pumpAndSettle();

      expect(find.byType(AlbumPhotoViewerScreen), findsOneWidget);
      expect(find.text('2 / 3'), findsOneWidget);
      expect(find.text('Recently added'), findsOneWidget);
      expect(find.text('recent_2.jpg'), findsOneWidget);

      // Swipe right-to-left -> next (older in newest-to-oldest order: recent_3.jpg)
      await tester.tap(find.byTooltip('Next photo'));
      await tester.pumpAndSettle();
      expect(find.text('3 / 3'), findsOneWidget);
      expect(find.text('recent_3.jpg'), findsOneWidget);

      // Go back to recent_2.jpg and toggle favorite
      await tester.tap(find.byTooltip('Previous photo'));
      await tester.pumpAndSettle();
      expect(find.text('recent_2.jpg'), findsOneWidget);

      await tester.tap(find.byTooltip('Add to favorites'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Remove favorite'), findsOneWidget);

      // Delete recent_2.jpg from Pixora only
      await tester.tap(find.byTooltip('Delete photo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove from Pixora'));
      await tester.pumpAndSettle();

      // Viewer updates from 3 -> 2 items and device original file stays intact
      expect(find.text('2 / 2'), findsOneWidget);
      expect(repo.deleteOriginalCalls, 0);
      expect(origFile.existsSync(), isTrue);

      // Toggle favorite on remaining photo and close viewer -> HomeScreen refreshes
      await tester.tap(find.byTooltip('Add to favorites'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Close viewer'));
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);
      expect(find.text('recent_2.jpg'), findsNothing);
    });
  });

  group('Shared Viewer — Search & Safe Empty Handling', () {
    testWidgets(
        'opens Search result scoped to filtered list, preserves query/filters after close, and handles final-photo deletion',
        (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      final june = DateTime.utc(2026, 6, 15);
      final photos = [
        _makePhoto(
          id: 's1',
          name: 'beach_sunrise.jpg',
          importedAt: june.add(const Duration(hours: 2)),
          capturedAt: june.add(const Duration(hours: 2)),
        ),
        _makePhoto(
          id: 's2',
          name: 'beach_sunset.jpg',
          importedAt: june.add(const Duration(hours: 1)),
          capturedAt: june.add(const Duration(hours: 1)),
        ),
        _makePhoto(
          id: 'other',
          name: 'mountain_hike.jpg',
          importedAt: june.add(const Duration(hours: 3)),
          capturedAt: june.add(const Duration(hours: 3)),
        ),
      ];

      final repo = _TrackingPhotoImportRepo(photos: photos);
      final router = _buildTestRouter(initialLocation: '/search');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            photoImportRepositoryProvider.overrideWithValue(repo),
            profileControllerProvider.overrideWith(
              () => _FixedProfileController(
                UserProfile(
                  id: 'u1',
                  displayName: 'Alex',
                  dateOfBirth: DateTime(1998, 1, 1),
                  createdAt: june,
                ),
              ),
            ),
          ],
          child: MaterialApp.router(
            theme: AppTheme.lightTheme,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('2 photos · June 15, 2026'), findsOneWidget);
      expect(find.text('"beach" ×'), findsOneWidget);
      expect(find.text('June 2026 ×'), findsOneWidget);

      // Tap 2nd filtered result (beach_sunset.jpg)
      await tester.tap(find.text('beach_sunset.jpg'));
      await tester.pumpAndSettle();

      expect(find.byType(AlbumPhotoViewerScreen), findsOneWidget);
      expect(find.text('2 / 2'), findsOneWidget);
      expect(find.text('beach_sunset.jpg'), findsOneWidget);

      // Previous stays inside filtered results (never shows mountain_hike.jpg)
      await tester.tap(find.byTooltip('Previous photo'));
      await tester.pumpAndSettle();
      expect(find.text('1 / 2'), findsOneWidget);
      expect(find.text('beach_sunrise.jpg'), findsOneWidget);

      // Toggle favorite and close -> query & filters remain intact, heart reflects
      await tester.tap(find.byTooltip('Add to favorites'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Close viewer'));
      await tester.pumpAndSettle();

      expect(find.byType(SearchResultsScreen), findsOneWidget);
      expect(find.text('"beach" ×'), findsOneWidget);
      expect(find.text('June 2026 ×'), findsOneWidget);
      expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);

      // Re-open viewer and delete both filtered photos -> safe pop back to Search
      await tester.tap(find.text('beach_sunrise.jpg'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Delete photo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove from Pixora'));
      await tester.pumpAndSettle();
      expect(find.text('1 / 1'), findsOneWidget);

      // Delete final filtered photo -> safely pops back to SearchResultsScreen
      await tester.tap(find.byTooltip('Delete photo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove from Pixora'));
      await tester.pumpAndSettle();

      expect(find.byType(SearchResultsScreen), findsOneWidget);
      expect(find.text('No matching memories yet'), findsOneWidget);
      expect(find.text('"beach" ×'), findsOneWidget);
      expect(repo.deleteOriginalCalls, 0);
    });

    testWidgets(
        'standalone viewer shows source-specific empty state when final photo is deleted without back stack',
        (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      final now = DateTime.utc(2026, 6, 15);
      final photo = _makePhoto(
        id: 'solo',
        name: 'solo.jpg',
        importedAt: now,
        capturedAt: now,
      );
      final repo = _TrackingPhotoImportRepo(photos: [photo]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            photoImportRepositoryProvider.overrideWithValue(repo),
            photoDeletionServiceProvider.overrideWith(
              (ref) => PhotoDeletionService(repository: repo),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: AlbumPhotoViewerScreen(
              photos: [photo],
              initialIndex: 0,
              source: PhotoViewerSource.recentlyAdded,
              albumTitle: 'Recently added',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Delete photo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove from Pixora'));
      await tester.pumpAndSettle();

      expect(find.text('No recently added photos remaining'), findsOneWidget);
      expect(find.text('Back to Home'), findsOneWidget);
    });
  });
}

class _FixedProfileController extends ProfileController {
  _FixedProfileController(this._profile);
  final UserProfile _profile;

  @override
  Future<UserProfile?> build() async => _profile;
}
