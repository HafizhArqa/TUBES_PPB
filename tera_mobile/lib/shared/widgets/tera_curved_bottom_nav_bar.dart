import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';

/// Item descriptor for [TeraCurvedBottomNavBar].
class TeraNavBarItem {
  const TeraNavBarItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    this.badgeCount = 0,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final int badgeCount;
}

/// Clean borderless pure-white bottom navigation bar with transparent overflow
/// above the rounded top edge so scrolling content flows behind the floating
/// solid-blue active circle without any grey strip or clipping.
class TeraCurvedBottomNavBar extends StatelessWidget {
  const TeraCurvedBottomNavBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
    this.canvasBackgroundColor = Colors.transparent,
  });

  final List<TeraNavBarItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;
  final Color canvasBackgroundColor;

  /// Extra transparent space above the protruding circle so neither the top
  /// edge nor its soft blue glow or badge ever clips.
  static const double topHeadroom = 14.0;
  static const double circleProtrusion = 20.0;
  static const double transparentTopHeight = topHeadroom + circleProtrusion;
  static const double barSurfaceHeight = 68.0;

  static const double _circleDiameter = 58.0;
  static const double _circleRadius = _circleDiameter / 2;
  static const Color _inactiveColor = Color(0xFF64748B);

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewPadding.bottom;
    final totalHeight = transparentTopHeight + barSurfaceHeight + bottomInset;

    return ColoredBox(
      color: canvasBackgroundColor,
      child: SizedBox(
        height: totalHeight,
        width: double.infinity,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final itemCount = items.length;
            final itemWidth = itemCount > 0 ? width / itemCount : width;

            return TweenAnimationBuilder<double>(
              tween: Tween<double>(end: currentIndex.toDouble()),
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              builder: (context, animatedIndex, _) {
                final centerX = itemWidth * (animatedIndex + 0.5);

                return Stack(
                  clipBehavior: Clip.none,
                  children: <Widget>[
                    // 1. Borderless pure-white bar with rounded top corners & soft upward shadow
                    Positioned(
                      left: 0,
                      right: 0,
                      top: transparentTopHeight,
                      bottom: 0,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(22),
                          ),
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: const Color(0xFF0F172A).withValues(
                                alpha: 0.08,
                              ),
                              blurRadius: 18,
                              offset: const Offset(0, -3),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // 2. Compact subtle blue glow cushion tucked tightly beneath the floating circle
                    Positioned(
                      left: centerX - 19,
                      top: topHeadroom + _circleDiameter - 7,
                      width: 38,
                      height: 10,
                      child: IgnorePointer(
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.primaryBlue.withValues(
                              alpha: 0.14,
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),

                    // 3. Floating solid-blue active circle (with full headroom above so it never clips)
                    Positioned(
                      left: centerX - _circleRadius,
                      top: topHeadroom,
                      width: _circleDiameter,
                      height: _circleDiameter,
                      child: IgnorePointer(
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.primaryBlue,
                            boxShadow: <BoxShadow>[
                              BoxShadow(
                                color: AppColors.primaryBlue.withValues(
                                  alpha: 0.28,
                                ),
                                blurRadius: 12,
                                spreadRadius: 0,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // 4. Interactive tab slots (active icon inside floating circle, all labels aligned on white bar)
                    Positioned.fill(
                      bottom: bottomInset,
                      child: Row(
                        children: List<Widget>.generate(itemCount, (index) {
                          final item = items[index];
                          final isActive = index == currentIndex;

                          return Expanded(
                            child: Semantics(
                              selected: isActive,
                              button: true,
                              label: item.label,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => onTap(index),
                                child: isActive
                                    ? _buildActiveTabContent(item)
                                    : _buildInactiveTabContent(item),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildActiveTabContent(TeraNavBarItem item) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: <Widget>[
        // Crisp white icon centered inside the floating blue circle
        Positioned(
          top: topHeadroom,
          width: _circleDiameter,
          height: _circleDiameter,
          child: Center(
            child: Icon(
              item.activeIcon,
              size: 27,
              color: Colors.white,
            ),
          ),
        ),
        if (item.badgeCount > 0)
          Positioned(
            top: topHeadroom - 2,
            right: 8,
            child: _NavBadge(count: item.badgeCount),
          ),
        // Active label below the floating circle, aligned with inactive labels
        Positioned(
          left: 2,
          right: 2,
          bottom: 10,
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                item.label,
                maxLines: 1,
                style: const TextStyle(
                  color: AppColors.primaryBlue,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  height: 1.15,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInactiveTabContent(TeraNavBarItem item) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: <Widget>[
        // Inactive icon sitting cleanly on the white bar
        Positioned(
          top: transparentTopHeight + 12,
          child: Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              Icon(
                item.icon,
                size: 23,
                color: _inactiveColor,
              ),
              if (item.badgeCount > 0)
                Positioned(
                  top: -5,
                  right: -10,
                  child: _NavBadge(count: item.badgeCount),
                ),
            ],
          ),
        ),
        // Inactive label aligned on the exact same bottom baseline as the active label
        Positioned(
          left: 2,
          right: 2,
          bottom: 10,
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                item.label,
                maxLines: 1,
                style: const TextStyle(
                  color: _inactiveColor,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                  height: 1.15,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _NavBadge extends StatelessWidget {
  const _NavBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 17, minHeight: 17),
      padding: const EdgeInsets.symmetric(horizontal: 4.5, vertical: 1),
      decoration: BoxDecoration(
        color: AppColors.redDanger,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white, width: 1.5),
      ),
      alignment: Alignment.center,
      child: Text(
        count > 99 ? '99+' : '$count',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 8.5,
          fontWeight: FontWeight.w800,
          height: 1.0,
        ),
      ),
    );
  }
}
