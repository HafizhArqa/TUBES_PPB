import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/tera_theme.dart';

/// Shared light mobile-first secondary App Bar (Marta Clean Look) for sub-pages
/// such as Profile & Contract Detail.
class DetailTopAppBar extends StatelessWidget implements PreferredSizeWidget {
  const DetailTopAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.onBack,
    this.actions,
    this.showBrandPill = false,
  });

  final String title;
  final String? subtitle;
  final VoidCallback? onBack;
  final List<Widget>? actions;
  final bool showBrandPill;

  @override
  Size get preferredSize => const Size.fromHeight(62);

  void _handleBack(BuildContext context) {
    if (onBack != null) {
      onBack!();
      return;
    }
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      navigator.pushReplacementNamed(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppBar(
      automaticallyImplyLeading: false,
      systemOverlayStyle: SystemUiOverlayStyle.dark,
      backgroundColor: TeraColors.pageBackground,
      foregroundColor: TeraColors.textPrimary,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: 62,
      leadingWidth: 64,
      titleSpacing: 4,
      leading: Padding(
        padding: const EdgeInsets.only(left: 14),
        child: Center(
          child: Semantics(
            button: true,
            label: 'Kembali',
            child: Material(
              color: TeraColors.cardSurface,
              shape: const CircleBorder(),
              child: InkWell(
                onTap: () => _handleBack(context),
                customBorder: const CircleBorder(),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: TeraColors.border),
                    boxShadow: TeraShadows.soft,
                  ),
                  child: const Icon(
                    Icons.arrow_back_rounded,
                    color: TeraColors.textPrimary,
                    size: 19,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      title: Row(
        children: <Widget>[
          if (showBrandPill) ...<Widget>[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: TeraColors.infoSoft,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'TERA',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: TeraColors.actionBlue,
                  letterSpacing: 0.4,
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                    color: TeraColors.textPrimary,
                    height: 1.25,
                  ),
                ),
                if (subtitle != null && subtitle!.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 1),
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TeraTextStyles.code(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: TeraColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
      actions: actions == null
          ? null
          : <Widget>[
              ...actions!,
              const SizedBox(width: 14),
            ],
    );
  }
}
