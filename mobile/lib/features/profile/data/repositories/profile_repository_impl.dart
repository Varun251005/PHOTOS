import 'dart:math';

import 'package:pixora/core/errors/app_exceptions.dart';
import 'package:pixora/features/profile/data/datasources/local_profile_datasource.dart';
import 'package:pixora/features/profile/domain/models/user_profile.dart';
import 'package:pixora/features/profile/domain/repositories/profile_repository.dart';

/// Local-first implementation of [ProfileRepository].
class ProfileRepositoryImpl implements ProfileRepository {
  ProfileRepositoryImpl({
    required this._dataSource,
    DateTime Function()? nowProvider,
  }) : _nowProvider = nowProvider ?? DateTime.now;

  final LocalProfileDataSource _dataSource;
  final DateTime Function() _nowProvider;
  final Random _random = Random();

  @override
  Future<UserProfile?> getProfile() {
    return _dataSource.readProfile();
  }

  @override
  Future<UserProfile> saveProfile({
    required String displayName,
    required DateTime dateOfBirth,
  }) async {
    final trimmedName = displayName.trim();
    if (trimmedName.isEmpty) {
      throw const ProfileValidationException('Please enter your name.');
    }

    final now = _nowProvider();
    if (UserProfile.isFutureDate(dateOfBirth, asOf: now)) {
      throw const ProfileValidationException(
        'Date of birth cannot be in the future.',
      );
    }
    if (dateOfBirth.year < 1900) {
      throw const ProfileValidationException(
        'Please select a valid date of birth.',
      );
    }

    final profile = UserProfile(
      id: _generateLocalId(now),
      displayName: trimmedName,
      dateOfBirth: dateOfBirth,
      createdAt: now.toUtc(),
    );

    await _dataSource.writeProfile(profile);
    return profile;
  }

  @override
  Future<void> clearProfile() {
    return _dataSource.deleteProfile();
  }

  String _generateLocalId(DateTime now) {
    final suffix = _random.nextInt(0xFFFFFF).toRadixString(16).padLeft(6, '0');
    return 'prof_${now.microsecondsSinceEpoch}_$suffix';
  }
}
