import 'package:flutter/material.dart';

/// Solid flat corporate color palette for TERA Portal Klien.
class TeraColors {
  TeraColors._();

  static const Color navy = Color(0xFF00174B);
  static const Color primaryBlue = Color(0xFF1849C6);
  static const Color primaryBlueDark = Color(0xFF103494);
  static const Color splashRing = Color(0xFF0E379B);
  static const Color surfaceBg = Color(0xFFF8FAFC);
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color inputFill = Color(0xFFF2F3FB);
  static const Color border = Color(0xFFE2E8F0);
  static const Color borderStrong = Color(0xFFCBD5E1);
  static const Color divider = Color(0xFFEFF1F7);
  static const Color softBlueBg = Color(0xFFEFF6FF);
  static const Color softBluePill = Color(0xFFDDE5FB);

  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF64748B);
  static const Color textLight = Color(0xFF94A3B8);

  static const Color danger = Color(0xFFEF4444);
  static const Color success = Color(0xFF16A34A);
  static const Color warning = Color(0xFFD97706);
}

/// Shared border radii per TERA design tokens.
class TeraRadius {
  TeraRadius._();

  static const double card = 14.0;
  static const double sheet = 20.0;
  static const double sheetTop = 28.0;
  static const double input = 12.0;
  static const double button = 12.0;
}

/// Shared application theme for TERA Portal Klien.
class TeraTheme {
  TeraTheme._();

  static ThemeData get lightTheme {
    const colorScheme = ColorScheme.light(
      primary: TeraColors.primaryBlue,
      onPrimary: Colors.white,
      secondary: TeraColors.navy,
      onSecondary: Colors.white,
      surface: TeraColors.cardBg,
      onSurface: TeraColors.textPrimary,
      error: TeraColors.danger,
      onError: Colors.white,
      outline: TeraColors.border,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: TeraColors.surfaceBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: TeraColors.cardBg,
        foregroundColor: TeraColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: TeraColors.primaryBlue,
          foregroundColor: Colors.white,
          disabledBackgroundColor: TeraColors.primaryBlue.withValues(alpha: 0.55),
          disabledForegroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(TeraRadius.button),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: TeraColors.inputFill,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 16,
        ),
        hintStyle: const TextStyle(
          color: TeraColors.textMuted,
          fontSize: 14,
          fontWeight: FontWeight.w400,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(TeraRadius.input),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(TeraRadius.input),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(TeraRadius.input),
          borderSide: const BorderSide(
            color: TeraColors.primaryBlue,
            width: 1.5,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(TeraRadius.input),
          borderSide: const BorderSide(
            color: TeraColors.danger,
            width: 1.2,
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(TeraRadius.input),
          borderSide: const BorderSide(
            color: TeraColors.danger,
            width: 1.5,
          ),
        ),
        errorStyle: const TextStyle(
          color: TeraColors.danger,
          fontSize: 12,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
        ),
        side: const BorderSide(
          color: TeraColors.borderStrong,
          width: 1.4,
        ),
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return TeraColors.primaryBlue;
          }
          return Colors.white;
        }),
      ),
    );
  }
}
