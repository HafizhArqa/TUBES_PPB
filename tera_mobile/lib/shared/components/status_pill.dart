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
        border: Border.all(
          color: colors.border ?? const Color(0xFFE2E8F0),
          width: 1,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.05),
            blurRadius: 6,
            offset: const Offset(0, 1.5),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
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
      StatusPillVariant.success || StatusPillVariant.outlinedSuccess =>
        const _PillColorSet(
          background: Colors.white,
          foreground: Color(0xFF059669),
          border: Color(0xFFE2E8F0),
        ),
      StatusPillVariant.info || StatusPillVariant.outlinedInfo =>
        const _PillColorSet(
          background: Colors.white,
          foreground: Color(0xFF1D63ED),
          border: Color(0xFFE2E8F0),
        ),
      StatusPillVariant.warning || StatusPillVariant.outlinedWarning =>
        const _PillColorSet(
          background: Colors.white,
          foreground: Color(0xFFD97706),
          border: Color(0xFFE2E8F0),
        ),
      StatusPillVariant.danger || StatusPillVariant.outlinedDanger =>
        const _PillColorSet(
          background: Colors.white,
          foreground: Color(0xFFDC2626),
          border: Color(0xFFE2E8F0),
        ),
      StatusPillVariant.neutral => const _PillColorSet(
        background: Colors.white,
        foreground: TeraColors.textSecondary,
        border: Color(0xFFE2E8F0),
      ),
      StatusPillVariant.navy => const _PillColorSet(
        background: TeraColors.navySurface,
        foreground: Colors.white,
        border: TeraColors.navySurface,
      ),
    };
  }
}

class _PillColorSet {
  const _PillColorSet({
    required this.background,
    required this.foreground,
    this.border,
  });

  final Color background;
  final Color foreground;
  final Color? border;
}
