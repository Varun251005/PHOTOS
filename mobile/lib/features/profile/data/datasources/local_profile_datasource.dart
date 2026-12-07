import 'dart:convert';

import 'package:pixora/core/errors/app_exceptions.dart';
import 'package:pixora/features/profile/domain/models/user_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Local storage interface for persisting the device-only user profile.
abstract interface class LocalProfileDataSource {
  Future<UserProfile?> readProfile();
  Future<void> writeProfile(UserProfile profile);
  Future<void> deleteProfile();
}

/// SharedPreferences-backed implementation of [LocalProfileDataSource].
class SharedPreferencesProfileDataSource implements LocalProfileDataSource {
  SharedPreferencesProfileDataSource({
    Future<SharedPreferences> Function()? preferencesProvider,
  }) : _preferencesProvider =
            preferencesProvider ?? SharedPreferences.getInstance;

  static const String storageKey = 'pixora_local_user_profile_v1';

  final Future<SharedPreferences> Function() _preferencesProvider;

  @override
  Future<UserProfile?> readProfile() async {
    try {
      final prefs = await _preferencesProvider();
      final raw = prefs.getString(storageKey);
      if (raw == null || raw.isEmpty) {
        return null;
      }
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Stored profile JSON is not an object.');
      }
      return UserProfile.fromJson(decoded);
    } catch (error) {
      throw ProfileStorageException(
        'Could not load your saved local profile: $error',
      );
    }
  }

  @override
  Future<void> writeProfile(UserProfile profile) async {
    try {
      final prefs = await _preferencesProvider();
      final encoded = jsonEncode(profile.toJson());
      final saved = await prefs.setString(storageKey, encoded);
      if (!saved) {
        throw const ProfileStorageException(
          'Device storage declined saving your profile.',
        );
      }
    } catch (error) {
      if (error is ProfileStorageException) rethrow;
      throw ProfileStorageException(
        'Could not save your local profile: $error',
      );
    }
  }

  @override
  Future<void> deleteProfile() async {
    try {
      final prefs = await _preferencesProvider();
      await prefs.remove(storageKey);
    } catch (error) {
      throw ProfileStorageException(
        'Could not clear your local profile: $error',
      );
    }
  }
}
