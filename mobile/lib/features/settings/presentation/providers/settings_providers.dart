import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixora/features/settings/data/datasources/local_settings_datasource.dart';
import 'package:pixora/features/settings/domain/entities/app_settings.dart';

final localSettingsDataSourceProvider =
    Provider<LocalSettingsDataSource>((ref) {
  return LocalSettingsDataSource();
});

/// Manages local app preferences (appearance & privacy toggles).
class SettingsController extends AsyncNotifier<AppSettings> {
  @override
  Future<AppSettings> build() {
    return ref.watch(localSettingsDataSourceProvider).readSettings();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final current = state.value ?? const AppSettings();
    final updated = current.copyWith(themeMode: mode);
    state = AsyncData(updated);
    await ref.read(localSettingsDataSourceProvider).writeSettings(updated);
  }

  Future<void> setFaceRecognitionEnabled(bool enabled) async {
    final current = state.value ?? const AppSettings();
    final updated = current.copyWith(faceRecognitionEnabled: enabled);
    state = AsyncData(updated);
    await ref.read(localSettingsDataSourceProvider).writeSettings(updated);
  }

  Future<void> setUsageAnalyticsEnabled(bool enabled) async {
    final current = state.value ?? const AppSettings();
    final updated = current.copyWith(usageAnalyticsEnabled: enabled);
    state = AsyncData(updated);
    await ref.read(localSettingsDataSourceProvider).writeSettings(updated);
  }
}

final settingsControllerProvider =
    AsyncNotifierProvider<SettingsController, AppSettings>(
  SettingsController.new,
);

/// Current [ThemeMode] watched by [PixoraApp].
final themeModeProvider = Provider<ThemeMode>((ref) {
  return ref.watch(settingsControllerProvider).value?.themeMode ??
      ThemeMode.light;
});
