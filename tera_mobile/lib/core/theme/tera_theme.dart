import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Solid flat corporate color palette for TERA Portal Klien.
/// Preserves all Modul 1 tokens verbatim and extends with Modul 4 clean-look tokens.
class TeraColors {
  TeraColors._();

  // ---- Modul 1 Primary / Hero ----
  static const Color navy = Color(0xFF0B1B48);
  static const Color heroSubtitleAccent = Color(0xFF93C5FD);
  static const Color splashRing = Color(0xFF162C6B);

  // ---- Modul 1 Action / Accent ----
  static const Color primaryBlue = Color(0xFF1A56DB);
  static const Color primaryBlueDark = Color(0xFF0B1B48);
  static const Color softBlueBg = Color(0xFFE8F0FE);
  static const Color softBluePill = Color(0xFFE8F0FE);

  // ---- Modul 1 Surface ----
  static const Color surfaceBg = Color(0xFFF7F9FC);
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color inputFill = Color(0xFFF1F5FB);
  static const Color border = Color(0xFFCBD5E1);
  static const Color borderStrong = Color(0xFFCBD5E1);
  static const Color divider = Color(0xFFCBD5E1);

  // ---- Modul 1 Text & Status ----
  static const Color textPrimary = Color(0xFF1A1B22);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF475569);
  static const Color textLight = Color(0xFF475569);

  static const Color danger = Color(0xFFBA1A1A);
  static const Color success = Color(0xFF16A34A);
  static const Color warning = Color(0xFFD97706);

  // ---- Modul 4 Extended Brand, Surface & Status Tokens ----
  static const Color primaryNavy = Color(0xFF00174B);
  static const Color navySurface = Color(0xFF0F2A6B);
  static const Color actionBlue = Color(0xFF2563EB);
  static const Color pressedBlue = Color(0xFF1D4ED8);
  static const Color pageBackground = Color(0xFFEFF3F8);
  static const Color cardSurface = Color(0xFFFFFFFF);
  static const Color cardBorder = Color(0xFFD8E1EC);
  static const Color subtleSurface = Color(0xFFF1F5F9);
  static const Color handleGray = Color(0xFFCBD5E1);

  static const Color info = Color(0xFF2563EB);
  static const Color infoDark = Color(0xFF1D4ED8);
  static const Color infoSoft = Color(0xFFEFF6FF);
  static const Color infoBorder = Color(0xFFBFDBFE);

  static const Color successDark = Color(0xFF15803D);
  static const Color successSoft = Color(0xFFF0FDF4);
  static const Color successBorder = Color(0xFFBBF7D0);

  static const Color warningDark = Color(0xFFB45309);
  static const Color warningSoft = Color(0xFFFFFBEB);
  static const Color warningBorder = Color(0xFFFDE68A);

  static const Color dangerDark = Color(0xFFB91C1C);
  static const Color dangerSoft = Color(0xFFFEF2F2);
  static const Color dangerBorder = Color(0xFFFECACA);

  static const LinearGradient brandGradient = LinearGradient(
    colors: <Color>[primaryNavy, actionBlue],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

/// Subtle layered shadows for Modul 4 clean card separation on #EFF3F8 canvas.
abstract final class TeraShadows {
  static List<BoxShadow> get card => <BoxShadow>[
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.05),
      blurRadius: 10,
      offset: const Offset(0, 3),
    ),
  ];

  static List<BoxShadow> get cardElevated => <BoxShadow>[
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.06),
      blurRadius: 12,
      offset: const Offset(0, 4),
    ),
  ];

  static List<BoxShadow> get soft => <BoxShadow>[
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.04),
      blurRadius: 8,
      offset: const Offset(0, 2),
    ),
  ];

  static List<BoxShadow> get search => <BoxShadow>[
    BoxShadow(
      color: const Color(0xFF0F172A).withValues(alpha: 0.05),
      blurRadius: 14,
      offset: const Offset(0, 4),
    ),
  ];

  static List<BoxShadow> get primaryGlow => <BoxShadow>[
    BoxShadow(
      color: TeraColors.actionBlue.withValues(alpha: 0.22),
      blurRadius: 14,
      offset: const Offset(0, 4),
    ),
  ];
}

/// Shared border radii per TERA design tokens (Modul 1 + Modul 4 helpers).
class TeraRadius {
  TeraRadius._();

  static const double card = 14.0;
  static const double cardClean = 20.0;
  static const double cardLarge = 24.0;
  static const double sheet = 20.0;
  static const double bottomSheet = 24.0;
  static const double sheetTop = 28.0;
  static const double input = 12.0;
  static const double button = 12.0;
  static const double dialog = 20.0;
  static const double pill = 999.0;

  static const BorderRadius cardBorder = BorderRadius.all(
    Radius.circular(cardClean),
  );
  static const BorderRadius cardLargeBorder = BorderRadius.all(
    Radius.circular(cardLarge),
  );
  static const BorderRadius inputBorder = BorderRadius.all(
    Radius.circular(input),
  );
  static const BorderRadius buttonBorder = BorderRadius.all(
    Radius.circular(button),
  );
  static const BorderRadius dialogBorder = BorderRadius.all(
    Radius.circular(dialog),
  );
  static const BorderRadius pillBorder = BorderRadius.all(
    Radius.circular(pill),
  );
  static const BorderRadius bottomSheetTopBorder = BorderRadius.vertical(
    top: Radius.circular(bottomSheet),
  );
}

/// Consistent 4/8dp spacing rhythm tokens.
abstract final class TeraSpacing {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 20.0;
  static const double xxl = 24.0;
}

/// Consistent 3-tier typography scale used across the entire app:
/// 1. [title] (Judul)       = 17.0
/// 2. [subtitle] (Sub Judul)= 14.0
/// 3. [description] (Desk.) = 12.0
abstract final class TeraFontSize {
  static const double title = 17.0;
  static const double subtitle = 14.0;
  static const double description = 12.0;
}

/// Consistent vector icon size tokens.
abstract final class TeraIconSize {
  static const double sm = 16.0;
  static const double md = 20.0;
  static const double lg = 24.0;
}

/// Shared Inter typography styles with tabular figures for Rupiah & codes.
abstract final class TeraTextStyles {
  static const List<FontFeature> tabularFeatures = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  static TextStyle kpiValue({
    double fontSize = 21,
    FontWeight fontWeight = FontWeight.w800,
    Color color = TeraColors.textPrimary,
  }) {
    return GoogleFonts.inter(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: 1.2,
      letterSpacing: -0.4,
      fontFeatures: tabularFeatures,
    );
  }

  static TextStyle sectionTitle({Color color = TeraColors.textPrimary}) {
    return GoogleFonts.inter(
      fontSize: TeraFontSize.title,
      fontWeight: FontWeight.w800,
      color: color,
      height: 1.3,
      letterSpacing: -0.3,
    );
  }

  static TextStyle cardTitle({Color color = TeraColors.textPrimary}) {
    return GoogleFonts.inter(
      fontSize: TeraFontSize.subtitle,
      fontWeight: FontWeight.w700,
      color: color,
      height: 1.35,
      letterSpacing: -0.15,
    );
  }

  static TextStyle secondaryLabel({Color color = TeraColors.textMuted}) {
    return GoogleFonts.inter(
      fontSize: TeraFontSize.description,
      fontWeight: FontWeight.w400,
      color: color,
      height: 1.4,
    );
  }

  static TextStyle currency({
    double fontSize = 15,
    FontWeight fontWeight = FontWeight.w700,
    Color color = TeraColors.textPrimary,
    TextDecoration? decoration,
  }) {
    return GoogleFonts.inter(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: 1.25,
      decoration: decoration,
      fontFeatures: tabularFeatures,
    );
  }

  static TextStyle code({
    double fontSize = 12,
    FontWeight fontWeight = FontWeight.w600,
    Color color = TeraColors.textSecondary,
  }) {
    return GoogleFonts.inter(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: 0.25,
      fontFeatures: tabularFeatures,
    );
  }

  static TextStyle uppercaseCaption({Color color = TeraColors.textMuted}) {
    return GoogleFonts.inter(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      color: color,
      letterSpacing: 0.5,
      height: 1.25,
    );
  }
}

/// Shared application theme for TERA Portal Klien (preserves Modul 1 ThemeData).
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
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return TeraColors.primaryBlue.withValues(alpha: 0.55);
            }
            if (states.contains(WidgetState.hovered)) {
              return TeraColors.navy;
            }
            return TeraColors.primaryBlue;
          }),
          foregroundColor: WidgetStateProperty.all(Colors.white),
          elevation: WidgetStateProperty.all(0),
          minimumSize: WidgetStateProperty.all(const Size(0, 48)),
          shape: WidgetStateProperty.all(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(TeraRadius.button),
            ),
          ),
          textStyle: WidgetStateProperty.all(
            const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
            ),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: TeraColors.textPrimary,
          side: const BorderSide(color: TeraColors.border),
          minimumSize: const Size(0, 46),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(TeraRadius.button),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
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
          color: TeraColors.textSecondary,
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
          color: TeraColors.border,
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
