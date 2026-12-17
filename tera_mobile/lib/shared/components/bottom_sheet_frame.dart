import 'package:flutter/material.dart';

import '../../core/theme/tera_theme.dart';

/// Launches a standardized TERA clean mobile bottom sheet (24px top radius).
Future<T?> showTeraBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isDismissible = true,
  bool enableDrag = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0x800F172A),
    builder: builder,
  );
}

/// Standardized bottom sheet shell (Marta Clean Look) with 24px top corners,
/// centered 40x4 pill drag handle, safe area handling, and optional header/footer.
class BottomSheetFrame extends StatelessWidget {
  const BottomSheetFrame({
    super.key,
    required this.child,
    this.title,
    this.subtitle,
    this.titleIcon,
    this.titleBadge,
    this.headerAction,
    this.showCloseButton = true,
    this.footer,
    this.maxHeightFactor = 0.88,
    this.contentPadding = const EdgeInsets.all(20),
    this.titleMaxLines = 1,
  });

  final Widget child;
  final String? title;
  final String? subtitle;
  final IconData? titleIcon;
  final Widget? titleBadge;
  final Widget? headerAction;
  final bool showCloseButton;
  final Widget? footer;
  final double maxHeightFactor;
  final EdgeInsetsGeometry contentPadding;
  final int titleMaxLines;

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final maxHeight = mediaQuery.size.height * maxHeightFactor;
    final viewInsetsBottom = mediaQuery.viewInsets.bottom;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: EdgeInsets.only(bottom: viewInsetsBottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Container(
          decoration: const BoxDecoration(
            color: TeraColors.cardSurface,
            borderRadius: TeraRadius.bottomSheetTopBorder,
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                // Centered pill drag handle
                const SizedBox(height: 12),
                ExcludeSemantics(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: const BoxDecoration(
                      color: TeraColors.handleGray,
                      borderRadius: TeraRadius.pillBorder,
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Optional standardized header
                if (title != null) ...<Widget>[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 12, 14),
                    child: Row(
                      children: <Widget>[
                        if (titleIcon != null) ...<Widget>[
                          ExcludeSemantics(
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: TeraColors.infoSoft,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                titleIcon,
                                size: 19,
                                color: TeraColors.actionBlue,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Flexible(
                                    child: Text(
                                      title!,
                                      maxLines: titleMaxLines,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.titleMedium?.copyWith(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.25,
                                        color: TeraColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                  if (titleBadge != null) ...<Widget>[
                                    const SizedBox(width: 8),
                                    titleBadge!,
                                  ],
                                ],
                              ),
                              if (subtitle != null &&
                                  subtitle!.isNotEmpty) ...<Widget>[
                                const SizedBox(height: 2),
                                Text(
                                  subtitle!,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.bodySmall,
                                ),
                              ],
                            ],
                          ),
                        ),
                        ?headerAction,
                        if (showCloseButton)
                          IconButton(
                            onPressed: () => Navigator.of(context).maybePop(),
                            tooltip: 'Tutup',
                            constraints: const BoxConstraints(
                              minWidth: 42,
                              minHeight: 42,
                            ),
                            icon: const Icon(
                              Icons.close_rounded,
                              size: 20,
                              color: TeraColors.textMuted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                ],

                // Scrollable body
                Flexible(
                  child: SingleChildScrollView(
                    padding: contentPadding,
                    child: child,
                  ),
                ),

                // Optional sticky footer
                if (footer != null) ...<Widget>[
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                    child: footer!,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
