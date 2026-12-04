import 'package:flutter/material.dart';

import '../../../core/theme/tera_theme.dart';

class DetailTopAppBar extends StatelessWidget implements PreferredSizeWidget {
  const DetailTopAppBar({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onWhatsAppTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onWhatsAppTap;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: TeraColors.navy,
      foregroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleSpacing: 0,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TeraTheme.tabularNumber.copyWith(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: Colors.white70,
            ),
          ),
        ],
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: Tooltip(
            message: 'WhatsApp CS',
            child: InkWell(
              onTap: onWhatsAppTap,
              borderRadius: BorderRadius.circular(TeraRadius.pill),
              child: Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: TeraColors.success,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.chat_outlined,
                  size: 18,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class BillingStatusBadge extends StatelessWidget {
  const BillingStatusBadge({
    super.key,
    required this.label,
    required this.color,
    required this.background,
    this.icon,
    this.bordered = false,
  });

  final String label;
  final Color color;
  final Color background;
  final IconData? icon;
  final bool bordered;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(TeraRadius.pill),
        border: bordered ? Border.all(color: color) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TeraTheme.tabularNumber.copyWith(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class BillingFilterPill extends StatelessWidget {
  const BillingFilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(TeraRadius.pill),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? TeraColors.blue : TeraColors.surface,
          borderRadius: BorderRadius.circular(TeraRadius.pill),
          border: Border.all(
            color: selected ? TeraColors.blue : TeraColors.border,
          ),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : TeraColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class BillingEmptyState extends StatelessWidget {
  const BillingEmptyState({
    super.key,
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: TeraColors.surface,
        borderRadius: BorderRadius.circular(TeraRadius.card),
        border: Border.all(color: TeraColors.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: TeraColors.blueSoft,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 24, color: TeraColors.blue),
          ),
          const SizedBox(height: 10),
          Text(
            message,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: TeraColors.navy,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: onAction,
              child: Text(
                actionLabel!,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class BillingErrorState extends StatelessWidget {
  const BillingErrorState({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: TeraColors.surface,
        borderRadius: BorderRadius.circular(TeraRadius.card),
        border: Border.all(color: TeraColors.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: TeraColors.dangerBg,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.wifi_off_rounded,
              size: 24,
              color: TeraColors.danger,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            message,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: TeraColors.navy,
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh, size: 16),
            label: const Text(
              'Coba Lagi',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class BillingLoadingSkeleton extends StatelessWidget {
  const BillingLoadingSkeleton({
    super.key,
    this.showKpiGrid = true,
    this.cardCount = 3,
  });

  final bool showKpiGrid;
  final int cardCount;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showKpiGrid) ...[
          GridView.count(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.75,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: List.generate(4, (_) => const _SkeletonBox(height: 86)),
          ),
          const SizedBox(height: 16),
        ],
        ...List.generate(
          cardCount,
          (_) => const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: _SkeletonBox(height: 124),
          ),
        ),
      ],
    );
  }
}

class _SkeletonBox extends StatelessWidget {
  const _SkeletonBox({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: height,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: TeraColors.surface,
        borderRadius: BorderRadius.circular(TeraRadius.card),
        border: Border.all(color: TeraColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 110,
            height: 12,
            decoration: BoxDecoration(
              color: TeraColors.border,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            height: 16,
            decoration: BoxDecoration(
              color: TeraColors.background,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          if (height >= 100) ...[
            const SizedBox(height: 10),
            Container(
              width: 160,
              height: 12,
              decoration: BoxDecoration(
                color: TeraColors.background,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
