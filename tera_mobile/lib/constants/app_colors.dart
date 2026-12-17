import 'package:flutter/material.dart';

class AppColors {
  // Warna utama aplikasi
  static const Color navyDark = Color(0xFF0B1C38);
  static const Color navyMid = Color(0xFF152C52);
  static const Color primaryBlue = Color(0xFF1D63ED);
  static const Color primaryBlueDark = Color(0xFF154EC4);
  static const Color primaryBlueSoft = Color(0xFFEFF5FF);

  // Warna background & garis batas (kontras jelas dengan card pure white #FFFFFF)
  static const Color scaffoldBg = Color(0xFFEEF2F7);
  static const Color cardBg = Colors.white;
  static const Color border = Color(0xFFDCE4EE);
  static const Color divider = Color(0xFFE9EFF6);

  // Warna status (sukses, peringatan, bahaya)
  static const Color greenSuccess = Color(0xFF10B981);
  static const Color greenDark = Color(0xFF059669);
  static const Color greenSoft = Color(0xFFECFDF5);

  static const Color amberWarning = Color(0xFFF59E0B);
  static const Color amberDark = Color(0xFFB45309);
  static const Color amberSoft = Color(0xFFFFFBEB);

  static const Color redDanger = Color(0xFFEF4444);
  static const Color redSoft = Color(0xFFFEF2F2);

  // Warna teks
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textMuted = Color(0xFF94A3B8);

  // Efek bayangan (shadow) buat card
  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: const Color(0xFF0F172A).withValues(alpha: 0.04),
          blurRadius: 18,
          offset: const Offset(0, 6),
        ),
      ];

  static List<BoxShadow> get softShadow => [
        BoxShadow(
          color: const Color(0xFF0F172A).withValues(alpha: 0.03),
          blurRadius: 10,
          offset: const Offset(0, 2),
        ),
      ];
}

/// Standar 3 kategori ukuran font konsisten seluruh aplikasi TERA:
/// - [title] (Judul) = 17.0
/// - [subtitle] (Sub Judul) = 14.0
/// - [description] (Deskripsi) = 12.0
abstract final class AppFontSize {
  static const double title = 17.0;
  static const double subtitle = 14.0;
  static const double description = 12.0;
}
