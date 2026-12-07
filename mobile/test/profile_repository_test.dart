import 'package:flutter_test/flutter_test.dart';
import 'package:pixora/core/errors/app_exceptions.dart';
import 'package:pixora/core/utils/date_formatter.dart';
import 'package:pixora/features/profile/data/datasources/local_profile_datasource.dart';
import 'package:pixora/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:pixora/features/profile/domain/models/user_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('UserProfile age calculation', () {
    test('counts full years when birthday already occurred this year', () {
      final dob = DateTime(2005, 6, 14);
      final asOf = DateTime(2026, 12, 6);
      expect(UserProfile.calculateAgeFor(dob, asOf: asOf), 21);
    });

    test('counts full year on exact birthday', () {
      final dob = DateTime(2005, 12, 6);
      final asOf = DateTime(2026, 12, 6);
      expect(UserProfile.calculateAgeFor(dob, asOf: asOf), 21);
    });

    test('subtracts one year when birthday has not occurred yet', () {
      final dob = DateTime(2005, 12, 7);
      final asOf = DateTime(2026, 12, 6);
      expect(UserProfile.calculateAgeFor(dob, asOf: asOf), 20);
    });

    test('handles leap-day birthdays accurately', () {
      final dob = DateTime(2004, 2, 29);
      expect(
        UserProfile.calculateAgeFor(dob, asOf: DateTime(2026, 2, 28)),
        21,
      );
      expect(
        UserProfile.calculateAgeFor(dob, asOf: DateTime(2026, 3, 1)),
        22,
      );
    });
  });

  group('ProfileRepositoryImpl local persistence', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('rejects empty or whitespace-only display name', () async {
      final repo = ProfileRepositoryImpl(
        dataSource: SharedPreferencesProfileDataSource(),
        nowProvider: () => DateTime(2026, 12, 6),
      );

      await expectLater(
        () => repo.saveProfile(
          displayName: '   ',
          dateOfBirth: DateTime(2005, 6, 14),
        ),
        throwsA(isA<ProfileValidationException>()),
      );
    });

    test('rejects future date of birth and pre-1900 date of birth', () async {
      final repo = ProfileRepositoryImpl(
        dataSource: SharedPreferencesProfileDataSource(),
        nowProvider: () => DateTime(2026, 12, 6),
      );

      await expectLater(
        () => repo.saveProfile(
          displayName: 'Maya',
          dateOfBirth: DateTime(2026, 12, 7),
        ),
        throwsA(isA<ProfileValidationException>()),
      );

      await expectLater(
        () => repo.saveProfile(
          displayName: 'Maya',
          dateOfBirth: DateTime(1899, 12, 31),
        ),
        throwsA(isA<ProfileValidationException>()),
      );
    });

    test('saves trimmed profile and retrieves it across simulated restart', () async {
      final repoBeforeRestart = ProfileRepositoryImpl(
        dataSource: SharedPreferencesProfileDataSource(),
        nowProvider: () => DateTime(2026, 12, 6, 19, 30),
      );

      final saved = await repoBeforeRestart.saveProfile(
        displayName: '  Maya Patel  ',
        dateOfBirth: DateTime(2005, 6, 14),
      );

      expect(saved.id, startsWith('prof_'));
      expect(saved.displayName, 'Maya Patel');
      expect(saved.dateOfBirth, DateTime(2005, 6, 14));
      expect(saved.calculateAge(asOf: DateTime(2026, 12, 6)), 21);

      // Simulate fresh repository instance after app restart.
      final repoAfterRestart = ProfileRepositoryImpl(
        dataSource: SharedPreferencesProfileDataSource(),
      );
      final loaded = await repoAfterRestart.getProfile();

      expect(loaded, isNotNull);
      expect(loaded!.id, saved.id);
      expect(loaded.displayName, 'Maya Patel');
      expect(loaded.dateOfBirth, DateTime(2005, 6, 14));
      expect(loaded.createdAt, saved.createdAt);
    });

    test('surfaces ProfileStorageException when stored JSON is corrupted', () async {
      SharedPreferences.setMockInitialValues({
        SharedPreferencesProfileDataSource.storageKey: '{not-valid-json',
      });
      final repo = ProfileRepositoryImpl(
        dataSource: SharedPreferencesProfileDataSource(),
      );

      await expectLater(
        repo.getProfile,
        throwsA(isA<ProfileStorageException>()),
      );
    });
  });

  test('DateFormatter formats readable and ISO date-only strings', () {
    final date = DateTime(2005, 6, 4);
    expect(DateFormatter.formatReadableDate(date), 'June 4, 2005');
    expect(DateFormatter.toIsoDateOnly(date), '2005-06-04');
    expect(DateFormatter.parseIsoDateOnly('2005-06-04'), date);
  });
}
