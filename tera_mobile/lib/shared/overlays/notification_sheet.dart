import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_models.dart';
import '../../core/api/tera_repository.dart';
import '../../core/state/badge_store.dart';
import '../../core/state/company_store.dart';
import '../../core/theme/tera_theme.dart';
import '../../core/utils/date_formatter.dart';
import '../components/bottom_sheet_frame.dart';
import 'help_sheet.dart';

/// Notification & Reminders bottom sheet (Marta Clean Look with segmented tabs).
Future<void> showNotificationBellSheet(BuildContext context) {
  return showTeraBottomSheet<void>(
    context: context,
    builder: (_) => const NotificationBellBottomSheet(),
  );
}

class NotificationBellBottomSheet extends StatefulWidget {
  const NotificationBellBottomSheet({super.key});

  @override
  State<NotificationBellBottomSheet> createState() =>
      _NotificationBellBottomSheetState();
}

class _NotificationBellBottomSheetState
    extends State<NotificationBellBottomSheet> {
  List<NotificationItemDto> _items = const <NotificationItemDto>[];
  bool _isLoading = true;
  int _selectedTab = 0; // 0 = Semua, 1 = Belum Dibaca

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    final companyId = context.read<CompanyStore>().activePelanggan?.idPelanggan;
    if (companyId == null) {
      if (mounted) {
        setState(() {
          _items = const <NotificationItemDto>[];
          _isLoading = false;
        });
      }
      return;
    }

    final repo = context.read<TeraRepository>();
    final data = await repo.getNotifications(companyId);
    if (!mounted) return;
    setState(() {
      _items = data;
      _isLoading = false;
    });
  }

  Future<void> _openNotification(NotificationItemDto item) async {
    final repo = context.read<TeraRepository>();
    final badgeStore = context.read<BadgeStore>();
    final rootNav = Navigator.of(context, rootNavigator: true);
    final navigator = Navigator.of(context);

    if (!item.isRead) {
      await repo.markNotificationRead(item.id);
      badgeStore.decrementUnreadNotif();
    }

    if (navigator.canPop()) {
      navigator.pop();
    }

    if (rootNav.mounted) {
      rootNav.pushNamed(item.targetRoute);
    }
  }

  Future<void> _markAllRead() async {
    final companyId = context.read<CompanyStore>().activePelanggan?.idPelanggan;
    if (companyId == null) return;
    final repo = context.read<TeraRepository>();
    final badgeStore = context.read<BadgeStore>();

    await repo.markAllNotificationsRead(companyId);
    badgeStore.markAllNotifRead();
    await _loadNotifications();
  }

  @override
  Widget build(BuildContext context) {
    final unreadCount = context.watch<BadgeStore>().unreadNotifCount;
    final companyName =
        context.watch<CompanyStore>().activePelanggan?.namaPerusahaan;
    final filtered = _selectedTab == 1
        ? _items.where((n) => !n.isRead).toList()
        : _items;

    return BottomSheetFrame(
      title: 'Notifikasi',
      subtitle: companyName,
      titleIcon: Icons.notifications_none_rounded,
      headerAction: unreadCount > 0
          ? TextButton(
              onPressed: _markAllRead,
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 36),
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: const Text(
                'Tandai dibaca',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            )
          : null,
      contentPadding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // Marta-style segmented filter pill (Semua / Belum Dibaca)
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: TeraColors.pageBackground,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: TeraColors.border),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: _SegmentTab(
                    label: 'Semua',
                    count: _items.length,
                    isSelected: _selectedTab == 0,
                    onTap: () => setState(() => _selectedTab = 0),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: _SegmentTab(
                    label: 'Belum Dibaca',
                    count: unreadCount,
                    highlightBadge: unreadCount > 0,
                    isSelected: _selectedTab == 1,
                    onTap: () => setState(() => _selectedTab = 1),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          if (_isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2.2)),
            )
          else if (filtered.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: const BoxDecoration(
                      color: TeraColors.successSoft,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.done_all_rounded,
                      size: 32,
                      color: TeraColors.success,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _selectedTab == 1
                        ? 'Semua notifikasi sudah dibaca'
                        : 'Belum ada notifikasi baru',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Pengingat tagihan, penawaran, dan progres SLA akan tampil di sini.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (_selectedTab == 1 && _items.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 14),
                    OutlinedButton(
                      onPressed: () => setState(() => _selectedTab = 0),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 40),
                        foregroundColor: TeraColors.actionBlue,
                        side: const BorderSide(color: TeraColors.actionBlue),
                      ),
                      child: const Text('Lihat Semua Notifikasi'),
                    ),
                  ],
                ],
              ),
            )
          else
            for (var i = 0; i < filtered.length; i++) ...<Widget>[
              _NotificationTile(
                item: filtered[i],
                onActionTap: () => _openNotification(filtered[i]),
                onHelpTap: () {
                  final rootNav = Navigator.of(context, rootNavigator: true);
                  Navigator.of(context).pop();
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (rootNav.mounted) {
                      showPusatBantuanSheet(rootNav.context);
                    }
                  });
                },
              ),
              if (i < filtered.length - 1) const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }
}

class _SegmentTab extends StatelessWidget {
  const _SegmentTab({
    required this.label,
    required this.count,
    required this.isSelected,
    required this.onTap,
    this.highlightBadge = false,
  });

  final String label;
  final int count;
  final bool isSelected;
  final VoidCallback onTap;
  final bool highlightBadge;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 10),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: isSelected ? TeraShadows.soft : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected
                      ? TeraColors.textPrimary
                      : TeraColors.textSecondary,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: highlightBadge
                    ? (isSelected ? TeraColors.actionBlue : TeraColors.infoSoft)
                    : TeraColors.border,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: highlightBadge
                      ? (isSelected ? Colors.white : TeraColors.actionBlue)
                      : TeraColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    required this.item,
    required this.onActionTap,
    required this.onHelpTap,
  });

  final NotificationItemDto item;
  final VoidCallback onActionTap;
  final VoidCallback onHelpTap;

  @override
  Widget build(BuildContext context) {
    final style = _resolveStyle(item.type);

    return Material(
      color: item.isRead ? Colors.white : const Color(0xFFF3F8FF),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onActionTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: item.isRead
                  ? TeraColors.border
                  : TeraColors.actionBlue.withValues(alpha: 0.22),
            ),
            boxShadow: TeraShadows.soft,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: style.iconBg,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(style.icon, color: style.accent, size: 20),
                  ),
                  if (!item.isRead)
                    Positioned(
                      top: -2,
                      right: -2,
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: TeraColors.actionBlue,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: style.iconBg,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              style.badgeLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: style.accent,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          DateFormatter.formatRelative(item.createdAt),
                          style: const TextStyle(
                            fontSize: 11,
                            color: TeraColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.title,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: item.isRead
                            ? FontWeight.w600
                            : FontWeight.w700,
                        color: TeraColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.body,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: TeraColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (item.type == NotificationType.tagihan)
                      Row(
                        children: <Widget>[
                          ElevatedButton(
                            onPressed: onActionTap,
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(0, 34),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 6,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(9),
                              ),
                            ),
                            child: Text(
                              item.ctaLabel,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Semantics(
                            button: true,
                            label: 'Hubungi admin via WhatsApp',
                            child: SizedBox(
                              width: 34,
                              height: 34,
                              child: OutlinedButton(
                                onPressed: onHelpTap,
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(34, 34),
                                  padding: EdgeInsets.zero,
                                  backgroundColor: TeraColors.successSoft,
                                  foregroundColor: TeraColors.successDark,
                                  side: BorderSide.none,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(9),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.chat_outlined,
                                  size: 16,
                                ),
                              ),
                            ),
                          ),
                        ],
                      )
                    else
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            item.ctaLabel,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: TeraColors.actionBlue,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            size: 15,
                            color: TeraColors.actionBlue,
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
    );
  }

  static _NotifCardStyle _resolveStyle(NotificationType type) {
    return switch (type) {
      NotificationType.penawaran => const _NotifCardStyle(
        badgeLabel: 'Penawaran',
        iconBg: TeraColors.infoSoft,
        accent: TeraColors.actionBlue,
        icon: Icons.description_outlined,
      ),
      NotificationType.tagihan => const _NotifCardStyle(
        badgeLabel: 'Tagihan',
        iconBg: TeraColors.warningSoft,
        accent: TeraColors.warningDark,
        icon: Icons.account_balance_wallet_outlined,
      ),
      NotificationType.sla => const _NotifCardStyle(
        badgeLabel: 'Layanan SLA',
        iconBg: TeraColors.successSoft,
        accent: TeraColors.successDark,
        icon: Icons.verified_user_outlined,
      ),
      NotificationType.info => const _NotifCardStyle(
        badgeLabel: 'Info Sistem',
        iconBg: TeraColors.infoSoft,
        accent: TeraColors.actionBlue,
        icon: Icons.notifications_active_outlined,
      ),
    };
  }
}

class _NotifCardStyle {
  const _NotifCardStyle({
    required this.badgeLabel,
    required this.iconBg,
    required this.accent,
    required this.icon,
  });

  final String badgeLabel;
  final Color iconBg;
  final Color accent;
  final IconData icon;
}
