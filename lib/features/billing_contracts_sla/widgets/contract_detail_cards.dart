import 'package:flutter/material.dart';

import '../../../core/theme/tera_theme.dart';
import '../models/contract_model.dart';
import '../utils/billing_formatters.dart';
import 'billing_state_views.dart';

String _formatPercent(double value) {
  return value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toStringAsFixed(1);
}

class ContractSectionCard extends StatelessWidget {
  const ContractSectionCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: TeraColors.surface,
        borderRadius: BorderRadius.circular(TeraRadius.card),
        border: Border.all(color: TeraColors.border),
      ),
      child: child,
    );
  }
}

class ContractHeaderStepperCard extends StatelessWidget {
  const ContractHeaderStepperCard({super.key, required this.contract});

  final ContractModel contract;

  String get _title {
    if (contract.items.isEmpty) return contract.namaPerusahaan;
    return 'Sewa ${contract.items.first.namaUnit}';
  }

  (String label, Color bg, Color fg) get _statusBadge =>
      switch (contract.status) {
        ContractStatus.aktif => (
          'AKTIF',
          TeraColors.successBg,
          TeraColors.success,
        ),
        ContractStatus.pengajuan => (
          'PENGAJUAN',
          TeraColors.warningBg,
          TeraColors.warning,
        ),
        ContractStatus.selesai => (
          'SELESAI',
          TeraColors.successBg,
          TeraColors.success,
        ),
        ContractStatus.dibatalkan => (
          'DIBATALKAN',
          TeraColors.dangerBg,
          TeraColors.danger,
        ),
      };

  @override
  Widget build(BuildContext context) {
    final (label, bg, fg) = _statusBadge;
    final steps = ContractModel.stepLabels;

    return ContractSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  _title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: TeraColors.navy,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              BillingStatusBadge(
                label: label,
                color: fg,
                background: bg,
                bordered: true,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${contract.namaPerusahaan} • ${contract.lokasiSite}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              color: TeraColors.textSecondary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Mulai ${formatTanggalId(contract.tanggalMulai)} • ${contract.durasiBulan} Bulan',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TeraTheme.tabularNumber.copyWith(
              fontSize: 11.5,
              color: TeraColors.textMuted,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: List.generate(
              steps.length,
              (index) => _buildStepItem(steps, index),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepItem(List<String> steps, int index) {
    final stepNum = index + 1;
    final isCancelled = contract.status == ContractStatus.dibatalkan;
    final isSelesai = contract.status == ContractStatus.selesai;
    final isCompleted =
        !isCancelled && (isSelesai || stepNum < contract.currentStep);
    final isCurrent =
        !isCancelled && !isSelesai && stepNum == contract.currentStep;

    final leftColor = index == 0
        ? Colors.transparent
        : (!isCancelled && stepNum <= contract.currentStep
            ? TeraColors.blue
            : TeraColors.border);
    final rightColor = index == steps.length - 1
        ? Colors.transparent
        : (!isCancelled && stepNum < contract.currentStep
            ? TeraColors.blue
            : TeraColors.border);

    return Expanded(
      child: Column(
        children: [
          SizedBox(
            height: 24,
            child: Row(
              children: [
                Expanded(child: Container(height: 2, color: leftColor)),
                _stepDot(
                  isCompleted: isCompleted,
                  isCurrent: isCurrent,
                  isCancelled: isCancelled,
                ),
                Expanded(child: Container(height: 2, color: rightColor)),
              ],
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              steps[index],
              style: TextStyle(
                fontSize: 11,
                fontWeight: (isCurrent || isCompleted)
                    ? FontWeight.w700
                    : FontWeight.w500,
                color: isCurrent
                    ? TeraColors.blue
                    : (isCompleted ? TeraColors.navy : TeraColors.textMuted),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stepDot({
    required bool isCompleted,
    required bool isCurrent,
    required bool isCancelled,
  }) {
    if (isCompleted) {
      return Container(
        width: 22,
        height: 22,
        decoration: const BoxDecoration(
          color: TeraColors.blue,
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.check, size: 13, color: Colors.white),
      );
    }
    if (isCurrent) {
      return Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          color: TeraColors.surface,
          shape: BoxShape.circle,
          border: Border.all(color: TeraColors.blue, width: 2),
        ),
        child: Center(
          child: Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: TeraColors.blue,
              shape: BoxShape.circle,
            ),
          ),
        ),
      );
    }
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        color: isCancelled ? TeraColors.dangerBg : TeraColors.background,
        shape: BoxShape.circle,
        border: Border.all(
          color: isCancelled ? TeraColors.danger : TeraColors.border,
          width: 1.5,
        ),
      ),
    );
  }
}

class ContractDevicesPricingCard extends StatelessWidget {
  const ContractDevicesPricingCard({super.key, required this.contract});

  final ContractModel contract;

  @override
  Widget build(BuildContext context) {
    final hasPenalty = contract.slaPenaltyPercent > 0;
    final potonganBulanan = (contract.tarifDasarBulanan -
            contract.sewaEfektifBulanan)
        .clamp(0, contract.tarifDasarBulanan);
    final totalKontrak = contract.totalKontrak > 0
        ? contract.totalKontrak
        : (contract.sewaEfektifBulanan * contract.durasiBulan) + contract.otc;

    return ContractSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Perangkat & Biaya',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: TeraColors.navy,
            ),
          ),
          const SizedBox(height: 12),
          if (contract.items.isNotEmpty) ...[
            ...contract.items.map(_buildDeviceRow),
            const SizedBox(height: 4),
          ],
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: TeraColors.background,
              borderRadius: BorderRadius.circular(TeraRadius.input),
              border: Border.all(color: TeraColors.border),
            ),
            child: Column(
              children: [
                _PricingRow(
                  label: 'Tarif Dasar / Bln',
                  value: formatRupiah(contract.tarifDasarBulanan),
                ),
                if (hasPenalty) ...[
                  const SizedBox(height: 6),
                  _PricingRow(
                    label:
                        'Potongan SLA (-${_formatPercent(contract.slaPenaltyPercent)}%)',
                    value: '- ${formatRupiah(potonganBulanan)}',
                    valueColor: TeraColors.danger,
                    isBold: true,
                  ),
                ],
                const SizedBox(height: 6),
                _PricingRow(
                  label: 'Sewa Efektif / Bln',
                  value: formatRupiah(contract.sewaEfektifBulanan),
                  isBold: true,
                ),
                const SizedBox(height: 6),
                _PricingRow(
                  label: 'Biaya OTC',
                  value: formatRupiah(contract.otc),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Divider(),
                ),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Total Kontrak',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: TeraColors.navy,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          formatRupiah(totalKontrak),
                          style: TeraTheme.tabularNumber.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: TeraColors.blue,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeviceRow(ContractItemModel item) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: TeraColors.blueSoft,
              borderRadius: BorderRadius.circular(TeraRadius.input),
              border: Border.all(color: TeraColors.border),
            ),
            child: const Icon(
              Icons.cell_tower_rounded,
              size: 18,
              color: TeraColors.blue,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.namaUnit,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: TeraColors.navy,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      formatRupiah(item.subtotalBulanan),
                      style: TeraTheme.tabularNumber.copyWith(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: TeraColors.navy,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${item.kodeUnit} • ${item.qty}x ${formatRupiah(item.hargaSatuanBulanan)}/bln',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TeraTheme.tabularNumber.copyWith(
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
  }
}

class _PricingRow extends StatelessWidget {
  const _PricingRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.isBold = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool isBold;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
              color: isBold ? TeraColors.navy : TeraColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: TeraTheme.tabularNumber.copyWith(
            fontSize: 12.5,
            fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
            color: valueColor ?? TeraColors.navy,
          ),
        ),
      ],
    );
  }
}

class ContractDocumentsCard extends StatelessWidget {
  const ContractDocumentsCard({
    super.key,
    required this.contract,
    required this.onDownloadDocument,
    required this.onApproveOffer,
  });

  final ContractModel contract;
  final void Function(String name, String url) onDownloadDocument;
  final VoidCallback onApproveOffer;

  (String label, Color bg, Color fg) get _docBadge {
    if (contract.status == ContractStatus.dibatalkan) {
      return ('DIBATALKAN', TeraColors.dangerBg, TeraColors.danger);
    }
    if (contract.currentStep >= 3) {
      return ('DISETUJUI', TeraColors.successBg, TeraColors.success);
    }
    if (contract.currentStep == 2) {
      return ('PENAWARAN', TeraColors.warningBg, TeraColors.warning);
    }
    return ('REVIEW', TeraColors.blueSoft, TeraColors.blue);
  }

  @override
  Widget build(BuildContext context) {
    final (badgeLabel, bg, fg) = _docBadge;
    final canApprove =
        contract.currentStep == 2 && contract.status == ContractStatus.pengajuan;
    final docList = contract.documents;

    return ContractSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Penawaran & Dokumen',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: TeraColors.navy,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              BillingStatusBadge(
                label: badgeLabel,
                color: fg,
                background: bg,
                bordered: true,
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (docList.isNotEmpty)
            ...docList.map(
              (doc) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _DocumentTile(
                  name: doc.namaFile,
                  meta: '${doc.jenisDokumen} • ${doc.ukuranFormatted}',
                  onTap: () => onDownloadDocument(doc.namaFile, doc.fileUrl),
                ),
              ),
            )
          else
            _DocumentTile(
              name: contract.dokumenPdfName,
              meta: contract.dokumenPdfSize,
              onTap: () => onDownloadDocument(
                contract.dokumenPdfName,
                contract.dokumenPdfUrl,
              ),
            ),
          if (canApprove) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: onApproveOffer,
                icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                label: const Text(
                  'Setujui Penawaran',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DocumentTile extends StatelessWidget {
  const _DocumentTile({
    required this.name,
    required this.meta,
    required this.onTap,
  });

  final String name;
  final String meta;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(TeraRadius.input),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: TeraColors.background,
          borderRadius: BorderRadius.circular(TeraRadius.input),
          border: Border.all(color: TeraColors.border),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.picture_as_pdf_outlined,
              size: 20,
              color: TeraColors.danger,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: TeraColors.navy,
                    ),
                  ),
                  Text(
                    meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TeraTheme.tabularNumber.copyWith(
                      fontSize: 11,
                      color: TeraColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.download_rounded, size: 18, color: TeraColors.blue),
          ],
        ),
      ),
    );
  }
}
