import 'package:flutter/material.dart';

import '../../../core/theme/tera_theme.dart';
import '../models/billing_api_models.dart';
import '../models/invoice_model.dart';
import '../utils/billing_formatters.dart';
import 'billing_state_views.dart';

class InstallmentKpiGrid extends StatelessWidget {
  const InstallmentKpiGrid({
    super.key,
    required this.kpi,
  });

  final InstallmentsKpi kpi;

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        icon: Icons.receipt_long_outlined,
        color: TeraColors.blue,
        bg: TeraColors.blueSoft,
        title: 'Total Tagihan',
        value: formatRupiah(kpi.totalTagihan),
        tag: 'Total',
      ),
      (
        icon: Icons.check_circle_outline,
        color: TeraColors.success,
        bg: TeraColors.successBg,
        title: 'Sudah Dibayar',
        value: formatRupiah(kpi.sudahDibayar),
        tag: 'Terverifikasi',
      ),
      (
        icon: Icons.account_balance_wallet_outlined,
        color: TeraColors.warning,
        bg: TeraColors.warningBg,
        title: 'Sisa Tagihan',
        value: formatRupiah(kpi.sisaTagihan),
        tag: 'Kewajiban',
      ),
      (
        icon: Icons.alarm,
        color: kpi.jatuhTempoH7 > 0 ? TeraColors.danger : TeraColors.success,
        bg: kpi.jatuhTempoH7 > 0 ? TeraColors.dangerBg : TeraColors.successBg,
        title: 'Jatuh Tempo H-7',
        value: '${kpi.jatuhTempoH7} Tagihan',
        tag: kpi.jatuhTempoH7 > 0 ? 'Segera' : 'Aman',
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
        mainAxisExtent: 98,
      ),
      itemBuilder: (_, index) {
        final item = items[index];
        return _InstallmentKpiCard(
          icon: item.icon,
          iconColor: item.color,
          iconBg: item.bg,
          title: item.title,
          value: item.value,
          tag: item.tag,
        );
      },
    );
  }
}

class _InstallmentKpiCard extends StatelessWidget {
  const _InstallmentKpiCard({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.value,
    required this.tag,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String value;
  final String tag;

  @override
  Widget build(BuildContext context) {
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
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(TeraRadius.input),
                ),
                child: Icon(icon, size: 15, color: iconColor),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  tag.toUpperCase(),
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.3,
                    color: iconColor,
                  ),
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: TeraColors.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: TeraTheme.tabularNumber.copyWith(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: TeraColors.navy,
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

class OfficialBankStrip extends StatelessWidget {
  const OfficialBankStrip({
    super.key,
    required this.accounts,
    required this.onCopy,
  });

  final List<OfficialBankAccount> accounts;
  final void Function(OfficialBankAccount account) onCopy;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: TeraColors.blueSoft,
        borderRadius: BorderRadius.circular(TeraRadius.card),
        border: Border.all(color: TeraColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.account_balance_outlined,
                size: 16,
                color: TeraColors.navy,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Rekening Resmi • ${accounts.first.atasNama}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: TeraColors.navy,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              const BillingStatusBadge(
                label: 'B2B',
                color: TeraColors.success,
                background: TeraColors.successBg,
              ),
            ],
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth >= 320 && accounts.length >= 2) {
                return Row(
                  children: [
                    for (var i = 0; i < accounts.length; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(
                        child: _BankTile(
                          account: accounts[i],
                          onCopy: () => onCopy(accounts[i]),
                        ),
                      ),
                    ],
                  ],
                );
              }
              return Column(
                children: [
                  for (var i = 0; i < accounts.length; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    _BankTile(
                      account: accounts[i],
                      onCopy: () => onCopy(accounts[i]),
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _BankTile extends StatelessWidget {
  const _BankTile({
    required this.account,
    required this.onCopy,
  });

  final OfficialBankAccount account;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 54,
      padding: const EdgeInsets.fromLTRB(10, 6, 4, 6),
      decoration: BoxDecoration(
        color: TeraColors.surface,
        borderRadius: BorderRadius.circular(TeraRadius.input),
        border: Border.all(color: TeraColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  account.bank,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: TeraColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    account.nomorRekening,
                    style: TeraTheme.tabularNumber.copyWith(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: TeraColors.navy,
                    ),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Salin rekening',
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints.tightFor(width: 32, height: 32),
            padding: EdgeInsets.zero,
            iconSize: 16,
            color: TeraColors.blue,
            icon: const Icon(Icons.copy_outlined),
            onPressed: onCopy,
          ),
        ],
      ),
    );
  }
}

class InvoiceListCard extends StatelessWidget {
  const InvoiceListCard({
    super.key,
    required this.invoice,
    required this.onPayTap,
  });

  final InvoiceModel invoice;
  final VoidCallback onPayTap;

  int _daysUntil(DateTime due) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return DateTime(due.year, due.month, due.day).difference(today).inDays;
  }

  @override
  Widget build(BuildContext context) {
    final days = _daysUntil(invoice.jatuhTempo);
    final isUnpaid = invoice.status == InvoiceStatus.unpaid;
    final proof = invoice.latestProof;

    final (statusColor, statusBg) = switch (invoice.status) {
      InvoiceStatus.unpaid => (TeraColors.danger, TeraColors.dangerBg),
      InvoiceStatus.verify => (TeraColors.warning, TeraColors.warningBg),
      InvoiceStatus.paid => (TeraColors.success, TeraColors.successBg),
    };

    final dueLabel = isUnpaid && days >= 0 && days <= 7
        ? '${formatTanggalId(invoice.jatuhTempo)} (H-$days)'
        : isUnpaid && days < 0
            ? 'Lewat ${-days} hari'
            : formatTanggalId(invoice.jatuhTempo);

    return Container(
      width: double.infinity,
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
                child: Text(
                  invoice.nomorInvoice,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TeraTheme.tabularNumber.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: TeraColors.navy,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              BillingStatusBadge(
                label: invoice.status.label.toUpperCase(),
                color: statusColor,
                background: statusBg,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${invoice.nomorKontrak} • ${invoice.periodeLabel}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              color: TeraColors.textSecondary,
            ),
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
                Row(
                  children: [
                    const Text(
                      'Tagihan',
                      style: TextStyle(
                        fontSize: 12,
                        color: TeraColors.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          formatRupiah(invoice.nominalTagihan),
                          style: TeraTheme.tabularNumber.copyWith(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: TeraColors.navy,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    BillingStatusBadge(
                      icon: Icons.event_outlined,
                      label: dueLabel,
                      color: isUnpaid && days <= 7
                          ? TeraColors.warning
                          : TeraColors.textSecondary,
                      background: isUnpaid && days <= 7
                          ? TeraColors.warningBg
                          : TeraColors.border,
                    ),
                    if (invoice.potonganSla > 0)
                      BillingStatusBadge(
                        icon: Icons.trending_down,
                        label: invoice.potonganSlaPersen > 0
                            ? 'SLA -${invoice.potonganSlaPersen.toStringAsFixed(0)}% (-${formatRupiah(invoice.potonganSla)})'
                            : 'SLA -${formatRupiah(invoice.potonganSla)}',
                        color: TeraColors.success,
                        background: TeraColors.successBg,
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (proof != null && !isUnpaid) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.attach_file,
                  size: 14,
                  color: TeraColors.textSecondary,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    '${proof.kodeTransfer} • ${proof.bankPengirim}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TeraTheme.tabularNumber.copyWith(
                      fontSize: 11.5,
                      color: TeraColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (isUnpaid) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: onPayTap,
                icon: const Icon(Icons.upload_file, size: 17),
                label: const Text(
                  'Konfirmasi Bayar',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
