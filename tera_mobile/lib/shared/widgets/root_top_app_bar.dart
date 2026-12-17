import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../constants/app_colors.dart';
import '../../screens/profile_screen.dart';
import '../../widgets/tera_brand_header.dart';
import '../overlays/notification_sheet.dart';

/// Shared unified solid-blue Top App Bar across Modul 4 root tabs (Angsuran,
/// Riwayat) using the exact same flat-blue header design & ProfileScreen link
/// as Beranda/Unit/Keranjang:
/// - Left: circular user initials avatar -> ProfileScreen (same as Dashboard)
/// - Center: TERA brand mark + title + active company subtitle
/// - Right: notification bell with live unread badge -> Notification sheet
class RootTopAppBar extends StatelessWidget implements PreferredSizeWidget {
  const RootTopAppBar({
    super.key,
    this.title,
    this.onBellTap,
    this.onQuickProfileTap,
    this.onAvatarTap,
  });

  /// Kept optional for backward compatibility.
  final String? title;
  final VoidCallback? onBellTap;
  final VoidCallback? onQuickProfileTap;
  final VoidCallback? onAvatarTap;

  @override
  Size get preferredSize => const Size.fromHeight(94);

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Material(
        color: AppColors.primaryBlue,
        child: TeraBrandHeader(
          onAvatarTap:
              onAvatarTap ??
              () {
                Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => const ProfileScreen(),
                  ),
                );
              },
          onBellTap: onBellTap ?? () => showNotificationBellSheet(context),
        ),
      ),
    );
  }
}
