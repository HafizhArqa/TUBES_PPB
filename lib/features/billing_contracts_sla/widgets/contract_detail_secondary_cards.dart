import 'package:flutter/material.dart';

import '../../../core/theme/tera_theme.dart';
import '../models/contract_model.dart';
import '../models/invoice_model.dart';
import '../models/sla_ticket_model.dart';
import '../utils/billing_formatters.dart';
import 'billing_state_views.dart';
import 'contract_detail_cards.dart';

class ContractSlaPerformanceCard extends StatelessWidget {
  const ContractSlaPerformanceCard({
    super.key,
    required this.contract,
    required this.tickets,
    this.onReportSla,
  });

  final ContractModel contract;
  final List<SlaTicketModel> tickets;
  final VoidCallback? onReportSla;

  (Color bg, Color fg) _ticketColors(SlaTicketStatus status) =>
      switch (status) {
        SlaTicketStatus.terbuka => (TeraColors.blueSoft, TeraColors.blue),
        SlaTicketStatus.prosesTeknisi =>
          (TeraColors.warningBg, TeraColors.warning),
        SlaTicketStatus.menungguKonfirmasi =>
          (TeraColors.blueSoft, TeraColors.blueDark),
        SlaTicketStatus.selesai => (TeraColors.successBg, TeraColors.success),
      };

  @override
  Widget build(BuildContext context) {
    return ContractSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.verified_user_outlined, size: 18, color: TeraColors.blue),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Performa SLA',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: TeraColors.navy,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _SlaMetricBox(
                  label: 'SLA Compliance',
                  value: '${contract.slaCompliance.toStringAsFixed(1)}%',
                  color: TeraColors.success,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SlaMetricBox(
                  label: 'Uptime',
                  value: '${contract.networkUptime.toStringAsFixed(1)}%',
                  color: TeraColors.blue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (tickets.isEmpty)
            const _EmptyInlineNote('Belum ada tiket SLA')
          else
            ...tickets.map((ticket) {
              final (bg, fg) = _ticketColors(ticket.status);
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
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
                          Expanded(
                            child: Text(
                              ticket.nomorTiket,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TeraTheme.tabularNumber.copyWith(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: TeraColors.navy,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          BillingStatusBadge(
                            label: ticket.status.label.toUpperCase(),
                            color: fg,
                            background: bg,
                            bordered: true,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        ticket.ringkasan,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: TeraColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          if (onReportSla != null) ...[
            const SizedBox(height: 4),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: onReportSla,
                icon: const Icon(Icons.shield_outlined, size: 17),
                label: const Text(
                  'Laporkan Gangguan / Klaim SLA',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SlaMetricBox extends StatelessWidget {
  const _SlaMetricBox({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: TeraColors.background,
        borderRadius: BorderRadius.circular(TeraRadius.input),
        border: Border.all(color: TeraColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: TeraColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TeraTheme.tabularNumber.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class ContractInstallmentsCard extends StatelessWidget {
  const ContractInstallmentsCard({
    super.key,
    required this.nearestInvoice,
    required this.totalInvoiceCount,
    required this.onPayInvoice,
    required this.onViewAllInvoices,
  });

  final InvoiceModel? nearestInvoice;
  final int totalInvoiceCount;
  final VoidCallback? onPayInvoice;
  final VoidCallback onViewAllInvoices;

  (Color bg, Color fg) _statusStyle(InvoiceStatus status) => switch (status) {
        InvoiceStatus.unpaid => (TeraColors.dangerBg, TeraColors.danger),
        InvoiceStatus.verify => (TeraColors.warningBg, TeraColors.warning),
        InvoiceStatus.paid => (TeraColors.successBg, TeraColors.success),
      };

  @override
  Widget build(BuildContext context) {
    final inv = nearestInvoice;

    return ContractSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Tagihan Proyek',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: TeraColors.navy,
                  ),
                ),
              ),
              if (inv != null) ...[
                const SizedBox(width: 8),
                Text(
                  formatTanggalId(inv.jatuhTempo),
                  style: TeraTheme.tabularNumber.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: TeraColors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          if (inv == null)
            const _EmptyInlineNote('Belum ada tagihan')
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: TeraColors.background,
                borderRadius: BorderRadius.circular(TeraRadius.input),
                border: Border.all(color: TeraColors.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${inv.nomorInvoice} • ${inv.periodeLabel}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TeraTheme.tabularNumber.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: TeraColors.navy,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          formatRupiah(inv.nominalTagihan),
                          style: TeraTheme.tabularNumber.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: TeraColors.blue,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  if (inv.status == InvoiceStatus.unpaid &&
                      onPayInvoice != null)
                    ElevatedButton(
                      onPressed: onPayInvoice,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(TeraRadius.pill),
                        ),
                      ),
                      child: const Text(
                        'Bayar',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    )
                  else
                    Builder(
                      builder: (_) {
                        final (bg, fg) = _statusStyle(inv.status);
                        return BillingStatusBadge(
                          label: inv.status.label.toUpperCase(),
                          color: fg,
                          background: bg,
                          bordered: true,
                        );
                      },
                    ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: InkWell(
              onTap: onViewAllInvoices,
              borderRadius: BorderRadius.circular(6),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: Text(
                  totalInvoiceCount > 0
                      ? 'Semua Tagihan ($totalInvoiceCount) →'
                      : 'Semua Tagihan →',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: TeraColors.blue,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ContractAddendumHistoryCard extends StatelessWidget {
  const ContractAddendumHistoryCard({
    super.key,
    required this.addendums,
  });

  final List<ContractAddendumModel> addendums;

  (Color bg, Color fg) _statusStyle(String status) {
    final lower = status.toLowerCase();
    if (lower.contains('setuju') || lower.contains('aktif')) {
      return (TeraColors.successBg, TeraColors.success);
    }
    if (lower.contains('tolak') || lower.contains('batal')) {
      return (TeraColors.dangerBg, TeraColors.danger);
    }
    return (TeraColors.warningBg, TeraColors.warning);
  }

  @override
  Widget build(BuildContext context) {
    return ContractSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Riwayat Addendum',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: TeraColors.navy,
            ),
          ),
          const SizedBox(height: 10),
          if (addendums.isEmpty)
            const _EmptyInlineNote('Belum ada addendum')
          else
            ...addendums.map((addendum) {
              final (bg, fg) = _statusStyle(addendum.status);
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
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
                          Expanded(
                            child: Text(
                              addendum.nomorAddendum,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TeraTheme.tabularNumber.copyWith(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: TeraColors.navy,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          BillingStatusBadge(
                            label: addendum.status.toUpperCase(),
                            color: fg,
                            background: bg,
                            bordered: true,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        addendum.judul,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: TeraColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        formatTanggalId(addendum.tanggal),
                        style: TeraTheme.tabularNumber.copyWith(
                          fontSize: 11,
                          color: TeraColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class ContractActivityLogCard extends StatelessWidget {
  const ContractActivityLogCard({super.key, required this.logs});

  final List<ContractActivityLogModel> logs;

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  Widget build(BuildContext context) {
    return ContractSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.history_rounded, size: 18, color: TeraColors.navy),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Log Aktivitas',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: TeraColors.navy,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (logs.isEmpty)
            const _EmptyInlineNote('Belum ada aktivitas')
          else
            ...List.generate(logs.length, (index) {
              final log = logs[index];
              final isFirst = index == 0;
              final isLast = index == logs.length - 1;
              return Padding(
                padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: isFirst ? TeraColors.success : TeraColors.blue,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${formatTanggalId(log.timestamp)} • ${_formatTime(log.timestamp)}',
                            style: TeraTheme.tabularNumber.copyWith(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: TeraColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            log.judul,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: TeraColors.navy,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            log.deskripsi,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: TeraColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _EmptyInlineNote extends StatelessWidget {
  const _EmptyInlineNote(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: TeraColors.background,
        borderRadius: BorderRadius.circular(TeraRadius.input),
        border: Border.all(color: TeraColors.border),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 12, color: TeraColors.textSecondary),
      ),
    );
  }
}
