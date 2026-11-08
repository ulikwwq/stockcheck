import 'package:flutter/material.dart';

import 'app_palette.dart';

/// Centralized design system for StockCheck.
///
/// Visual language: restrained "business banking" — warm neutral surfaces,
/// graphite typography, one red accent, hairline borders, no gradients and
/// no decorative shadows.
class AppTheme {
  AppTheme._();

  static const String fontFamily = 'Manrope';

  // ── Light ────────────────────────────────────────────────────────────────
  static const Color lightBackground = Color(0xFFF4F3F1);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceElevated = Color(0xFFEFEEEB);
  static const Color lightPrimary = Color(0xFFE02B2B); // accent
  static const Color lightSecondary = Color(0xFF2B2B2E); // graphite
  static const Color lightTextPrimary = Color(0xFF1C1C1E);
  static const Color lightTextSecondary = Color(0xFF6E6E73);
  static const Color lightBorder = Color(0xFFE4E2DE);

  // ── Dark ─────────────────────────────────────────────────────────────────
  static const Color darkBackground = Color(0xFF111112);
  static const Color darkSurface = Color(0xFF1A1A1C);
  static const Color darkSurfaceElevated = Color(0xFF242427);
  static const Color darkPrimary = Color(0xFFF2504A); // accent
  static const Color darkSecondary = Color(0xFFE8E8EA);
  static const Color darkTextPrimary = Color(0xFFF4F4F5);
  static const Color darkTextSecondary = Color(0xFF9B9BA1);
  static const Color darkBorder = Color(0xFF2F2F33);

  // ── Semantic ─────────────────────────────────────────────────────────────
  static const Color success = Color(0xFF2E9E6B);
  static const Color warning = Color(0xFFC48A1A);
  static const Color error = Color(0xFFB42318);
  static const Color info = Color(0xFF3B6FD4);

  // ── Geometry (deliberately restrained) ───────────────────────────────────
  static const double radiusSmall = 6;
  static const double radiusMedium = 10;
  static const double radiusLarge = 14;
  static const double radiusExtraLarge = 16;

  // ── 4 px spacing scale ───────────────────────────────────────────────────
  static const double spacing4 = 4;
  static const double spacing8 = 8;
  static const double spacing12 = 12;
  static const double spacing16 = 16;
  static const double spacing20 = 20;
  static const double spacing24 = 24;
  static const double spacing32 = 32;

  static ThemeData get lightTheme => _build(
    brightness: Brightness.light,
    accent: lightPrimary,
    secondary: lightSecondary,
    background: lightBackground,
    surface: lightSurface,
    elevated: lightSurfaceElevated,
    textPrimary: lightTextPrimary,
    textSecondary: lightTextSecondary,
    border: lightBorder,
    palette: AppPalette.light,
  );

  static ThemeData get darkTheme => _build(
    brightness: Brightness.dark,
    accent: darkPrimary,
    secondary: darkSecondary,
    background: darkBackground,
    surface: darkSurface,
    elevated: darkSurfaceElevated,
    textPrimary: darkTextPrimary,
    textSecondary: darkTextSecondary,
    border: darkBorder,
    palette: AppPalette.dark,
  );

  static ThemeData _build({
    required Brightness brightness,
    required Color accent,
    required Color secondary,
    required Color background,
    required Color surface,
    required Color elevated,
    required Color textPrimary,
    required Color textSecondary,
    required Color border,
    required AppPalette palette,
  }) {
    final isDark = brightness == Brightness.dark;

    final scheme = ColorScheme.fromSeed(seedColor: accent, brightness: brightness)
        .copyWith(
          primary: accent,
          onPrimary: Colors.white,
          secondary: secondary,
          onSecondary: isDark ? darkBackground : Colors.white,
          surface: surface,
          onSurface: textPrimary,
          error: error,
          onError: Colors.white,
          outline: border,
          surfaceContainerHighest: elevated,
        );

    final textTheme = const TextTheme(
      displayLarge: TextStyle(fontSize: 32, fontWeight: FontWeight.w700, height: 1.15, letterSpacing: -0.8),
      headlineLarge: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, height: 1.2, letterSpacing: -0.5),
      headlineMedium: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, height: 1.25, letterSpacing: -0.3),
      headlineSmall: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, height: 1.3),
      titleLarge: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, height: 1.35),
      titleMedium: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, height: 1.4),
      titleSmall: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, height: 1.4),
      bodyLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, height: 1.5),
      bodyMedium: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, height: 1.5),
      bodySmall: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, height: 1.4),
      labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, height: 1.4),
      labelMedium: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, height: 1.3),
      labelSmall: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, height: 1.3),
    ).apply(fontFamily: fontFamily, bodyColor: textPrimary, displayColor: textPrimary);

    OutlineInputBorder inputBorder(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: BorderSide(color: color, width: width),
        );

    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radiusMedium + 2),
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      textTheme: textTheme,
      splashFactory: InkRipple.splashFactory,
      dividerColor: border,
      extensions: <ThemeExtension<dynamic>>[palette],
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: background,
        foregroundColor: textPrimary,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: textTheme.titleLarge?.copyWith(color: textPrimary),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLarge),
          side: BorderSide(color: border),
        ),
      ),
      dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        hintStyle: TextStyle(color: textSecondary, fontSize: 14, fontWeight: FontWeight.w500, fontFamily: fontFamily),
        prefixIconColor: textSecondary,
        suffixIconColor: textSecondary,
        border: inputBorder(border),
        enabledBorder: inputBorder(border),
        disabledBorder: inputBorder(border),
        focusedBorder: inputBorder(textPrimary, 1.5),
        errorBorder: inputBorder(error),
        focusedErrorBorder: inputBorder(error, 1.5),
        errorStyle: const TextStyle(color: error, fontSize: 12, fontWeight: FontWeight.w500, fontFamily: fontFamily),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: Colors.white,
          minimumSize: const Size(64, 52),
          shape: buttonShape,
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, fontFamily: fontFamily),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textPrimary,
          minimumSize: const Size(64, 52),
          side: BorderSide(color: border),
          shape: buttonShape,
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, fontFamily: fontFamily),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accent,
          minimumSize: const Size(48, 48),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, fontFamily: fontFamily),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: textSecondary),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusExtraLarge)),
        titleTextStyle: textTheme.titleLarge?.copyWith(color: textPrimary),
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: textSecondary),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        showDragHandle: true,
        dragHandleColor: border,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(radiusExtraLarge + 4)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? darkSurfaceElevated : lightSecondary,
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500, fontFamily: fontFamily),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusMedium)),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: accent),
    );
  }
}
