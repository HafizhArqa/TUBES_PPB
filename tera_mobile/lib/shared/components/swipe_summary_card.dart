import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../core/theme/tera_theme.dart';

/// Data model for a single tab + swipeable highlight slide inside [SwipeSummaryCard].
class SwipeSummaryItem {
  const SwipeSummaryItem({
    required this.tabLabel,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.badgeText,
    required this.icon,
    this.dotColor = const Color(0xFF93C5FD),
    this.badgeIcon,
    this.subtitleIcon,
    this.tabAccentColor,
    this.tabSoftBgColor,
    this.panelColor = TeraColors.actionBlue,
    this.actionText,
    this.onTap,
  });

  final String tabLabel;
  final String title;
  final String value;
  final String subtitle;
  final String badgeText;
  final IconData icon;
  final Color dotColor;
  final IconData? badgeIcon;
  final IconData? subtitleIcon;
  final Color? tabAccentColor;
  final Color? tabSoftBgColor;
  final Color panelColor;
  final String? actionText;
  final VoidCallback? onTap;
}

/// Shared swipeable 4-tab summary card matching Beranda's "Ringkasan Layanan"
/// pattern. Reused across Beranda, Angsuran, and Riwayat & SLA so swipe feel,
/// proportions, icon tiles, and indicators stay 100% consistent.
class SwipeSummaryCard extends StatefulWidget {
  const SwipeSummaryCard({
    super.key,
    required this.headerTitle,
    required this.items,
    this.headerIcon,
    this.headerActionLabel,
    this.onHeaderActionTap,
    this.showTabRow = true,
    this.showDotsIndicator = true,
  });

  final String headerTitle;
  final List<SwipeSummaryItem> items;
  final IconData? headerIcon;
  final String? headerActionLabel;
  final VoidCallback? onHeaderActionTap;
  final bool showTabRow;
  final bool showDotsIndicator;

  @override
  State<SwipeSummaryCard> createState() => _SwipeSummaryCardState();
}

class _SwipeSummaryCardState extends State<SwipeSummaryCard> {
  late final PageController _pageController;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    if (widget.items.isEmpty) return;
    final clamped = index.clamp(0, widget.items.length - 1);
    setState(() => _selectedIndex = clamped);
    if (_pageController.hasClients) {
      _pageController.animateToPage(
        clamped,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    }
  }

  static Color _resolveBadgeForeground(SwipeSummaryItem item) {
    final lower = item.badgeText.toLowerCase();
    final titleLower = item.title.toLowerCase();
    if (lower.contains('kritis') ||
        titleLower.contains('kritis') ||
        lower.contains('habis') ||
        lower.contains('batal') ||
        lower.contains('belum lunas')) {
      return const Color(0xFFDC2626);
    }
    if (lower.contains('belum ada') ||
        lower.contains('segera') ||
        lower.contains('menunggu') ||
        lower.contains('tinggi') ||
        titleLower.contains('tinggi') ||
        (lower.contains('aktif') && titleLower.contains('sisa'))) {
      return const Color(0xFFD97706);
    }
    if (lower.contains('lunas') ||
        lower.contains('aman') ||
        lower.contains('on-site') ||
        lower.contains('selesai') ||
        lower.contains('aktif') ||
        lower.contains('rendah') ||
        titleLower.contains('rendah')) {
      return const Color(0xFF059669);
    }
    return const Color(0xFF1D63ED);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return const SizedBox.shrink();

    final safeIndex = _selectedIndex.clamp(0, widget.items.length - 1);
    final activeItem = widget.items[safeIndex];
    final trailingLabel = widget.headerActionLabel ?? activeItem.actionText;
    final trailingAction = widget.onHeaderActionTap ?? activeItem.onTap;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: TeraColors.cardSurface,
        borderRadius: TeraRadius.cardLargeBorder,
        border: Border.all(color: TeraColors.cardBorder, width: 1),
        boxShadow: TeraShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Header row: Optional icon badge + Title + Right action link
          Padding(
            padding: EdgeInsets.fromLTRB(4, 2, 4, widget.showTabRow ? 12 : 10),
            child: Row(
              children: <Widget>[
                if (widget.headerIcon != null) ...<Widget>[
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: TeraColors.infoSoft,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      widget.headerIcon,
                      size: 15,
                      color: TeraColors.actionBlue,
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    widget.headerTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: TeraFontSize.title,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      color: TeraColors.primaryNavy,
                    ),
                  ),
                ),
                if (trailingLabel != null && trailingAction != null) ...<Widget>[
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: trailingAction,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 2,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            trailingLabel,
                            style: const TextStyle(
                              fontSize: TeraFontSize.description,
                              fontWeight: FontWeight.w700,
                              color: TeraColors.actionBlue,
                            ),
                          ),
                          const SizedBox(width: 2),
                          const Icon(
                            Icons.chevron_right_rounded,
                            size: 16,
                            color: TeraColors.actionBlue,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Optional 4 horizontal interactive icon tabs (used on Beranda; hidden on compact swipers)
          if (widget.showTabRow) ...<Widget>[
            Row(
              children: List<Widget>.generate(widget.items.length, (i) {
                final item = widget.items[i];
                final isSelected = i == safeIndex;
                final accent = item.tabAccentColor ?? TeraColors.actionBlue;
                final softBg = item.tabSoftBgColor ?? TeraColors.infoSoft;
                final inactiveIconBg =
                    item.tabSoftBgColor ?? TeraColors.infoBorder;

                return Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _selectTab(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      height: 74,
                      alignment: Alignment.center,
                      margin: EdgeInsets.only(
                        right: i < widget.items.length - 1 ? 6 : 0,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: isSelected ? softBg : Colors.transparent,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(
                          color: isSelected
                              ? accent.withValues(alpha: 0.22)
                              : Colors.transparent,
                          width: 1,
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: isSelected ? accent : inactiveIconBg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              item.icon,
                              color: isSelected ? Colors.white : accent,
                              size: 19,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            item.tabLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.5,
                              height: 1.2,
                              fontWeight: isSelected
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: isSelected
                                  ? TeraColors.primaryNavy
                                  : TeraColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 12),
          ],

          // Bounded-height swipeable PageView summary slide (anti-overflow / anti-infinite-height)
          SizedBox(
            height: 114,
            child: ScrollConfiguration(
              behavior: ScrollConfiguration.of(context).copyWith(
                dragDevices: const <PointerDeviceKind>{
                  PointerDeviceKind.touch,
                  PointerDeviceKind.mouse,
                  PointerDeviceKind.trackpad,
                },
              ),
              child: PageView.builder(
                controller: _pageController,
                itemCount: widget.items.length,
                onPageChanged: (i) => setState(() => _selectedIndex = i),
                itemBuilder: (context, index) {
                  final item = widget.items[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(18),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: item.onTap,
                        child: Ink(
                          decoration: BoxDecoration(
                            color: item.panelColor,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: <Widget>[
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: <Widget>[
                                    Flexible(
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: <Widget>[
                                          Icon(
                                            item.icon,
                                            size: 14,
                                            color: Colors.white.withValues(
                                              alpha: 0.9,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Flexible(
                                            child: Text(
                                              item.title,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: TeraFontSize.description,
                                                fontWeight: FontWeight.w600,
                                                color: Colors.white.withValues(
                                                  alpha: 0.88,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Builder(
                                      builder: (_) {
                                        final badgeFg =
                                            _resolveBadgeForeground(item);
                                        return Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 9,
                                            vertical: 3.5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius: TeraRadius.pillBorder,
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: <Widget>[
                                              if (item.badgeIcon !=
                                                  null) ...<Widget>[
                                                Icon(
                                                  item.badgeIcon,
                                                  size: 11,
                                                  color: badgeFg,
                                                ),
                                                const SizedBox(width: 4),
                                              ],
                                              Text(
                                                item.badgeText,
                                                style: TextStyle(
                                                  color: badgeFg,
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: <Widget>[
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: <Widget>[
                                          FittedBox(
                                            fit: BoxFit.scaleDown,
                                            alignment: Alignment.centerLeft,
                                            child: Text(
                                              item.value,
                                              maxLines: 1,
                                              style: TeraTextStyles.kpiValue(
                                                fontSize: 22.5,
                                                fontWeight: FontWeight.w800,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Row(
                                            children: <Widget>[
                                              if (item.subtitleIcon !=
                                                  null) ...<Widget>[
                                                Icon(
                                                  item.subtitleIcon,
                                                  size: 12.5,
                                                  color: Colors.white
                                                      .withValues(alpha: 0.85),
                                                ),
                                                const SizedBox(width: 4),
                                              ],
                                              Expanded(
                                                child: Text(
                                                  item.subtitle,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: TeraFontSize.description,
                                                    color: Colors.white
                                                        .withValues(
                                                          alpha: 0.82,
                                                        ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (item.onTap != null) ...<Widget>[
                                      const SizedBox(width: 10),
                                      const Icon(
                                        Icons.chevron_right_rounded,
                                        color: Colors.white,
                                        size: 22,
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          // Subtle swipe page indicator dots
          if (widget.showDotsIndicator && widget.items.length > 1) ...<Widget>[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List<Widget>.generate(widget.items.length, (i) {
                final active = i == safeIndex;
                return GestureDetector(
                  onTap: () => _selectTab(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: active ? 18 : 5,
                    height: 4.5,
                    decoration: BoxDecoration(
                      color: active
                          ? TeraColors.actionBlue
                          : TeraColors.textMuted.withValues(alpha: 0.32),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                );
              }),
            ),
          ],
        ],
      ),
    );
  }
}
