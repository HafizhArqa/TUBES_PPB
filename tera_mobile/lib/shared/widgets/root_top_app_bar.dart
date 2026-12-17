import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/state/auth_store.dart';
import '../../core/state/badge_store.dart';
import '../../core/state/company_store.dart';
import '../../core/theme/tera_theme.dart';
import '../../models/app_state.dart' show AppState;
import '../overlays/account_sheet.dart';
import '../overlays/notification_sheet.dart';

/// Shared unified Top App Bar across all root tabs (Beranda, Unit, Keranjang,
/// Angsuran, Riwayat) matching Beranda's exact layout:
/// - Left: Circular Profile Avatar (`JK`) -> Account & Multi-PT Switcher sheet
/// - Next to Avatar: App & company caption (`TERA • <Active PT>`) + Account Name
/// - Right: Notification bell button with live unread badge -> Notification sheet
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
  Size get preferredSize => const Size.fromHeight(68);

  static String _initialsFromName(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'JK';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final unreadCount = context.watch<BadgeStore>().unreadNotifCount;
    final user = context.watch<AuthStore>().user;
    final appState = context.watch<AppState>();
    final activeCompany = context.watch<CompanyStore>().activePelanggan;
    final picName = user?.nama ?? appState.picName;
    final initials = _initialsFromName(picName);
    final companyName =
        activeCompany?.namaPerusahaan ?? appState.companyName;

    return AppBar(
      automaticallyImplyLeading: false,
      systemOverlayStyle: SystemUiOverlayStyle.dark,
      backgroundColor: TeraColors.pageBackground,
      foregroundColor: TeraColors.textPrimary,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: 68,
      titleSpacing: 16,
      title: Row(
        children: <Widget>[
          // Left: Circular Profile Avatar -> Account Quick Menu & Multi-PT Switcher
          Semantics(
            button: true,
            label: 'Menu akun $picName dan ganti perusahaan',
            child: Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              child: InkWell(
                onTap: onAvatarTap ?? () => showAccountQuickMenuSheet(context),
                customBorder: const CircleBorder(),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: TeraColors.brandGradient,
                    boxShadow: TeraShadows.primaryGlow,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    initials,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),

          // Right beside Avatar: App/Company name above + Account PIC name below
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: TeraColors.infoSoft,
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: const Icon(
                        Icons.cell_tower_rounded,
                        size: 11,
                        color: TeraColors.actionBlue,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        'TERA • $companyName',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: TeraColors.textSecondary,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  picName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                    color: TeraColors.textPrimary,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: <Widget>[
        // Right: Circular white notification bell with soft shadow + live unread badge
        Center(
          child: Semantics(
            button: true,
            label: unreadCount > 0
                ? 'Notifikasi, $unreadCount belum dibaca'
                : 'Notifikasi',
            child: Stack(
              clipBehavior: Clip.none,
              children: <Widget>[
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: TeraColors.cardSurface,
                    shape: BoxShape.circle,
                    border: Border.all(color: TeraColors.cardBorder),
                    boxShadow: TeraShadows.soft,
                  ),
                  child: Material(
                    color: Colors.transparent,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap:
                          onBellTap ?? () => showNotificationBellSheet(context),
                      customBorder: const CircleBorder(),
                      child: const Icon(
                        Icons.notifications_none_rounded,
                        color: TeraColors.textPrimary,
                        size: 21,
                      ),
                    ),
                  ),
                ),
                if (unreadCount > 0)
                  Positioned(
                    top: -2,
                    right: -2,
                    child: Container(
                      constraints: const BoxConstraints(
                        minWidth: 19,
                        minHeight: 19,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: TeraColors.danger,
                        borderRadius: TeraRadius.pillBorder,
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        unreadCount > 99 ? '99+' : '$unreadCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          height: 1.1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 16),
      ],
    );
  }
}
