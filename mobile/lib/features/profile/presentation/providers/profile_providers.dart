import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixora/core/errors/app_exceptions.dart';
import 'package:pixora/features/profile/data/datasources/local_profile_datasource.dart';
import 'package:pixora/features/profile/data/datasources/local_profiles_store.dart';
import 'package:pixora/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:pixora/features/profile/domain/models/user_profile.dart';
import 'package:pixora/features/profile/domain/repositories/profile_repository.dart';

/// Provides the local profile data source.
final localProfileDataSourceProvider = Provider<LocalProfileDataSource>((ref) {
  return SharedPreferencesProfileDataSource();
});

/// Provides storage for multiple local profiles on the same device.
final localProfilesStoreProvider = Provider<LocalProfilesStore>((ref) {
  return LocalProfilesStore();
});

/// Provides the local profile repository.
final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  final dataSource = ref.watch(localProfileDataSourceProvider);
  return ProfileRepositoryImpl(dataSource: dataSource);
});

/// Manages loading, saving, editing, and switching local [UserProfile]s.
class ProfileController extends AsyncNotifier<UserProfile?> {
  @override
  Future<UserProfile?> build() {
    return ref.watch(profileRepositoryProvider).getProfile();
  }

  /// Reloads the stored local profile, surfacing any storage error safely.
  Future<void> reload() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(profileRepositoryProvider).getProfile(),
    );
  }

  /// Saves a newly created local profile and updates controller state.
  Future<UserProfile> createProfile({
    required String displayName,
    required DateTime dateOfBirth,
  }) async {
    final saved = await ref.read(profileRepositoryProvider).saveProfile(
          displayName: displayName,
          dateOfBirth: dateOfBirth,
        );
    await ref.read(localProfilesStoreProvider).upsertProfile(saved);
    state = AsyncData(saved);
    return saved;
  }

  /// Updates an existing local profile's display name, DOB, or avatar path.
  Future<UserProfile> updateCurrentProfile({
    required String displayName,
    required DateTime dateOfBirth,
    String? avatarPath,
    bool clearAvatarPath = false,
  }) async {
    final current = state.value;
    if (current == null) {
      return createProfile(displayName: displayName, dateOfBirth: dateOfBirth);
    }

    final trimmedName = displayName.trim();
    if (trimmedName.isEmpty) {
      throw const ProfileValidationException('Please enter your name.');
    }
    if (UserProfile.isFutureDate(dateOfBirth)) {
      throw const ProfileValidationException(
        'Date of birth cannot be in the future.',
      );
    }
    if (dateOfBirth.year < 1900) {
      throw const ProfileValidationException(
        'Please select a valid date of birth.',
      );
    }

    final updated = current.copyWith(
      displayName: trimmedName,
      dateOfBirth: dateOfBirth,
      avatarPath: avatarPath,
      clearAvatarPath: clearAvatarPath,
    );
    await ref.read(localProfileDataSourceProvider).writeProfile(updated);
    await ref.read(localProfilesStoreProvider).upsertProfile(updated);
    state = AsyncData(updated);
    return updated;
  }

  /// Switches the active device profile without affecting local photo files.
  Future<void> switchProfile(UserProfile target) async {
    await ref.read(localProfileDataSourceProvider).writeProfile(target);
    await ref.read(localProfilesStoreProvider).upsertProfile(target);
    state = AsyncData(target);
  }

  /// Clears the active profile pointer (returning to Welcome / Switch flow)
  /// while keeping local profiles & imported photos intact unless requested.
  Future<void> signOutActiveProfile() async {
    await ref.read(profileRepositoryProvider).clearProfile();
    state = const AsyncData(null);
  }
}

/// Provides the active local [UserProfile] state.
final profileControllerProvider =
    AsyncNotifierProvider<ProfileController, UserProfile?>(
  ProfileController.new,
);

/// Provides all saved local profiles on this device.
final localProfilesProvider = FutureProvider<List<UserProfile>>((ref) async {
  final active = ref.watch(profileControllerProvider).value;
  return ref.watch(localProfilesStoreProvider).readAll(ensureActive: active);
});
