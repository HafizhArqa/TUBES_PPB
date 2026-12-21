import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api/tera_repository.dart';
import '../../core/router/app_router.dart';
import '../../core/state/auth_store.dart';
import '../../core/state/badge_store.dart';
import '../../core/state/company_store.dart';
import '../../core/state/tera_sync_service.dart';
import '../../core/state/toast_store.dart';
import '../../core/theme/tera_theme.dart';

/// Centered Logout Confirmation Dialog (Marta Clean Look).
Future<bool?> showLogoutConfirmationDialog(BuildContext context) {
  return showDialog<bool>(
    context: context,
    useRootNavigator: true,
    barrierColor: const Color(0x800F172A),
    builder: (_) => const LogoutConfirmationDialog(),
  );
}

class LogoutConfirmationDialog extends StatefulWidget {
  const LogoutConfirmationDialog({super.key});

  @override
  State<LogoutConfirmationDialog> createState() =>
      _LogoutConfirmationDialogState();
}

class _LogoutConfirmationDialogState extends State<LogoutConfirmationDialog> {
  bool _isLoggingOut = false;

  Future<void> _confirmLogout() async {
    if (_isLoggingOut) return;
    setState(() => _isLoggingOut = true);

    TeraRepository? repo;
    try {
      repo = Provider.of<TeraRepository>(context, listen: false);
    } catch (_) {
      repo = null;
    }
    final authStore = context.read<AuthStore>();
    final companyStore = context.read<CompanyStore>();
    final badgeStore = context.read<BadgeStore>();
    final navigator = Navigator.of(context, rootNavigator: true);

    if (repo != null && repo.isLiveBackend) {
      await TeraSyncService.signOutAll(context);
    } else {
      authStore.logout();
      companyStore.clear();
      badgeStore.reset();
    }

    if (navigator.mounted) {
      navigator.pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
      ToastStore.showInfo(
        navigator.context,
        'Sesi Anda telah diakhiri dengan aman.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final companyName =
        context.watch<CompanyStore>().activePelanggan?.namaPerusahaan ??
        'Portal Klien TERA';

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      backgroundColor: TeraColors.cardSurface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: TeraRadius.dialogBorder),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 26, 22, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ExcludeSemantics(
              child: Container(
                width: 56,
                height: 56,
                decoration: const BoxDecoration(
                  color: TeraColors.dangerSoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.logout_rounded,
                  size: 26,
                  color: TeraColors.danger,
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Keluar dari Portal Klien?',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.25,
                color: TeraColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text.rich(
              TextSpan(
                text: 'Sesi Anda pada akun ',
                children: <InlineSpan>[
                  TextSpan(
                    text: companyName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: TeraColors.textPrimary,
                    ),
                  ),
                  const TextSpan(
                    text:
                        ' akan diakhiri. Pastikan pengajuan aktif telah tersimpan.',
                  ),
                ],
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: TeraColors.textSecondary,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 22),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton(
                    onPressed: _isLoggingOut
                        ? null
                        : () => Navigator.of(context).pop(false),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 46),
                    ),
                    child: const Text('Batal'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isLoggingOut ? null : _confirmLogout,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: TeraColors.danger,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 46),
                    ),
                    child: _isLoggingOut
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Ya, Keluar'),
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
