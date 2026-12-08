import 'package:flutter/material.dart';
import 'package:pixora/core/theme/app_colors.dart';
import 'package:pixora/core/theme/app_typography.dart';

/// Semantic Pixora surface tokens supporting both warm light and dark themes.
@immutable
class PixoraPalette extends ThemeExtension<PixoraPalette> {
  const PixoraPalette({
    required this.background,
    required this.cardSurface,
    required this.elevatedSurface,
    required this.paleYellowSurface,
    required this.primaryYellow,
    required this.privacyGreenSurface,
    required this.privacyGreenBorder,
    required this.textPrimary,
    required this.textSecondary,
    required this.goldAccent,
    required this.border,
    required this.inactivePill,
    required this.skeletonBase,
    required this.skeletonHighlight,
    required this.cardShadow,
  });

  final Color background;
  final Color cardSurface;
  final Color elevatedSurface;
  final Color paleYellowSurface;
  final Color primaryYellow;
  final Color privacyGreenSurface;
  final Color privacyGreenBorder;
  final Color textPrimary;
  final Color textSecondary;
  final Color goldAccent;
  final Color border;
  final Color inactivePill;
  final Color skeletonBase;
  final Color skeletonHighlight;
  final Color cardShadow;

  static const light = PixoraPalette(
    background: AppColors.backgroundCream,
    cardSurface: AppColors.white,
    elevatedSurface: AppColors.white,
    paleYellowSurface: AppColors.paleYellow,
    primaryYellow: AppColors.primaryYellow,
    privacyGreenSurface: AppColors.privacyGreen,
    privacyGreenBorder: AppColors.privacyGreenBorder,
    textPrimary: AppColors.mainText,
    textSecondary: AppColors.secondaryText,
    goldAccent: AppColors.darkGold,
    border: AppColors.inputBorder,
    inactivePill: Color(0xFFF1EDE1),
    skeletonBase: Color(0xFFF1EDDF),
    skeletonHighlight: Color(0xFFE7E2D2),
    cardShadow: Color(0x0D332905),
  );

  static const dark = PixoraPalette(
    background: AppColors.darkBackground,
    cardSurface: AppColors.darkSurface,
    elevatedSurface: AppColors.darkElevated,
    paleYellowSurface: AppColors.darkPaleYellow,
    primaryYellow: AppColors.darkPrimaryYellow,
    privacyGreenSurface: AppColors.darkPrivacyGreen,
    privacyGreenBorder: AppColors.darkPrivacyGreenBorder,
    textPrimary: AppColors.darkTextPrimary,
    textSecondary: AppColors.darkTextSecondary,
    goldAccent: AppColors.darkPrimaryYellow,
    border: AppColors.darkBorder,
    inactivePill: AppColors.darkElevated,
    skeletonBase: AppColors.darkSurface,
    skeletonHighlight: AppColors.darkElevated,
    cardShadow: Color(0x33000000),
  );

  @override
  PixoraPalette copyWith({
    Color? background,
    Color? cardSurface,
    Color? elevatedSurface,
    Color? paleYellowSurface,
    Color? primaryYellow,
    Color? privacyGreenSurface,
    Color? privacyGreenBorder,
    Color? textPrimary,
    Color? textSecondary,
    Color? goldAccent,
    Color? border,
    Color? inactivePill,
    Color? skeletonBase,
    Color? skeletonHighlight,
    Color? cardShadow,
  }) {
    return PixoraPalette(
      background: background ?? this.background,
      cardSurface: cardSurface ?? this.cardSurface,
      elevatedSurface: elevatedSurface ?? this.elevatedSurface,
      paleYellowSurface: paleYellowSurface ?? this.paleYellowSurface,
      primaryYellow: primaryYellow ?? this.primaryYellow,
      privacyGreenSurface: privacyGreenSurface ?? this.privacyGreenSurface,
      privacyGreenBorder: privacyGreenBorder ?? this.privacyGreenBorder,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      goldAccent: goldAccent ?? this.goldAccent,
      border: border ?? this.border,
      inactivePill: inactivePill ?? this.inactivePill,
      skeletonBase: skeletonBase ?? this.skeletonBase,
      skeletonHighlight: skeletonHighlight ?? this.skeletonHighlight,
      cardShadow: cardShadow ?? this.cardShadow,
    );
  }

  @override
  PixoraPalette lerp(ThemeExtension<PixoraPalette>? other, double t) {
    if (other is! PixoraPalette) return this;
    return PixoraPalette(
      background: Color.lerp(background, other.background, t)!,
      cardSurface: Color.lerp(cardSurface, other.cardSurface, t)!,
      elevatedSurface: Color.lerp(elevatedSurface, other.elevatedSurface, t)!,
      paleYellowSurface:
          Color.lerp(paleYellowSurface, other.paleYellowSurface, t)!,
      primaryYellow: Color.lerp(primaryYellow, other.primaryYellow, t)!,
      privacyGreenSurface:
          Color.lerp(privacyGreenSurface, other.privacyGreenSurface, t)!,
      privacyGreenBorder:
          Color.lerp(privacyGreenBorder, other.privacyGreenBorder, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      goldAccent: Color.lerp(goldAccent, other.goldAccent, t)!,
      border: Color.lerp(border, other.border, t)!,
      inactivePill: Color.lerp(inactivePill, other.inactivePill, t)!,
      skeletonBase: Color.lerp(skeletonBase, other.skeletonBase, t)!,
      skeletonHighlight:
          Color.lerp(skeletonHighlight, other.skeletonHighlight, t)!,
      cardShadow: Color.lerp(cardShadow, other.cardShadow, t)!,
    );
  }
}

/// Convenience accessor for [PixoraPalette] from any widget [BuildContext].
extension PixoraThemeContext on BuildContext {
  PixoraPalette get pixoraColors =>
      Theme.of(this).extension<PixoraPalette>() ?? PixoraPalette.light;
}

/// Centralized Material 3 theme configuration for Pixora.
abstract final class AppTheme {
  static ThemeData get lightTheme {
    final baseTheme = ThemeData(
      useMaterial3: true,
      fontFamily: AppTypography.fontFamily,
      colorScheme: AppColors.lightColorScheme,
      scaffoldBackgroundColor: AppColors.backgroundCream,
      extensions: const <ThemeExtension<dynamic>>[PixoraPalette.light],
    );
    final textTheme = AppTypography.buildTextTheme(baseTheme.textTheme);

    return baseTheme.copyWith(
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      appBarTheme: const AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.mainText,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primaryYellow,
          foregroundColor: AppColors.mainText,
          elevation: 0,
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.darkGold,
          textStyle: textTheme.bodyMedium?.copyWith(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: AppColors.paleYellow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
    );
  }

  static ThemeData get darkTheme {
    final baseTheme = ThemeData(
      useMaterial3: true,
      fontFamily: AppTypography.fontFamily,
      colorScheme: AppColors.darkColorScheme,
      scaffoldBackgroundColor: AppColors.darkBackground,
      extensions: const <ThemeExtension<dynamic>>[PixoraPalette.dark],
    );
    final rawTextTheme = AppTypography.buildTextTheme(baseTheme.textTheme);
    final textTheme = rawTextTheme.copyWith(
      displaySmall: rawTextTheme.displaySmall?.copyWith(
        color: AppColors.darkTextPrimary,
      ),
      headlineMedium: rawTextTheme.headlineMedium?.copyWith(
        color: AppColors.darkTextPrimary,
      ),
      titleLarge: rawTextTheme.titleLarge?.copyWith(
        color: AppColors.darkPrimaryYellow,
      ),
      titleMedium: rawTextTheme.titleMedium?.copyWith(
        color: AppColors.darkTextPrimary,
      ),
      bodyLarge: rawTextTheme.bodyLarge?.copyWith(
        color: AppColors.darkTextSecondary,
      ),
      bodyMedium: rawTextTheme.bodyMedium?.copyWith(
        color: AppColors.darkTextSecondary,
      ),
      bodySmall: rawTextTheme.bodySmall?.copyWith(
        color: AppColors.darkTextSecondary,
      ),
      labelSmall: rawTextTheme.labelSmall?.copyWith(
        color: AppColors.darkPrimaryYellow,
      ),
      labelLarge: rawTextTheme.labelLarge?.copyWith(
        color: AppColors.mainText,
      ),
    );

    return baseTheme.copyWith(
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      appBarTheme: const AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.darkTextPrimary,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.darkPrimaryYellow,
          foregroundColor: AppColors.mainText,
          elevation: 0,
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.darkPrimaryYellow,
          textStyle: textTheme.bodyMedium?.copyWith(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: AppColors.darkSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
    );
  }
}
