import 'package:flutter/material.dart';
import '../../../core/theme/tera_theme.dart';

/// Footer style variants matching each Modul 1 Stitch screen.
enum AuthFooterVariant {
  ssl,
  isoReset,
  isoOtp,
}

/// Corporate security badge footer displayed below auth cards.
class AuthFooter extends StatelessWidget {
  const AuthFooter({
    super.key,
    required this.variant,
  });

  const AuthFooter.ssl({super.key}) : variant = AuthFooterVariant.ssl;
  const AuthFooter.isoReset({super.key}) : variant = AuthFooterVariant.isoReset;
  const AuthFooter.isoOtp({super.key}) : variant = AuthFooterVariant.isoOtp;

  final AuthFooterVariant variant;

  @override
  Widget build(BuildContext context) {
    switch (variant) {
      case AuthFooterVariant.ssl:
        return Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Icon(
                  Icons.verified_user_outlined,
                  size: 15,
                  color: TeraColors.textMuted,
                ),
                SizedBox(width: 6),
                Text(
                  'Sistem Terenkripsi SSL 256-bit',
                  style: TextStyle(
                    color: TeraColors.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'PT Utama Telekomindo • Divisi Solusi Infrastruktur Nirkabel',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: TeraColors.textLight,
                fontSize: 11.5,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        );

      case AuthFooterVariant.isoReset:
        return Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Icon(
                  Icons.verified_user_outlined,
                  size: 15,
                  color: TeraColors.textMuted,
                ),
                SizedBox(width: 6),
                Text(
                  'SISTEM KEAMANAN ISO 27001',
                  style: TextStyle(
                    color: TeraColors.textMuted,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            const Text(
              '© 2025 PT Utama Telekomindo • Seluruh Hak Cipta Dilindungi',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: TeraColors.textLight,
                fontSize: 11.5,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        );

      case AuthFooterVariant.isoOtp:
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(
              Icons.lock_outline_rounded,
              size: 14,
              color: TeraColors.textLight,
            ),
            SizedBox(width: 6),
            Flexible(
              child: Text(
                'Enkripsi End-to-End ISO 27001 • TERA Cloud Security',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: TeraColors.textMuted,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        );
    }
  }
}

