import 'dart:convert';

import 'package:pixora/features/settings/domain/entities/app_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// SharedPreferences-backed local settings storage.
class LocalSettingsDataSource {
  LocalSettingsDataSource({
    Future<SharedPreferences> Function()? preferencesProvider,
  }) : _preferencesProvider =
            preferencesProvider ?? SharedPreferences.getInstance;

  static const String settingsKey = 'pixora_app_settings_v1';

  final Future<SharedPreferences> Function() _preferencesProvider;

  Future<AppSettings> readSettings() async {
    try {
      final prefs = await _preferencesProvider();
      final raw = prefs.getString(settingsKey);
      if (raw == null || raw.isEmpty) return const AppSettings();
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return const AppSettings();
      return AppSettings.fromJson(decoded);
    } catch (_) {
      return const AppSettings();
    }
  }

  Future<void> writeSettings(AppSettings settings) async {
    final prefs = await _preferencesProvider();
    await prefs.setString(settingsKey, jsonEncode(settings.toJson()));
  }
}
