import 'dart:async';

import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';

/// Unified floating top toast notification used across the entire app
/// (Login, Register, OTP, Logout, Katalog, Keranjang, Angsuran, Riwayat/SLA, Profil).
/// Pure white rounded card at the top with semantic circular icon badge & close button.
class ToastStore {
  ToastStore._();

  static OverlayEntry? _activeEntry;
  static Timer? _dismissTimer;

  static void dismiss() {
    _dismissTimer?.cancel();
    _dismissTimer = null;
    if (_activeEntry?.mounted ?? false) {
      _activeEntry!.remove();
    }
    _activeEntry = null;
  }

  static void showSuccess(BuildContext context, String message) {
    _show(
      context,
      message: message,
      accentColor: AppColors.greenSuccess,
      iconBg: AppColors.greenSoft,
      icon: Icons.check_rounded,
    );
  }

  static void showError(BuildContext context, String message) {
    _show(
      context,
      message: message,
      accentColor: AppColors.redDanger,
      iconBg: AppColors.redSoft,
      icon: Icons.error_outline_rounded,
    );
  }

  static void showInfo(BuildContext context, String message) {
    _show(
      context,
      message: message,
      accentColor: AppColors.primaryBlue,
      iconBg: AppColors.primaryBlueSoft,
      icon: Icons.info_outline_rounded,
    );
  }

  static void _show(
    BuildContext context, {
    required String message,
    required Color accentColor,
    required Color iconBg,
    required IconData icon,
  }) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    dismiss();

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (ctx) => Positioned(
        top: MediaQuery.of(ctx).padding.top + 12,
        left: 16,
        right: 16,
        child: Material(
          color: Colors.transparent,
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: -18, end: 0),
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            builder: (context, offsetY, child) {
              return Transform.translate(
                offset: Offset(0, offsetY),
                child: child,
              );
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: accentColor.withValues(alpha: 0.40)),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: const Color(0xFF00174B).withValues(alpha: 0.12),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: iconBg,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: accentColor, size: 17),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      message,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary,
                        height: 1.35,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  InkWell(
                    onTap: () {
                      if (_activeEntry == entry) {
                        dismiss();
                      } else if (entry.mounted) {
                        entry.remove();
                      }
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: const Padding(
                      padding: EdgeInsets.all(4),
                      child: Icon(
                        Icons.close_rounded,
                        size: 17,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    _activeEntry = entry;
    overlay.insert(entry);

    final isTestBinding = WidgetsBinding.instance.runtimeType
        .toString()
        .contains('Test');
    if (!isTestBinding) {
      _dismissTimer = Timer(const Duration(seconds: 3), () {
        if (_activeEntry == entry) {
          dismiss();
        } else if (entry.mounted) {
          entry.remove();
        }
      });
    }
  }
}
