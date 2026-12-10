import 'package:flutter/material.dart';

class AppColors {
  // Warna utama aplikasi (selaras dengan branch marta)
  static const Color navyDark = Color(0xFF0B1C38);
  static const Color navyMid = Color(0xFF152C52);
  static const Color primaryBlue = Color(0xFF1D63ED);
  static const Color primaryBlueDark = Color(0xFF154EC4);
  static const Color primaryBlueSoft = Color(0xFFEFF5FF);

  // Background sedikit lebih kontras agar card pure putih (#FFFFFF) tampak tegas
  static const Color scaffoldBg = Color(0xFFF1F5F9);
  static const Color cardBg = Colors.white;
  static const Color border = Color(0xFFE2E8F0);
  static const Color divider = Color(0xFFF1F5F9);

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

  // Efek bayangan lembut agar card pure putih terpisah jelas dari background
  static List<BoxShadow> get cardShadow => [
    BoxShadow(
      color: const Color(0xFF0F172A).withValues(alpha: 0.06),
      blurRadius: 16,
      offset: const Offset(0, 5),
    ),
  ];

  static List<BoxShadow> get softShadow => [
    BoxShadow(
      color: const Color(0xFF0F172A).withValues(alpha: 0.05),
      blurRadius: 12,
      offset: const Offset(0, 3),
    ),
  ];
}
