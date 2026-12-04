import 'package:flutter/material.dart';

import '../../../core/theme/tera_theme.dart';
import '../models/billing_api_models.dart';
import '../models/contract_model.dart';
import '../models/sla_ticket_model.dart';
import '../utils/billing_formatters.dart';
import 'billing_state_views.dart';

String _trimDecimal(double value) {
  final fixed = value.toStringAsFixed(1);
  return fixed.endsWith('.0') ? fixed.substring(0, fixed.length - 2) : fixed;
}

String _formatCompactRupiah(int amount) {
  if (amount >= 1000000000) {
    return 'Rp ${_trimDecimal(amount / 1000000000).replaceAll('.', ',')} M';
  }
  if (amount >= 1000000) {
    return 'Rp ${_trimDecimal(amount / 1000000).replaceAll('.', ',')} jt';
  }
  if (amount >= 1000) {
    return 'Rp ${_trimDecimal(amount / 1000).replaceAll('.', ',')} rb';
  }
  return formatRupiah(amount);
}

class HistoryKpiGrid extends StatelessWidget {
  const HistoryKpiGrid({super.key, required this.kpi});

  final HistoryKpi kpi;

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        label: 'Total Transaksi',
        value: '${kpi.totalTransaksi} Kontrak',
        icon: Icons.description_outlined,
        color: TeraColors.blue,
      ),
      (
        label: 'Nilai Kontrak',
        value: _formatCompactRupiah(kpi.nilaiKontrak),
        icon: Icons.payments_outlined,
        color: TeraColors.success,
      ),
      (
        label: 'Unit Aktif',
        value: '${kpi.unitAktif} Unit',
        icon: Icons.cell_tower_rounded,
        color: TeraColors.blue,
      ),
      (
        label: 'Rata-rata Tenor',
        value: '${_trimDecimal(kpi.rataRataTenor)} Bln',
        icon: Icons.calendar_today_outlined,
        color: TeraColors.textSecondary,
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        mainAxisExtent: 86,
      ),
      itemBuilder: (_, index) {
        final item = items[index];
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: TeraColors.surface,
            borderRadius: BorderRadius.circular(TeraRadius.card),
            border: Border.all(color: TeraColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: TeraColors.textSecondary,
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        item.value,
                        style: TeraTheme.tabularNumber.copyWith(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: TeraColors.navy,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(item.icon, size: 18, color: item.color),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class ContractHistoryCard extends StatelessWidget {
  const ContractHistoryCard({
    super.key,
    required this.contract,
    required this.onOpenDetail,
    required this.onOpenCs,
  });

  final ContractModel contract;
  final VoidCallback onOpenDetail;
  final VoidCallback onOpenCs;

  (Color bg, Color fg) get _statusStyle => switch (contract.status) {
        ContractStatus.aktif => (TeraColors.successBg, TeraColors.success),
        ContractStatus.pengajuan => (TeraColors.warningBg, TeraColors.warning),
        ContractStatus.selesai => (TeraColors.successBg, TeraColors.success),
        ContractStatus.dibatalkan => (TeraColors.dangerBg, TeraColors.danger),
      };

  String get _deviceSummary {
    if (contract.items.isEmpty) return contract.namaPerusahaan;
    return contract.items.map((e) => '${e.qty}x ${e.namaUnit}').join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final (statusBg, statusFg) = _statusStyle;
    final hasPenalty = contract.slaPenaltyPercent > 0;
    final sewaDasar = contract.tarifDasarBulanan * contract.durasiBulan;
    final nilaiTampil = contract.totalKontrak > 0
        ? contract.totalKontrak
        : contract.sewaEfektifBulanan * contract.durasiBulan;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: TeraColors.surface,
        borderRadius: BorderRadius.circular(TeraRadius.card),
        border: Border.all(color: TeraColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      contract.nomorKontrak,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TeraTheme.tabularNumber.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: TeraColors.navy,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$_deviceSummary • ${contract.durasiBulan} Bln',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: TeraColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      contract.lokasiSite,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: TeraColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              BillingStatusBadge(
                label: contract.status.label.toUpperCase(),
                color: statusFg,
                background: statusBg,
                bordered: true,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: TeraColors.background,
              borderRadius: BorderRadius.circular(TeraRadius.input),
              border: Border.all(color: TeraColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      formatRupiah(nilaiTampil),
                      style: TeraTheme.tabularNumber.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: TeraColors.navy,
                      ),
                    ),
                    if (hasPenalty && sewaDasar > nilaiTampil)
                      Text(
                        formatRupiah(sewaDasar),
                        style: TeraTheme.tabularNumber.copyWith(
                          fontSize: 12,
                          color: TeraColors.textMuted,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (contract.status != ContractStatus.dibatalkan)
                      BillingStatusBadge(
                        label:
                            'SLA ${contract.slaCompliance.toStringAsFixed(1)}%',
                        color: hasPenalty
                            ? TeraColors.blue
                            : TeraColors.success,
                        background: hasPenalty
                            ? TeraColors.blueSoft
                            : TeraColors.successBg,
                      ),
                    if (hasPenalty)
                      BillingStatusBadge(
                        label:
                            'Potongan SLA -${_trimDecimal(contract.slaPenaltyPercent)}%',
                        color: TeraColors.danger,
                        background: TeraColors.dangerBg,
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onOpenDetail,
                  icon: const Icon(Icons.visibility_outlined, size: 16),
                  label: const Text(
                    'Detail',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onOpenCs,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: TeraColors.success,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.chat_outlined, size: 16),
                  label: const Text(
                    'Bantuan CS',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class SlaPolicyGrid extends StatelessWidget {
  const SlaPolicyGrid({super.key, required this.policies});

  final List<SlaPolicyRule> policies;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: policies.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        mainAxisExtent: 104,
      ),
      itemBuilder: (_, index) => _SlaPolicyCard(rule: policies[index]),
    );
  }
}

class _SlaPolicyCard extends StatelessWidget {
  const _SlaPolicyCard({required this.rule});

  final SlaPolicyRule rule;

  (Color bg, Color fg) get _colors => switch (rule.prioritas) {
        SlaPriority.kritis => (TeraColors.dangerBg, TeraColors.danger),
        SlaPriority.tinggi => (TeraColors.warningBg, TeraColors.warning),
        SlaPriority.normal => (TeraColors.blueSoft, TeraColors.blue),
        SlaPriority.rendah => (TeraColors.background, TeraColors.textSecondary),
      };

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = _colors;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: TeraColors.surface,
        borderRadius: BorderRadius.circular(TeraRadius.card),
        border: Border.all(color: TeraColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Flexible(
                child: BillingStatusBadge(
                  label: rule.prioritas.label,
                  color: fg,
                  background: bg,
                  bordered: true,
                ),
              ),
              if (rule.autoTukarUnit) ...[
                const SizedBox(width: 4),
                const Icon(
                  Icons.swap_horiz_rounded,
                  size: 15,
                  color: TeraColors.blue,
                ),
              ],
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Respon ${rule.responSummary}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TeraTheme.tabularNumber.copyWith(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: TeraColors.navy,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                rule.targetSelesaiJam != null
                    ? 'Selesai ${rule.targetSelesaiJam}j • Uptime ${rule.targetUptimePersen.toStringAsFixed(1)}%'
                    : 'Penalti -${_trimDecimal(rule.potonganPenaltiPersen)}%',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TeraTheme.tabularNumber.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: fg,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class SlaTicketCard extends StatelessWidget {
  const SlaTicketCard({
    super.key,
    required this.ticket,
    required this.onConfirmAndRate,
  });

  final SlaTicketModel ticket;
  final VoidCallback onConfirmAndRate;

  (Color bg, Color fg) get _statusStyle => switch (ticket.status) {
        SlaTicketStatus.terbuka => (TeraColors.blueSoft, TeraColors.blue),
        SlaTicketStatus.prosesTeknisi =>
          (TeraColors.warningBg, TeraColors.warning),
        SlaTicketStatus.menungguKonfirmasi =>
          (TeraColors.blueSoft, TeraColors.blueDark),
        SlaTicketStatus.selesai => (TeraColors.successBg, TeraColors.success),
      };

  (Color bg, Color fg) get _priorityStyle => switch (ticket.prioritas) {
        SlaPriority.kritis => (TeraColors.dangerBg, TeraColors.danger),
        SlaPriority.tinggi => (TeraColors.warningBg, TeraColors.warning),
        SlaPriority.normal => (TeraColors.blueSoft, TeraColors.blue),
        SlaPriority.rendah => (TeraColors.background, TeraColors.textSecondary),
      };

  @override
  Widget build(BuildContext context) {
    final (statusBg, statusFg) = _statusStyle;
    final (prioBg, prioFg) = _priorityStyle;
    final canConfirm = ticket.status != SlaTicketStatus.selesai;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: TeraColors.surface,
        borderRadius: BorderRadius.circular(TeraRadius.card),
        border: Border.all(color: TeraColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      ticket.nomorTiket,
                      style: TeraTheme.tabularNumber.copyWith(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: TeraColors.navy,
                      ),
                    ),
                    BillingStatusBadge(
                      label: '${ticket.prioritas.label} • ${ticket.maxResponJam}j',
                      color: prioFg,
                      background: prioBg,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              BillingStatusBadge(
                label: ticket.status.label,
                color: statusFg,
                background: statusBg,
                bordered: true,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            ticket.ringkasan,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: TeraColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${ticket.jumlahUnit}x ${ticket.unitNama} • ${ticket.nomorKontrak}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              color: TeraColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                formatTanggalId(ticket.createdAt),
                style: TeraTheme.tabularNumber.copyWith(
                  fontSize: 11,
                  color: TeraColors.textMuted,
                ),
              ),
              if (ticket.klaimTukarUnit24Jam)
                const BillingStatusBadge(
                  label: 'Tukar Unit 1x24j',
                  color: TeraColors.blue,
                  background: TeraColors.blueSoft,
                ),
            ],
          ),
          if (canConfirm) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: onConfirmAndRate,
                icon: const Icon(Icons.star_rounded, size: 17),
                label: const Text(
                  'Konfirmasi & Rating',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ] else if (ticket.rating != null) ...[
            const SizedBox(height: 10),
            _TicketRatingRow(
              rating: ticket.rating!,
              catatan: ticket.catatanRating,
            ),
          ],
        ],
      ),
    );
  }
}

class _TicketRatingRow extends StatelessWidget {
  const _TicketRatingRow({required this.rating, this.catatan});

  final int rating;
  final String? catatan;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: TeraColors.background,
        borderRadius: BorderRadius.circular(TeraRadius.input),
        border: Border.all(color: TeraColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ...List.generate(
                5,
                (i) => Icon(
                  i < rating ? Icons.star_rounded : Icons.star_outline_rounded,
                  size: 15,
                  color: i < rating ? TeraColors.warning : TeraColors.textMuted,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '$rating/5',
                style: TeraTheme.tabularNumber.copyWith(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: TeraColors.navy,
                ),
              ),
            ],
          ),
          if (catatan != null && catatan!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              catatan!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                color: TeraColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
