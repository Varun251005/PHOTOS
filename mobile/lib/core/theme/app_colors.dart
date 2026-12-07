import 'package:flutter/material.dart';

/// Centralized color palette and Material 3 color schemes for Pixora.
abstract final class AppColors {
  static const Color primaryYellow = Color(0xFFFFC801);
  static const Color backgroundCream = Color(0xFFFFFDF6);
  static const Color paleYellow = Color(0xFFFFF1B8);
  static const Color mainText = Color(0xFF292929);
  static const Color secondaryText = Color(0xFF858174);
  static const Color darkGold = Color(0xFF806000);
  static const Color splashFooterText = Color(0xFF6B5000);
  static const Color successGreen = Color(0xFF35C900);
  static const Color privacyGreen = Color(0xFFEBF4DF);
  static const Color privacyGreenBorder = Color(0xFFD7E7C2);
  static const Color progressTrack = Color(0xFFEAE5D6);
  static const Color white = Color(0xFFFFFFFF);
  static const Color inactiveIndicator = Color(0xFFE5E1D4);
  static const Color cardOutline = Color(0xFFF3E6B0);
  static const Color inputBorder = Color(0xFFE6E1D3);
  static const Color inputPlaceholder = Color(0xFF9C9789);
  static const Color errorRed = Color(0xFFDC2626);

  // Dark theme palette (from Pixora Figma design system)
  static const Color darkBackground = Color(0xFF171713);
  static const Color darkSurface = Color(0xFF24241F);
  static const Color darkElevated = Color(0xFF302F27);
  static const Color darkPrimaryYellow = Color(0xFFF5C400);
  static const Color darkTextPrimary = Color(0xFFFFFDF5);
  static const Color darkTextSecondary = Color(0xFFC7C2B5);
  static const Color darkPaleYellow = Color(0xFF38321A);
  static const Color darkPrivacyGreen = Color(0xFF21311B);
  static const Color darkPrivacyGreenBorder = Color(0xFF354D2B);
  static const Color darkBorder = Color(0xFF3D3B31);

  // Photo-stack illustration palette
  static const Color stackBlueBorder = Color(0xFF28A9FF);
  static const Color stackBlueFill = Color(0xFFD2EDFF);
  static const Color stackGreenBorder = Color(0xFFDDF1C7);
  static const Color stackGreenFill = Color(0xFFEEF9E2);
  static const Color stackYellowBezel = Color(0xFFE5AD00);
  static const Color stackSkyCream = Color(0xFFFFF6C7);
  static const Color stackHillLight = Color(0xFF93E24B);
  static const Color stackHillDark = Color(0xFF39C100);

  static const ColorScheme lightColorScheme = ColorScheme(
    brightness: Brightness.light,
    primary: primaryYellow,
    onPrimary: mainText,
    primaryContainer: paleYellow,
    onPrimaryContainer: mainText,
    secondary: darkGold,
    onSecondary: white,
    secondaryContainer: paleYellow,
    onSecondaryContainer: darkGold,
    tertiary: successGreen,
    onTertiary: white,
    error: Color(0xFFDC2626),
    onError: white,
    surface: backgroundCream,
    onSurface: mainText,
    onSurfaceVariant: secondaryText,
    outline: cardOutline,
    outlineVariant: inactiveIndicator,
  );

  static const ColorScheme darkColorScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: darkPrimaryYellow,
    onPrimary: mainText,
    primaryContainer: darkPaleYellow,
    onPrimaryContainer: darkTextPrimary,
    secondary: darkPrimaryYellow,
    onSecondary: mainText,
    secondaryContainer: darkElevated,
    onSecondaryContainer: darkTextPrimary,
    tertiary: successGreen,
    onTertiary: darkBackground,
    error: Color(0xFFEF4444),
    onError: darkBackground,
    surface: darkSurface,
    onSurface: darkTextPrimary,
    onSurfaceVariant: darkTextSecondary,
    outline: darkBorder,
    outlineVariant: darkElevated,
  );
}
