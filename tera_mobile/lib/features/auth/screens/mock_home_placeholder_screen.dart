import 'package:flutter/material.dart';
import '../../../core/router/app_router.dart';
import '../../../core/state/auth_store.dart';
import '../../../core/state/toast_store.dart';
import '../../../core/theme/tera_theme.dart';
import '../models/auth_models.dart';
import '../widgets/auth_brand_header.dart';
import '../widgets/auth_card_container.dart';

/// Temporary `/home` placeholder screen for verifying Modul 1 end-to-end UI flow
/// before Modul 2 (Core Shell, Beranda & Profil) is merged.
class MockHomePlaceholderScreen extends StatelessWidget {
  const MockHomePlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = AuthStore.instance.user;

    return Scaffold(
      backgroundColor: TeraColors.surfaceBg,
      appBar: AppBar(
        backgroundColor: TeraColors.navy,
        foregroundColor: Colors.white,
        centerTitle: false,
        title: Row(
          children: [
            const TeraLogoMark(
              size: 32,
              backgroundColor: Colors.white,
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'TERA',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                  ),
                ),
                Text(
                  'Portal Klien • Preview Modul 1',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.white70,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: TeraColors.navy,
                      borderRadius: BorderRadius.circular(TeraRadius.card),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: TeraColors.primaryBlue,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Text(
                            'SESI MOCK AKTIF',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Selamat datang, ${user?.nama ?? 'Klien TERA'}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Halaman ini adalah placeholder sementara untuk menguji alur Modul 1 (Biru) sebelum integrasi ke Beranda (Modul 2).',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12.5,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  AuthCardContainer(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Data Sesi Mock (AuthStore)',
                          style: TextStyle(
                            color: TeraColors.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _InfoRow(
                          label: 'PIC',
                          value: user?.nama ?? '-',
                        ),
                        _InfoRow(
                          label: 'Perusahaan',
                          value: user?.namaPerusahaan ?? '-',
                        ),
                        _InfoRow(
                          label: 'Email',
                          value: user?.email ?? '-',
                        ),
                        _InfoRow(
                          label: 'WhatsApp',
                          value: user?.nomorWhatsapp ?? '-',
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () {
                              AuthStore.instance.logout();
                              ToastStore.showInfo(
                                context,
                                'Sesi keluar berhasil disimulasikan.',
                              );
                              Navigator.of(context).pushNamedAndRemoveUntil(
                                AppRoutes.login,
                                (route) => false,
                              );
                            },
                            icon: const Icon(Icons.logout_rounded, size: 18),
                            label: const Text('Simulasi Keluar (Logout)'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: TeraColors.danger,
                              side: const BorderSide(color: TeraColors.danger),
                              minimumSize: const Size.fromHeight(46),
                              shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(TeraRadius.button),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  AuthCardContainer(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Pratinjau Cepat Layar Modul 1',
                          style: TextStyle(
                            color: TeraColors.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _ShortcutChip(
                              label: '1. Splash',
                              onTap: () => Navigator.of(context)
                                  .pushNamed(AppRoutes.splash),
                            ),
                            _ShortcutChip(
                              label: '2. Daftar',
                              onTap: () => Navigator.of(context)
                                  .pushNamed(AppRoutes.register),
                            ),
                            _ShortcutChip(
                              label: '3. Lupa Sandi',
                              onTap: () => Navigator.of(context)
                                  .pushNamed(AppRoutes.forgotPassword),
                            ),
                            _ShortcutChip(
                              label: '4. OTP (6-Digit)',
                              onTap: () => Navigator.of(context).pushNamed(
                                AppRoutes.verifyOtp,
                                arguments: const VerifyOtpArgs(
                                  mode: OtpMode.register,
                                  email: 'jack.karabiner@karyanusantara.co.id',
                                ),
                              ),
                            ),
                            _ShortcutChip(
                              label: '4b. Sandi Baru',
                              onTap: () => Navigator.of(context).pushNamed(
                                AppRoutes.resetPassword,
                                arguments: const ResetPasswordArgs(
                                  email: 'jack.karabiner@karyanusantara.co.id',
                                  token: 'mock-preview-token',
                                ),
                              ),
                            ),
                            _ShortcutChip(
                              label: '5. Login',
                              onTap: () => Navigator.of(context)
                                  .pushNamed(AppRoutes.login),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: const TextStyle(
                color: TeraColors.textMuted,
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: TeraColors.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShortcutChip extends StatelessWidget {
  const _ShortcutChip({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      onPressed: onTap,
      backgroundColor: TeraColors.softBlueBg,
      side: const BorderSide(color: TeraColors.softBluePill),
      label: Text(
        label,
        style: const TextStyle(
          color: TeraColors.primaryBlueDark,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

