import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/app_colors.dart';
import '../core/state/auth_store.dart';
import '../core/state/badge_store.dart';
import '../core/state/company_store.dart';
import '../models/app_state.dart';
import '../screens/notification_screen.dart';
import '../screens/profile_screen.dart';

/// Solid flat-blue sticky top header shared across root tabs (Beranda, Unit,
/// Keranjang, Angsuran, Riwayat):
/// - Solid flat corporate blue background (no gradient)
/// - Left: circular user avatar showing text initials (or user icon fallback)
/// - Center: TERA brand mark + title + active company subtitle
/// - Right: notification bell icon with live red badge
/// - Optional [bottomContent] for a rounded white pill search bar inside the header
class TeraBrandHeader extends StatelessWidget {
  const TeraBrandHeader({
    super.key,
    this.bottomContent,
    this.onAvatarTap,
    this.onBellTap,
  });

  final Widget? bottomContent;
  final VoidCallback? onAvatarTap;
  final VoidCallback? onBellTap;

  static const Color headerColor = AppColors.primaryBlue;

  static String _resolveInitials(String rawName) {
    final parts = rawName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    // Safely read optional Modul 4 providers when mounted inside MultiProvider,
    // while remaining 100% compatible with standalone widget tests.
    BadgeStore? badgeStore;
    AuthStore? authStore;
    CompanyStore? companyStore;
    try {
      badgeStore = context.watch<BadgeStore>();
    } catch (_) {}
    try {
      authStore = context.watch<AuthStore>();
    } catch (_) {}
    try {
      companyStore = context.watch<CompanyStore>();
    } catch (_) {}

    return ListenableBuilder(
      listenable: AppState.instance,
      builder: (context, _) {
        final state = AppState.instance;
        final picName = (authStore?.user?.nama ?? state.picName).trim();
        final initials = _resolveInitials(picName);
        final companyName =
            (companyStore?.activePelanggan?.namaPerusahaan ?? state.companyName)
                .trim();
        final unreadCount = badgeStore != null
            ? badgeStore.unreadNotifCount
            : state.unreadNotificationCount;

        final topStatusSpan =
            math.max(MediaQuery.of(context).padding.top, 26.0) + 10.0;

        return ColoredBox(
          color: headerColor,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              topStatusSpan,
              16,
              bottomContent != null ? 16 : 14,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                SizedBox(
                  height: 46,
                  child: Stack(
                    alignment: Alignment.center,
                    children: <Widget>[
                      // Center: TERA brand logo + bold title + company subtitle
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 54),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Container(
                                  width: 28,
                                  height: 28,
                                  padding: const EdgeInsets.all(4.5),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                    boxShadow: <BoxShadow>[
                                      BoxShadow(
                                        color: const Color(0xFF0B1C38)
                                            .withValues(alpha: 0.14),
                                        blurRadius: 6,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Image.asset(
                                    'assets/images/tera_logo.png',
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, _, _) => const Icon(
                                      Icons.cell_tower_rounded,
                                      size: 16,
                                      color: AppColors.primaryBlue,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 7),
                                const Text(
                                  'TERA',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.5,
                                    height: 1.05,
                                  ),
                                ),
                              ],
                            ),
                            if (companyName.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                'Portal Klien • $companyName',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.88),
                                  fontSize: AppFontSize.description,
                                  fontWeight: FontWeight.w500,
                                  height: 1.1,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),

                      // Left: Circular user avatar (text initials or user icon)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Semantics(
                          button: true,
                          label: 'Profil akun $picName',
                          child: Material(
                            color: const Color(0xFFDBEAFE),
                            shape: const CircleBorder(),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap:
                                  onAvatarTap ??
                                  () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => const ProfileScreen(),
                                      ),
                                    );
                                  },
                              customBorder: const CircleBorder(),
                              child: Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.85),
                                    width: 1.5,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: initials.isNotEmpty
                                    ? Text(
                                        initials,
                                        style: const TextStyle(
                                          color: AppColors.primaryBlueDark,
                                          fontSize: AppFontSize.subtitle,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.2,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.person_rounded,
                                        color: AppColors.primaryBlueDark,
                                        size: 21,
                                      ),
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Right: Notification bell icon + red unread badge
                      Align(
                        alignment: Alignment.centerRight,
                        child: Semantics(
                          button: true,
                          label: unreadCount > 0
                              ? 'Notifikasi, $unreadCount belum dibaca'
                              : 'Notifikasi',
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: <Widget>[
                              Material(
                                color: Colors.white.withValues(alpha: 0.16),
                                shape: const CircleBorder(),
                                clipBehavior: Clip.antiAlias,
                                child: InkWell(
                                  onTap:
                                      onBellTap ??
                                      () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                const NotificationScreen(),
                                          ),
                                        );
                                      },
                                  customBorder: const CircleBorder(),
                                  child: const SizedBox(
                                    width: 40,
                                    height: 40,
                                    child: Icon(
                                      Icons.notifications_none_rounded,
                                      color: Colors.white,
                                      size: 22,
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
                                      minWidth: 18,
                                      minHeight: 18,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4.5,
                                      vertical: 1.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.redDanger,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 1.5,
                                      ),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      unreadCount > 99 ? '99+' : '$unreadCount',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 9,
                                        fontWeight: FontWeight.w800,
                                        height: 1.0,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (bottomContent != null) ...<Widget>[
                  const SizedBox(height: 14),
                  bottomContent!,
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Curved rounded-top content sheet placed directly below the sticky solid-blue
/// [TeraBrandHeader] or [TeraSubPageHeader], creating a clean curved boundary
/// while content scrolls.
class TeraCurvedContentSheet extends StatelessWidget {
  const TeraCurvedContentSheet({
    super.key,
    required this.child,
    this.backgroundColor = AppColors.scaffoldBg,
    this.topRadius = 26.0,
  });

  final Widget child;
  final Color backgroundColor;
  final double topRadius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.vertical(top: Radius.circular(topRadius)),
      ),
      child: child,
    );
  }
}

/// Sticky flat solid-blue header for secondary/profile pages so Profile,
/// Edit PIC, Edit Company, Security, and Help screens match the Dashboard's
/// exact solid-blue header + curved content sheet language.
class TeraSubPageHeader extends StatelessWidget {
  const TeraSubPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.onBack,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final VoidCallback? onBack;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final topStatusSpan =
        math.max(MediaQuery.of(context).padding.top, 26.0) + 10.0;

    return ColoredBox(
      color: TeraBrandHeader.headerColor,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, topStatusSpan, 16, 14),
        child: SizedBox(
          height: 44,
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: trailing != null ? 86 : 54,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: AppFontSize.title,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                        height: 1.15,
                      ),
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.86),
                          fontSize: AppFontSize.description,
                          fontWeight: FontWeight.w500,
                          height: 1.1,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: Semantics(
                  button: true,
                  label: 'Kembali',
                  child: Material(
                    color: Colors.white.withValues(alpha: 0.16),
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: onBack ?? () => Navigator.of(context).maybePop(),
                      customBorder: const CircleBorder(),
                      child: const SizedBox(
                        width: 40,
                        height: 40,
                        child: Icon(
                          Icons.arrow_back_rounded,
                          color: Colors.white,
                          size: 21,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (trailing != null)
                Align(alignment: Alignment.centerRight, child: trailing!),
            ],
          ),
        ),
      ),
    );
  }
}
