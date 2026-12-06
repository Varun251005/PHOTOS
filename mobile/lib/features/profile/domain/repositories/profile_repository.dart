import 'package:pixora/features/profile/domain/models/user_profile.dart';

/// Abstraction for managing the local user profile on the device.
abstract interface class ProfileRepository {
  /// Returns the saved local profile, or `null` when none exists yet.
  Future<UserProfile?> getProfile();

  /// Validates, creates, and persists a new local user profile.
  Future<UserProfile> saveProfile({
    required String displayName,
    required DateTime dateOfBirth,
  });

  /// Deletes the saved local profile from device storage.
  Future<void> clearProfile();
}
