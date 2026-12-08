import 'dart:convert';

import 'package:pixora/features/profile/domain/models/user_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stores multiple local device profiles in [SharedPreferences] so users
/// can keep separate personal spaces on one device without online accounts.
class LocalProfilesStore {
  LocalProfilesStore({
    Future<SharedPreferences> Function()? preferencesProvider,
  }) : _preferencesProvider =
            preferencesProvider ?? SharedPreferences.getInstance;

  static const String profilesListKey = 'pixora_local_profiles_list_v1';

  final Future<SharedPreferences> Function() _preferencesProvider;

  Future<List<UserProfile>> readAll({UserProfile? ensureActive}) async {
    final prefs = await _preferencesProvider();
    final raw = prefs.getString(profilesListKey);
    final result = <UserProfile>[];
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List<dynamic>) {
          for (final item in decoded.whereType<Map<String, dynamic>>()) {
            try {
              result.add(UserProfile.fromJson(item));
            } catch (_) {
              // Skip malformed entry safely.
            }
          }
        }
      } catch (_) {
        // Ignore corrupted cache list cleanly.
      }
    }

    if (ensureActive != null) {
      final idx = result.indexWhere((p) => p.id == ensureActive.id);
      if (idx == -1) {
        result.insert(0, ensureActive);
        await writeAll(result);
      } else if (result[idx] != ensureActive) {
        result[idx] = ensureActive;
        await writeAll(result);
      }
    }
    return result;
  }

  Future<void> upsertProfile(UserProfile profile) async {
    final current = await readAll();
    final index = current.indexWhere((p) => p.id == profile.id);
    if (index == -1) {
      current.insert(0, profile);
    } else {
      current[index] = profile;
    }
    await writeAll(current);
  }

  Future<void> removeProfile(String profileId) async {
    final current = await readAll();
    current.removeWhere((p) => p.id == profileId);
    await writeAll(current);
  }

  Future<void> writeAll(List<UserProfile> profiles) async {
    final prefs = await _preferencesProvider();
    final encoded = jsonEncode(profiles.map((p) => p.toJson()).toList());
    await prefs.setString(profilesListKey, encoded);
  }
}
