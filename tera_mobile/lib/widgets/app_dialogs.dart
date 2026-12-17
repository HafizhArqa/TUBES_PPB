import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../constants/app_colors.dart';
import '../core/api/tera_repository.dart';
import '../core/router/app_router.dart';
import '../core/state/auth_store.dart';
import '../core/state/tera_sync_service.dart';
import '../core/state/toast_store.dart';
import '../models/app_state.dart';

// Toast notifikasi melayang di atas layar (terpadu via ToastStore)

void showFlashToast(
  BuildContext context,
  String message, {
  bool isSuccess = true,
}) {
  if (isSuccess) {
    ToastStore.showSuccess(context, message);
  } else {
    ToastStore.showError(context, message);
  }
}

// Popup konfirmasi saat user mau keluar dari akun
class LogoutConfirmDialog extends StatelessWidget {
  const LogoutConfirmDialog({super.key});

  static void show(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => const LogoutConfirmDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final company = AppState.instance.companyName;
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 26, 22, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                color: AppColors.redSoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.logout_rounded,
                color: AppColors.redDanger,
                size: 26,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Keluar dari Portal Klien?',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Sesi Anda pada akun $company akan diakhiri. Pastikan pengajuan aktif telah tersimpan.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textPrimary,
                      side: const BorderSide(color: AppColors.border),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Batal',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      final rootNav = Navigator.of(context, rootNavigator: true);
                      TeraRepository? repo;
                      try {
                        repo = Provider.of<TeraRepository>(context, listen: false);
                      } catch (_) {
                        repo = null;
                      }
                      if (repo != null) {
                        await TeraSyncService.signOutAll(context);
                      } else {
                        AuthStore.instance.logout();
                      }
                      if (rootNav.mounted) {
                        rootNav.pushNamedAndRemoveUntil(
                          AppRoutes.login,
                          (_) => false,
                        );
                        showFlashToast(
                          rootNav.context,
                          'Anda berhasil keluar dari sesi.',
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.redDanger,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Ya, Keluar',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
