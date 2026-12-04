import 'package:flutter/material.dart';

class TeraColors {
  const TeraColors._();

  // Brand TERA (Flat Solid - Tanpa Gradien)
  static const Color navy = Color(0xFF00174B);
  static const Color blue = Color(0xFF2563EB);
  static const Color blueDark = Color(0xFF1D4ED8);
  static const Color blueSoft = Color(0xFFEFF6FF);

  // Surface, Border & Text
  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFE2E8F0);
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF94A3B8);

  // Status Semantik (Angsuran, Kontrak, SLA)
  static const Color success = Color(0xFF16A34A);
  static const Color successBg = Color(0xFFDCFCE7);
  static const Color warning = Color(0xFFD97706);
  static const Color warningBg = Color(0xFFFEF3C7);
  static const Color danger = Color(0xFFDC2626);
  static const Color dangerBg = Color(0xFFFEE2E2);
}

class TeraRadius {
  const TeraRadius._();

  static const double input = 10.0;
  static const double card = 14.0;
  static const double sheet = 20.0;
  static const double pill = 999.0;
}

class TeraTheme {
  const TeraTheme._();

  /// Gunakan untuk nominal Rupiah & angka KPI agar sejajar rapi.
  static const TextStyle tabularNumber = TextStyle(
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: TeraColors.background,
      colorScheme: const ColorScheme.light(
        primary: TeraColors.blue,
        onPrimary: Colors.white,
        secondary: TeraColors.navy,
        onSecondary: Colors.white,
        surface: TeraColors.surface,
        onSurface: TeraColors.textPrimary,
        error: TeraColors.danger,
        onError: Colors.white,
        outline: TeraColors.border,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: TeraColors.navy,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: TeraColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TeraRadius.card),
          side: const BorderSide(color: TeraColors.border),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: TeraColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(TeraRadius.sheet),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: TeraColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(TeraRadius.input),
          borderSide: const BorderSide(color: TeraColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(TeraRadius.input),
          borderSide: const BorderSide(color: TeraColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(TeraRadius.input),
          borderSide: const BorderSide(color: TeraColors.blue, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(TeraRadius.input),
          borderSide: const BorderSide(color: TeraColors.danger),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: TeraColors.blue,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(TeraRadius.input),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: TeraColors.navy,
          side: const BorderSide(color: TeraColors.border),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(TeraRadius.input),
          ),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: TeraColors.border,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
