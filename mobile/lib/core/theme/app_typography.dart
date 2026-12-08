import 'package:flutter/material.dart';
import 'package:pixora/core/theme/app_colors.dart';

/// Centralized typography definitions using bundled JetBrains Mono fonts.
abstract final class AppTypography {
  static const String fontFamily = 'JetBrainsMono';

  static TextTheme buildTextTheme(TextTheme base) {
    final textTheme = base.apply(fontFamily: fontFamily);
    return textTheme.copyWith(
      displaySmall: textTheme.displaySmall?.copyWith(
        fontSize: 34,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.4,
        color: AppColors.mainText,
      ),
      headlineMedium: textTheme.headlineMedium?.copyWith(
        fontSize: 28,
        fontWeight: FontWeight.w800,
        height: 1.18,
        letterSpacing: -0.5,
        color: AppColors.mainText,
      ),
      titleLarge: textTheme.titleLarge?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.6,
        color: AppColors.darkGold,
      ),
      titleMedium: textTheme.titleMedium?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        height: 1.35,
        color: AppColors.mainText,
      ),
      bodyLarge: textTheme.bodyLarge?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.45,
        color: AppColors.secondaryText,
      ),
      bodyMedium: textTheme.bodyMedium?.copyWith(
        fontSize: 13.5,
        fontWeight: FontWeight.w500,
        height: 1.4,
        color: AppColors.secondaryText,
      ),
      bodySmall: textTheme.bodySmall?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.35,
        color: AppColors.secondaryText,
      ),
      labelSmall: textTheme.labelSmall?.copyWith(
        fontSize: 11.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.1,
        color: AppColors.darkGold,
      ),
      labelLarge: textTheme.labelLarge?.copyWith(
        fontSize: 15.5,
        fontWeight: FontWeight.w700,
        color: AppColors.mainText,
      ),
    );
  }
}
