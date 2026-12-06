import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pixora/app.dart';
import 'package:pixora/core/constants/app_constants.dart';
import 'package:pixora/core/database/app_database.dart';
import 'package:pixora/features/photo_import/presentation/providers/photo_import_providers.dart';
import 'package:pixora/features/profile/data/datasources/local_profile_datasource.dart';
import 'package:pixora/features/profile/domain/models/user_profile.dart';
import 'package:pixora/features/profile/presentation/providers/profile_providers.dart';
import 'package:pixora/routing/app_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FailingProfileDataSource implements LocalProfileDataSource {
  @override
  Future<void> deleteProfile() async {}

  @override
  Future<UserProfile?> readProfile() async {
    throw Exception('Disk read failed');
  }

  @override
  Future<void> writeProfile(UserProfile profile) async {}
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> pumpPixoraApp(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    bool disableAnimations = true,
    Key? scopeKey,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        key: scopeKey,
        overrides: [
          appDatabaseProvider.overrideWith((ref) {
            final db = AppDatabase.forTesting(NativeDatabase.memory());
            ref.onDispose(db.close);
            return db;
          }),
        ],
        child: MediaQuery(
          data: MediaQueryData(
            size: size,
            disableAnimations: disableAnimations,
          ),
          child: const PixoraApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> selectValidDobViaPicker(WidgetTester tester) async {
    await tester.tap(find.text('Select your date of birth'));
    await tester.pumpAndSettle();
    expect(find.text('OK'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'First-launch flow: Splash -> Onboarding -> Welcome -> Profile -> Personalized -> Home',
    (WidgetTester tester) async {
      await pumpPixoraApp(tester);

      // Screen 1: Splash
      expect(find.text(AppConstants.wordmark), findsOneWidget);
      expect(find.text(AppConstants.splashAction), findsOneWidget);

      await tester.tap(find.text(AppConstants.splashAction));
      await tester.pumpAndSettle();

      // Screens 2-4: Onboarding
      expect(find.text('01 / YOUR MEMORIES'), findsOneWidget);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(find.text('02 / YOUR PEOPLE'), findsOneWidget);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(find.text('03 / YOUR PRIVACY'), findsOneWidget);
      await tester.tap(find.text("Let's get started"));
      await tester.pumpAndSettle();

      // Screen 05: Welcome to Pixora
      expect(find.text('Welcome to Pixora'), findsOneWidget);
      expect(find.text('Create your profile'), findsOneWidget);
      expect(find.text('I already have an account'), findsNothing);
      expect(find.text('Your memories stay yours. Always.'), findsOneWidget);

      await tester.tap(find.text('Create your profile'));
      await tester.pumpAndSettle();

      // Screen 06: Create Your Profile
      expect(find.text("Let's get to know you."), findsOneWidget);
      expect(find.text('Create your personal space in Pixora.'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '  Maya  ');
      await selectValidDobViaPicker(tester);

      // Calculated age is shown dynamically (default picker initialDate is 21 years ago)
      expect(find.text('You are 21 years old.'), findsOneWidget);

      await tester.tap(find.text('Create profile'));
      await tester.pumpAndSettle();

      // Screen 07: Personalized Animated Welcome
      expect(find.text('Hello, Maya!'), findsOneWidget);
      expect(find.text('Welcome to Pixora ✨'), findsOneWidget);
      expect(find.text('Every face. Every memory. Organized.'), findsOneWidget);
      expect(find.text('Your personal photo library is ready.'), findsOneWidget);

      await tester.tap(find.text('Enter Pixora'));
      await tester.pumpAndSettle();

      // Screen 09: Photo Permission
      expect(find.text('A home for your photos'), findsOneWidget);
      expect(find.text('Let the memories in'), findsOneWidget);
      expect(find.text('Allow photo access'), findsOneWidget);
    },
  );

  testWidgets('Profile creation validates empty name and missing date of birth', (
    WidgetTester tester,
  ) async {
    await pumpPixoraApp(tester);

    await tester.tap(find.text(AppConstants.splashAction));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Let's get started"));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create your profile'));
    await tester.pumpAndSettle();

    // Submit with empty name and no date of birth
    await tester.tap(find.text('Create profile'));
    await tester.pumpAndSettle();

    expect(find.text('Please enter your name.'), findsOneWidget);
    expect(find.text('Please select your date of birth.'), findsOneWidget);

    // Whitespace-only name also fails validation
    await tester.enterText(find.byType(TextField), '   ');
    await tester.tap(find.text('Create profile'));
    await tester.pumpAndSettle();

    expect(find.text('Please enter your name.'), findsOneWidget);
  });

  testWidgets('Returning user routes directly from Splash to Home', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      SharedPreferencesProfileDataSource.storageKey:
          '{"id":"prof_1","displayName":"Leo","dateOfBirth":"2001-04-12","createdAt":"2026-12-01T10:00:00.000Z"}',
    });

    await pumpPixoraApp(tester);

    expect(find.text('Your photos'), findsOneWidget);
    expect(find.text('Good memories\nstart here'), findsOneWidget);
    expect(find.text('Meet Pixora'), findsNothing);
  });

  testWidgets('Direct navigation to /home without profile redirects to Welcome', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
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
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const PixoraApp(),
      ),
    );
    await tester.pumpAndSettle();

    container.read(appRouterProvider).go(AppRoutes.home);
    await tester.pumpAndSettle();

    expect(find.text('Welcome to Pixora'), findsOneWidget);
    expect(find.text('Create your profile'), findsOneWidget);
  });

  testWidgets('Splash surfaces recoverable error when profile loading fails', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localProfileDataSourceProvider.overrideWithValue(
            _FailingProfileDataSource(),
          ),
        ],
        child: const PixoraApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Could not load your local profile.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('Personalized welcome animation runs cleanly when animations enabled', (
    WidgetTester tester,
  ) async {
    await pumpPixoraApp(tester, disableAnimations: false);

    await tester.tap(find.text(AppConstants.splashAction));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Let's get started"));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create your profile'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Sofia');
    await selectValidDobViaPicker(tester);
    await tester.tap(find.text('Create profile'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 2200));
    await tester.pumpAndSettle();

    expect(find.text('Hello, Sofia!'), findsOneWidget);
    expect(find.text('Welcome to Pixora ✨'), findsOneWidget);
    expect(find.text('Enter Pixora'), findsOneWidget);
  });

  testWidgets('Screens 05, 06, 07 render without overflow on 320x568 and 430x932', (
    WidgetTester tester,
  ) async {
    for (final viewport in [const Size(320, 568), const Size(430, 932)]) {
      SharedPreferences.setMockInitialValues({});
      await pumpPixoraApp(
        tester,
        size: viewport,
        scopeKey: ValueKey(viewport),
      );

      await tester.tap(find.text(AppConstants.splashAction));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Let's get started"));
      await tester.pumpAndSettle();

      expect(find.text('Welcome to Pixora'), findsOneWidget);
      await tester.tap(find.text('Create your profile'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Aria');
      await selectValidDobViaPicker(tester);
      await tester.tap(find.text('Create profile'));
      await tester.pumpAndSettle();

      expect(find.text('Hello, Aria!'), findsOneWidget);
    }
  });
}
