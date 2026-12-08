import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/core/database/app_database.dart';
import 'package:pixora/core/theme/app_theme.dart';
import 'package:pixora/features/gallery/presentation/home_screen.dart';
import 'package:pixora/features/gallery/presentation/screens/album_photo_viewer_screen.dart';
import 'package:pixora/features/photo_import/domain/entities/imported_photo.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_asset.dart';
import 'package:pixora/features/photo_import/presentation/providers/photo_import_providers.dart';
import 'package:pixora/features/profile/domain/models/user_profile.dart';
import 'package:pixora/features/profile/presentation/providers/profile_providers.dart';
import 'package:pixora/features/search/presentation/screens/search_results_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _confirmRemoveFromPixora(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Delete photo'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Remove from Pixora'));
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 50)),
  );
  await tester.pumpAndSettle();
}

Future<void> _seedPhotoRow(
  AppDatabase db, {
  required String id,
  required String name,
  required DateTime importedAt,
  required DateTime capturedAt,
  String? filePath,
}) async {
  await db.into(db.importedPhotos).insert(
        ImportedPhotosCompanion.insert(
          id: id,
          sourceAssetId: 'asset_$id',
          sourceType: PhotoImportSourceType.filesAndFolders.name,
          displayName: name,
          capturedAt: capturedAt,
          width: 800,
          height: 600,
          thumbnailPath: const Value(''),
          sourceReference: Value(filePath ?? '/tmp/$id.jpg'),
          importedAt: importedAt,
          processingStatus: PhotoProcessingStatus.imported.name,
        ),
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
            originalImageLoaderOverride:
                args.originalImageLoaderOverride ?? (_) async => null,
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

      final tmpDir = Directory.systemTemp.createTempSync('pixora_recent_');
      addTearDown(() => tmpDir.deleteSync(recursive: true));
      final origFile = File('${tmpDir.path}/recent_2.jpg')
        ..writeAsBytesSync(const [1, 2, 3, 4]);

      final base = DateTime.utc(2026, 6, 10);
      await _seedPhotoRow(
        db,
        id: 'p1',
        name: 'oldest_excluded.jpg',
        importedAt: base.add(const Duration(hours: 1)),
        capturedAt: base.add(const Duration(hours: 1)),
      );
      await _seedPhotoRow(
        db,
        id: 'p2',
        name: 'recent_3.jpg',
        importedAt: base.add(const Duration(hours: 2)),
        capturedAt: base.add(const Duration(hours: 2)),
      );
      await _seedPhotoRow(
        db,
        id: 'p3',
        name: 'recent_2.jpg',
        importedAt: base.add(const Duration(hours: 3)),
        capturedAt: base.add(const Duration(hours: 3)),
        filePath: origFile.path,
      );
      await _seedPhotoRow(
        db,
        id: 'p4',
        name: 'recent_1.jpg',
        importedAt: base.add(const Duration(hours: 4)),
        capturedAt: base.add(const Duration(hours: 4)),
      );

      final router = _buildTestRouter(initialLocation: '/home');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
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
          child: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: MaterialApp.router(
              theme: AppTheme.lightTheme,
              routerConfig: router,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final recentTile = find.text('recent_2.jpg');
      await tester.ensureVisible(recentTile);
      await tester.tap(recentTile);
      await tester.pumpAndSettle();

      expect(find.byType(AlbumPhotoViewerScreen), findsOneWidget);
      expect(find.text('2 / 3'), findsOneWidget);
      expect(find.text('Recently added'), findsOneWidget);
      expect(find.text('recent_2.jpg'), findsOneWidget);

      await tester.tap(find.byTooltip('Next photo'));
      await tester.pumpAndSettle();
      expect(find.text('3 / 3'), findsOneWidget);
      expect(find.text('recent_3.jpg'), findsOneWidget);

      await tester.tap(find.byTooltip('Previous photo'));
      await tester.pumpAndSettle();
      expect(find.text('recent_2.jpg'), findsOneWidget);

      await tester.tap(find.byTooltip('Add to favorites'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Remove favorite'), findsOneWidget);

      await _confirmRemoveFromPixora(tester);

      expect(find.text('2 / 2'), findsOneWidget);
      expect(origFile.existsSync(), isTrue);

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
      await _seedPhotoRow(
        db,
        id: 's1',
        name: 'beach_sunrise.jpg',
        importedAt: june.add(const Duration(hours: 2)),
        capturedAt: june.add(const Duration(hours: 2)),
      );
      await _seedPhotoRow(
        db,
        id: 's2',
        name: 'beach_sunset.jpg',
        importedAt: june.add(const Duration(hours: 1)),
        capturedAt: june.add(const Duration(hours: 1)),
      );
      await _seedPhotoRow(
        db,
        id: 'other',
        name: 'mountain_hike.jpg',
        importedAt: june.add(const Duration(hours: 3)),
        capturedAt: june.add(const Duration(hours: 3)),
      );

      final router = _buildTestRouter(initialLocation: '/search');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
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
          child: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: MaterialApp.router(
              theme: AppTheme.lightTheme,
              routerConfig: router,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('2 photos · June 15, 2026'), findsOneWidget);
      expect(find.text('"beach" ×'), findsOneWidget);
      expect(find.text('June 2026 ×'), findsOneWidget);

      await tester.tap(find.text('beach_sunset.jpg'));
      await tester.pumpAndSettle();

      expect(find.byType(AlbumPhotoViewerScreen), findsOneWidget);
      expect(find.text('2 / 2'), findsOneWidget);
      expect(find.text('beach_sunset.jpg'), findsOneWidget);

      await tester.tap(find.byTooltip('Previous photo'));
      await tester.pumpAndSettle();
      expect(find.text('1 / 2'), findsOneWidget);
      expect(find.text('beach_sunrise.jpg'), findsOneWidget);

      await tester.tap(find.byTooltip('Add to favorites'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Close viewer'));
      await tester.pumpAndSettle();

      expect(find.byType(SearchResultsScreen), findsOneWidget);
      expect(find.text('"beach" ×'), findsOneWidget);
      expect(find.text('June 2026 ×'), findsOneWidget);
      expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);

      await tester.tap(find.text('beach_sunrise.jpg'));
      await tester.pumpAndSettle();

      await _confirmRemoveFromPixora(tester);
      expect(find.text('1 / 1'), findsOneWidget);

      await _confirmRemoveFromPixora(tester);

      expect(find.byType(SearchResultsScreen), findsOneWidget);
      expect(find.text('No matching memories yet'), findsOneWidget);
      expect(find.text('"beach" ×'), findsOneWidget);
    });

    testWidgets(
        'standalone viewer shows source-specific empty state when final photo is deleted without back stack',
        (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      final now = DateTime.utc(2026, 6, 15);
      await _seedPhotoRow(
        db,
        id: 'solo',
        name: 'solo.jpg',
        importedAt: now,
        capturedAt: now,
      );
      final photo = ImportedPhoto(
        id: 'solo',
        sourceAssetId: 'asset_solo',
        sourceType: PhotoImportSourceType.filesAndFolders,
        displayName: 'solo.jpg',
        capturedAt: now,
        width: 800,
        height: 600,
        thumbnailPath: '',
        sourceReference: '/tmp/solo.jpg',
        isLimitedAccess: false,
        importedAt: now,
        processingStatus: PhotoProcessingStatus.imported,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: AlbumPhotoViewerScreen(
              photos: [photo],
              initialIndex: 0,
              source: PhotoViewerSource.recentlyAdded,
              albumTitle: 'Recently added',
              originalImageLoaderOverride: (_) async => null,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await _confirmRemoveFromPixora(tester);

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
