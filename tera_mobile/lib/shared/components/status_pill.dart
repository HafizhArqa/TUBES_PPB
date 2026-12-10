import 'package:flutter/material.dart';

import '../../core/api/api_models.dart';
import '../../core/theme/tera_theme.dart';

enum StatusPillVariant {
  success,
  info,
  warning,
  danger,
  neutral,
  navy,
  outlinedSuccess,
  outlinedWarning,
  outlinedInfo,
  outlinedDanger,
}

/// Reusable soft-tinted mobile status pill (Marta Clean Look).
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    this.variant = StatusPillVariant.info,
    this.icon,
    this.showDot = false,
    this.compact = false,
  });

  final String label;
  final StatusPillVariant variant;
  final IconData? icon;
  final bool showDot;
  final bool compact;

  /// Creates a stock badge pill (`STOK 20` green or low-stock amber / red).
  factory StatusPill.stock(int stockCount, {Key? key}) {
    if (stockCount <= 0) {
      return StatusPill(
        key: key,
        label: 'Stok Habis',
        variant: StatusPillVariant.danger,
        compact: true,
      );
    }
    if (stockCount <= 6) {
      return StatusPill(
        key: key,
        label: 'Stok $stockCount',
        variant: StatusPillVariant.warning,
        compact: true,
      );
    }
    return StatusPill(
      key: key,
      label: 'Stok $stockCount',
      variant: StatusPillVariant.success,
      compact: true,
    );
  }

  /// Creates a semantic pill from [ContractStatus].
  factory StatusPill.fromContractStatus(
    ContractStatus status, {
    Key? key,
    bool compact = true,
  }) {
    final variant = switch (status) {
      ContractStatus.aktif => StatusPillVariant.success,
      ContractStatus.penawaran => StatusPillVariant.warning,
      ContractStatus.pengajuan => StatusPillVariant.info,
      ContractStatus.kontrak || ContractStatus.instalasi =>
        StatusPillVariant.info,
      ContractStatus.selesai => StatusPillVariant.success,
      ContractStatus.dibatalkan => StatusPillVariant.danger,
    };
    return StatusPill(
      key: key,
      label: status.label,
      variant: variant,
      showDot: status == ContractStatus.aktif ||
          status == ContractStatus.penawaran ||
          status == ContractStatus.pengajuan,
      compact: compact,
    );
  }

  /// Creates a semantic pill from [InvoiceStatus].
  factory StatusPill.fromInvoiceStatus(
    InvoiceStatus status, {
    Key? key,
    bool compact = true,
  }) {
    final variant = switch (status) {
      InvoiceStatus.belumLunas => StatusPillVariant.danger,
      InvoiceStatus.verifikasi => StatusPillVariant.warning,
      InvoiceStatus.lunas => StatusPillVariant.success,
    };
    return StatusPill(
      key: key,
      label: status.label,
      variant: variant,
      showDot: true,
      compact: compact,
    );
  }

  /// Creates a semantic pill from [SlaTicketStatus].
  factory StatusPill.fromSlaStatus(
    SlaTicketStatus status, {
    Key? key,
    bool compact = true,
  }) {
    final variant = switch (status) {
      SlaTicketStatus.terbuka => StatusPillVariant.danger,
      SlaTicketStatus.diproses => StatusPillVariant.info,
      SlaTicketStatus.menungguKonfirmasi => StatusPillVariant.warning,
      SlaTicketStatus.selesai => StatusPillVariant.success,
    };
    return StatusPill(
      key: key,
      label: status.label,
      variant: variant,
      showDot: true,
      compact: compact,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = _resolveColors(variant);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 9 : 11,
        vertical: compact ? 4 : 5,
      ),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: TeraRadius.pillBorder,
        border: colors.border != null
            ? Border.all(color: colors.border!, width: 1)
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (showDot) ...<Widget>[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: colors.dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
          ],
          if (icon != null) ...<Widget>[
            Icon(icon, size: compact ? 12 : 14, color: colors.foreground),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: compact ? 10.5 : 11.5,
                fontWeight: FontWeight.w700,
                color: colors.foreground,
                letterSpacing: 0.15,
                height: 1.2,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static _PillColorSet _resolveColors(StatusPillVariant variant) {
    return switch (variant) {
      StatusPillVariant.success => const _PillColorSet(
        background: TeraColors.successSoft,
        foreground: TeraColors.successDark,
        dotColor: TeraColors.success,
      ),
      StatusPillVariant.info => const _PillColorSet(
        background: TeraColors.infoSoft,
        foreground: TeraColors.actionBlue,
        dotColor: TeraColors.actionBlue,
      ),
      StatusPillVariant.warning => const _PillColorSet(
        background: TeraColors.warningSoft,
        foreground: TeraColors.warningDark,
        dotColor: TeraColors.warning,
      ),
      StatusPillVariant.danger => const _PillColorSet(
        background: TeraColors.dangerSoft,
        foreground: TeraColors.dangerDark,
        dotColor: TeraColors.danger,
      ),
      StatusPillVariant.neutral => const _PillColorSet(
        background: TeraColors.pageBackground,
        foreground: TeraColors.textSecondary,
        dotColor: TeraColors.textMuted,
        border: TeraColors.border,
      ),
      StatusPillVariant.navy => const _PillColorSet(
        background: TeraColors.navySurface,
        foreground: Colors.white,
        dotColor: Color(0xFF93C5FD),
      ),
      StatusPillVariant.outlinedSuccess => const _PillColorSet(
        background: TeraColors.successSoft,
        foreground: TeraColors.successDark,
        dotColor: TeraColors.success,
        border: TeraColors.successBorder,
      ),
      StatusPillVariant.outlinedWarning => const _PillColorSet(
        background: TeraColors.warningSoft,
        foreground: TeraColors.warningDark,
        dotColor: TeraColors.warning,
        border: TeraColors.warningBorder,
      ),
      StatusPillVariant.outlinedInfo => const _PillColorSet(
        background: TeraColors.infoSoft,
        foreground: TeraColors.actionBlue,
        dotColor: TeraColors.actionBlue,
        border: TeraColors.infoBorder,
      ),
      StatusPillVariant.outlinedDanger => const _PillColorSet(
        background: TeraColors.dangerSoft,
        foreground: TeraColors.dangerDark,
        dotColor: TeraColors.danger,
        border: TeraColors.dangerBorder,
      ),
    };
  }
}

class _PillColorSet {
  const _PillColorSet({
    required this.background,
    required this.foreground,
    required this.dotColor,
    this.border,
  });

  final Color background;
  final Color foreground;
  final Color dotColor;
  final Color? border;
}
