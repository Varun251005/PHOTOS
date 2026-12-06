import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pixora/app.dart';
import 'package:pixora/core/database/app_database.dart';
import 'package:pixora/features/gallery/presentation/screens/gallery_screen.dart';
import 'package:pixora/features/gallery/presentation/screens/library_state_screens.dart';
import 'package:pixora/features/gallery/presentation/screens/photo_details_screen.dart';
import 'package:pixora/features/people/data/repositories/drift_people_repository.dart';
import 'package:pixora/features/people/presentation/people_screen.dart';
import 'package:pixora/features/people/presentation/screens/correct_person_screen.dart';
import 'package:pixora/features/people/presentation/screens/face_review_screen.dart';
import 'package:pixora/features/people/presentation/screens/merge_people_screen.dart';
import 'package:pixora/features/people/presentation/screens/name_person_screen.dart';
import 'package:pixora/features/people/presentation/screens/person_album_screen.dart';
import 'package:pixora/features/people/presentation/screens/split_complete_screen.dart';
import 'package:pixora/features/people/presentation/screens/split_people_screen.dart';
import 'package:pixora/features/people/presentation/screens/unidentified_faces_screen.dart';
import 'package:pixora/features/photo_import/presentation/providers/photo_import_providers.dart';
import 'package:pixora/features/profile/presentation/providers/profile_providers.dart';
import 'package:pixora/features/search/presentation/screens/search_results_screen.dart';
import 'package:pixora/features/search/presentation/screens/search_screen.dart';
import 'package:pixora/features/search/presentation/screens/search_suggestions_screen.dart';
import 'package:pixora/features/settings/presentation/screens/appearance_settings_screen.dart';
import 'package:pixora/features/settings/presentation/screens/privacy_settings_screen.dart';
import 'package:pixora/features/settings/presentation/screens/profile_settings_screen.dart';
import 'package:pixora/features/settings/presentation/screens/settings_screen.dart';
import 'package:pixora/features/settings/presentation/screens/storage_settings_screen.dart';
import 'package:pixora/features/settings/presentation/screens/switch_profile_screen.dart';
import 'package:pixora/routing/app_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _seedSamplePhotos(AppDatabase db) async {
  final now = DateTime.utc(2025, 6, 15, 16, 32);
  for (var i = 1; i <= 4; i++) {
    await db.into(db.importedPhotos).insert(
          ImportedPhotosCompanion.insert(
            id: 'photo_$i',
            sourceAssetId: 'asset_$i',
            sourceType: 'photoLibrary',
            displayName: i == 1 ? 'Coast weekend $i' : 'Summer memory $i',
            capturedAt: now.add(Duration(hours: i)),
            width: 3024,
            height: 4032,
            importedAt: now.add(Duration(minutes: i)),
            processingStatus: 'imported',
          ),
        );
  }
}

Future<void> _seedPeopleClusters(AppDatabase db) async {
  final now = DateTime.utc(2025, 6, 16);
  await db.into(db.people).insert(
        PeopleCompanion.insert(
          id: 'person_maya',
          displayName: const Value('Maya Patel'),
          createdAt: now,
          updatedAt: now,
        ),
      );
  await db.into(db.people).insert(
        PeopleCompanion.insert(
          id: 'person_unnamed',
          displayName: const Value(null),
          createdAt: now,
          updatedAt: now,
        ),
      );

  for (var i = 1; i <= 4; i++) {
    await db.into(db.detectedFaces).insert(
          DetectedFacesCompanion.insert(
            id: 'face_$i',
            photoId: 'photo_$i',
            bboxLeft: 0.1,
            bboxTop: 0.1,
            bboxRight: 0.5,
            bboxBottom: 0.5,
            confidence: 0.98,
            detectorVersion: 'scrfd_test',
            createdAt: now,
          ),
        );
    await db.into(db.faceRecognitionResults).insert(
          FaceRecognitionResultsCompanion.insert(
            id: 'res_$i',
            faceId: 'face_$i',
            personId: Value(i <= 2 ? 'person_maya' : 'person_unnamed'),
            matchStatus: i <= 2 ? 'confirmed' : 'pending',
            modelVersion: 'arcface_test',
            createdAt: now,
          ),
        );
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
  });

  group('DriftPeopleRepository', () {
    test('loads, renames, merges, splits, assigns, and resets SQLite people',
        () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      await _seedSamplePhotos(db);
      await _seedPeopleClusters(db);

      final repo = DriftPeopleRepository(database: db);
      var lib = await repo.loadPeopleLibrary();
      expect(lib.namedPeople.length, 1);
      expect(lib.namedPeople.first.firstName, 'Maya');
      expect(lib.unidentifiedClusters.length, 1);

      // Rename unnamed cluster
      await repo.renamePerson(personId: 'person_unnamed', newName: 'Leo Chen');
      lib = await repo.loadPeopleLibrary();
      expect(lib.namedPeople.length, 2);
      expect(lib.unidentifiedClusters.length, 0);

      // Split photo_1 out of Maya's group
      final splitId = await repo.splitPersonPhotos(
        sourcePersonId: 'person_maya',
        photoIdsToMove: {'photo_1'},
      );
      lib = await repo.loadPeopleLibrary();
      expect(lib.findById('person_maya')!.photoCount, 1);
      expect(lib.findById(splitId)!.photoCount, 1);

      // Merge split group back into Maya
      await repo.mergePeople(
        targetPersonId: 'person_maya',
        sourcePersonIds: [splitId],
      );
      lib = await repo.loadPeopleLibrary();
      expect(lib.findById('person_maya')!.photoCount, 2);
      expect(lib.findById(splitId), isNull);

      // Reset clears face groups while leaving imported photos intact
      await repo.resetAllFaceData();
      lib = await repo.loadPeopleLibrary();
      expect(lib.namedPeople, isEmpty);
      expect((await db.select(db.importedPhotos).get()).length, 4);
    });
  });

  group('Pixora screens & navigation integration', () {
    Future<AppDatabase> pumpReadyApp(
      WidgetTester tester, {
      bool seedPhotos = true,
      bool seedPeople = true,
      Size size = const Size(390, 844),
    }) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      if (seedPhotos) {
        await _seedSamplePhotos(db);
      }
      if (seedPeople) {
        await _seedPeopleClusters(db);
      }

      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
          ],
          child: MediaQuery(
            data: MediaQueryData(size: size, disableAnimations: true),
            child: const _SeededProfileHost(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return db;
    }

    testWidgets('Bottom navigation visits Home, People, Search, Settings tabs',
        (tester) async {
      await pumpReadyApp(tester);

      // Photos home (14)
      expect(find.textContaining('Good '), findsOneWidget);
      expect(find.text('Every face. Every memory.'), findsOneWidget);

      // Navigate to People tab (16)
      await tester.tap(find.text('People').last);
      await tester.pumpAndSettle();
      expect(find.byType(PeopleScreen), findsOneWidget);
      expect(find.text('Your people'), findsOneWidget);

      // Navigate to Search tab (24)
      await tester.tap(find.text('Search').last);
      await tester.pumpAndSettle();
      expect(find.byType(SearchScreen), findsOneWidget);
      expect(find.text('Find a memory'), findsOneWidget);

      // Navigate to Settings tab (27)
      await tester.tap(find.text('Settings').last);
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(find.text('A little more you.'), findsOneWidget);
    });

    testWidgets('Empty library (33) renders cleanly when 0 photos imported',
        (tester) async {
      await pumpReadyApp(tester, seedPhotos: false, seedPeople: false);
      expect(find.text('Good memories\nstart here'), findsOneWidget);
      expect(find.text('Add my first photos'), findsOneWidget);
    });

    testWidgets(
        'Gallery (15), Photo Details (20), Correct (23), People (16-22, 37-39)',
        (tester) async {
      await pumpReadyApp(tester);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(PixoraApp)),
      );
      final router = container.read(appRouterProvider);

      router.go(AppRoutes.gallery);
      await tester.pumpAndSettle();
      expect(find.byType(GalleryScreen), findsOneWidget);
      expect(find.text('All photos'), findsOneWidget);

      // Open Photo details (20)
      router.push('/photo/photo_1');
      await tester.pumpAndSettle();
      expect(find.byType(PhotoDetailsScreen), findsOneWidget);
      expect(find.text('Coast weekend 1'), findsAtLeastNWidgets(1));
      expect(find.text('Correct people in this photo'), findsOneWidget);

      // Open Correct person (23)
      await tester.tap(find.text('Correct people in this photo'));
      await tester.pumpAndSettle();
      expect(find.byType(CorrectPersonScreen), findsOneWidget);

      // People flow: Unidentified (18) -> Face review (19) -> Name person (37)
      router.push('/people/unidentified');
      await tester.pumpAndSettle();
      expect(find.byType(UnidentifiedFacesScreen), findsOneWidget);
      await tester.tap(find.text('Start reviewing'));
      await tester.pumpAndSettle();
      expect(find.byType(FaceReviewScreen), findsOneWidget);
      await tester.tap(find.text('Give this person a name'));
      await tester.pumpAndSettle();
      expect(find.byType(NamePersonScreen), findsOneWidget);

      // Person Album (17) -> Split (22) -> Split Complete (39) & Merge (21)
      router.go('/people/album/person_maya');
      await tester.pumpAndSettle();
      expect(find.byType(PersonAlbumScreen), findsOneWidget);
      expect(find.text('Merge'), findsOneWidget);
      expect(find.text('Split'), findsOneWidget);
      expect(find.text('Edit name'), findsOneWidget);

      router.push('/people/split/person_maya');
      await tester.pumpAndSettle();
      expect(find.byType(SplitPeopleScreen), findsOneWidget);

      router.push('/people/merge');
      await tester.pumpAndSettle();
      expect(find.byType(MergePeopleScreen), findsOneWidget);

      router.push(
        '/people/split-complete',
        extra: const {
          'newPersonId': 'person_unnamed',
          'sourceName': 'Maya',
          'movedCount': 2,
          'previewPaths': <String?>[],
        },
      );
      await tester.pumpAndSettle();
      expect(find.byType(SplitCompleteScreen), findsOneWidget);
      expect(find.text('A fresh little group'), findsOneWidget);
    });

    testWidgets('Search (24-26), Settings (27-32), and Error/Loading (34-36)',
        (tester) async {
      await pumpReadyApp(tester);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(PixoraApp)),
      );
      final router = container.read(appRouterProvider);

      router.push('/search/suggestions');
      await tester.pumpAndSettle();
      expect(find.byType(SearchSuggestionsScreen), findsOneWidget);

      router.push('/search/results', extra: const {'query': 'Coast'});
      await tester.pumpAndSettle();
      expect(find.byType(SearchResultsScreen), findsOneWidget);
      expect(find.text('Coast weekend 1'), findsOneWidget);
      expect(find.textContaining('1 photo'), findsOneWidget);

      router.push('/settings/profile');
      await tester.pumpAndSettle();
      expect(find.byType(ProfileSettingsScreen), findsOneWidget);
      expect(find.text('Maya Patel'), findsOneWidget);
      expect(find.textContaining('@email'), findsNothing);

      router.push('/settings/privacy');
      await tester.pumpAndSettle();
      expect(find.byType(PrivacySettingsScreen), findsOneWidget);

      router.push('/settings/appearance');
      await tester.pumpAndSettle();
      expect(find.byType(AppearanceSettingsScreen), findsOneWidget);
      await tester.tap(find.text('Easy on the eyes after sunset'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save appearance'));
      await tester.pumpAndSettle();

      router.push('/settings/storage');
      await tester.pumpAndSettle();
      expect(find.byType(StorageSettingsScreen), findsOneWidget);
      expect(find.text('Room for more'), findsOneWidget);

      router.push('/settings/switch-profile');
      await tester.pumpAndSettle();
      expect(find.byType(SwitchProfileScreen), findsOneWidget);

      router.push('/error/import');
      await tester.pumpAndSettle();
      expect(find.byType(ImportErrorScreen), findsOneWidget);

      router.push('/error/permission');
      await tester.pumpAndSettle();
      expect(find.byType(PermissionDeniedScreen), findsOneWidget);
    });

    testWidgets('No layout overflow at compact 320x568 and large 430x932',
        (tester) async {
      for (final size in [const Size(320, 568), const Size(430, 932)]) {
        await pumpReadyApp(tester, size: size);
        final container = ProviderScope.containerOf(
          tester.element(find.byType(PixoraApp)),
        );
        final router = container.read(appRouterProvider);
        for (final route in [
          AppRoutes.home,
          AppRoutes.gallery,
          '/photo/photo_1',
          AppRoutes.people,
          AppRoutes.search,
          AppRoutes.settings,
          '/settings/appearance',
          '/settings/storage',
          '/error/import',
          '/error/permission',
        ]) {
          router.go(route);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      }
    });
  });
}

class _SeededProfileHost extends ConsumerStatefulWidget {
  const _SeededProfileHost();

  @override
  ConsumerState<_SeededProfileHost> createState() => _SeededProfileHostState();
}

class _SeededProfileHostState extends ConsumerState<_SeededProfileHost> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      final repo = ref.read(profileRepositoryProvider);
      if (await repo.getProfile() == null) {
        await ref.read(profileControllerProvider.notifier).createProfile(
              displayName: 'Maya Patel',
              dateOfBirth: DateTime(1998, 6, 14),
            );
      }
      ref.read(appRouterProvider).go(AppRoutes.home);
      if (mounted) {
        setState(() => _ready = true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const MaterialApp(
        home: Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }
    return const PixoraApp();
  }
}
