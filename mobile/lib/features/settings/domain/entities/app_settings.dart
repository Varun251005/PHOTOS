import 'package:flutter/material.dart';

/// Persisted on-device user preferences for appearance and privacy.
@immutable
class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.light,
    this.faceRecognitionEnabled = true,
    this.usageAnalyticsEnabled = false,
  });

  final ThemeMode themeMode;
  final bool faceRecognitionEnabled;
  final bool usageAnalyticsEnabled;

  AppSettings copyWith({
    ThemeMode? themeMode,
    bool? faceRecognitionEnabled,
    bool? usageAnalyticsEnabled,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      faceRecognitionEnabled:
          faceRecognitionEnabled ?? this.faceRecognitionEnabled,
      usageAnalyticsEnabled:
          usageAnalyticsEnabled ?? this.usageAnalyticsEnabled,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'themeMode': themeMode.name,
        'faceRecognitionEnabled': faceRecognitionEnabled,
        'usageAnalyticsEnabled': usageAnalyticsEnabled,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final modeRaw = json['themeMode'] as String?;
    final mode = ThemeMode.values.firstWhere(
      (m) => m.name == modeRaw,
      orElse: () => ThemeMode.light,
    );
    return AppSettings(
      themeMode: mode,
      faceRecognitionEnabled:
          json['faceRecognitionEnabled'] as bool? ?? true,
      usageAnalyticsEnabled:
          json['usageAnalyticsEnabled'] as bool? ?? false,
    );
  }

  String get appearanceSubtitle {
    return switch (themeMode) {
      ThemeMode.light => 'Light · Sunshine yellow',
      ThemeMode.dark => 'Dark · Warm night',
      ThemeMode.system => 'System · Matches device',
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppSettings &&
          runtimeType == other.runtimeType &&
          themeMode == other.themeMode &&
          faceRecognitionEnabled == other.faceRecognitionEnabled &&
          usageAnalyticsEnabled == other.usageAnalyticsEnabled;

  @override
  int get hashCode =>
      Object.hash(themeMode, faceRecognitionEnabled, usageAnalyticsEnabled);
}
