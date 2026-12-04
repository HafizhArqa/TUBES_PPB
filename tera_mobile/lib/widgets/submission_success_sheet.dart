import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../constants/app_colors.dart';
import '../models/cart_models.dart';
import '../utils/currency_formatter.dart';
import 'app_dialogs.dart';

/// Bottom Sheet Konfirmasi Pengajuan Sukses + Preview Step 1 Tracking Kontrak (Handoff ke Modul 4).
class SubmissionSuccessBottomSheet extends StatelessWidget {
  final RentalRequestRecord record;
  final VoidCallback onOpenHistory;
  final VoidCallback onBackToCatalog;

  const SubmissionSuccessBottomSheet({
    super.key,
    required this.record,
    required this.onOpenHistory,
    required this.onBackToCatalog,
  });

  static Future<void> show(
    BuildContext context, {
    required RentalRequestRecord record,
    required VoidCallback onOpenHistory,
    required VoidCallback onBackToCatalog,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SubmissionSuccessBottomSheet(
        record: record,
        onOpenHistory: onOpenHistory,
        onBackToCatalog: onBackToCatalog,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const steps = ['Masuk', 'Tawar', 'Kontrak', 'Instalasi', 'Aktif'];

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 18),

              Container(
                width: 58,
                height: 58,
                decoration: const BoxDecoration(
                  color: AppColors.greenSoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  size: 34,
                  color: AppColors.greenSuccess,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Pengajuan Berhasil Dikirim!',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                record.requestCode,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryBlue,
                ),
              ),
              const SizedBox(height: 16),

              // 5-Step Progress Indicator (Step 1: Masuk)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: AppColors.scaffoldBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: List.generate(steps.length, (i) {
                    final active = i == 0;
                    return Expanded(
                      child: Column(
                        children: [
                          Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: active
                                  ? AppColors.primaryBlue
                                  : Colors.white,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: active
                                    ? AppColors.primaryBlue
                                    : AppColors.textMuted.withValues(
                                        alpha: 0.4,
                                      ),
                              ),
                            ),
                            child: Center(
                              child: active
                                  ? const Icon(
                                      Icons.check_rounded,
                                      size: 14,
                                      color: Colors.white,
                                    )
                                  : Text(
                                      '${i + 1}',
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            steps[i],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: active
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                              color: active
                                  ? AppColors.primaryBlue
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(height: 14),

              // Ringkasan Pengajuan
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    _SummaryLine(
                      label: 'Perusahaan Mitra',
                      value: record.company.namaPerusahaan,
                    ),
                    _SummaryLine(
                      label: 'Skema Transaksi',
                      value: record.scheme == TransactionScheme.kontrakSewa
                          ? '${record.scheme.title} • ${record.durationMonths} Bln'
                          : record.scheme.title,
                    ),
                    _SummaryLine(
                      label: 'Skema Pembayaran',
                      value: record.paymentPlan,
                    ),
                    _SummaryLine(
                      label: 'Perangkat',
                      value:
                          '${record.items.length} model (${record.totalUnits} unit)',
                    ),
                    _SummaryLine(
                      label: 'Lokasi Site',
                      value: record.siteLocation,
                    ),
                    const Divider(height: 16, color: AppColors.divider),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Estimasi Total',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          TeraFormatter.rupiah(record.estimatedTotal),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryBlue,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Tombol Salin Pesan WhatsApp Admin
              SizedBox(
                width: double.infinity,
                height: 44,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Clipboard.setData(
                      ClipboardData(text: record.whatsappMessage),
                    );
                    showFlashToast(
                      context,
                      'Pesan WhatsApp konfirmasi disalin ke clipboard.',
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.greenDark,
                    side: BorderSide(
                      color: AppColors.greenSuccess.withValues(alpha: 0.45),
                    ),
                    backgroundColor: AppColors.greenSoft,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                  icon: const Icon(Icons.chat_rounded, size: 18),
                  label: const Text(
                    'Salin Pesan Konfirmasi WhatsApp Admin',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        onBackToCatalog();
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textPrimary,
                        side: const BorderSide(color: AppColors.border),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11),
                        ),
                      ),
                      child: const Text(
                        'Ke Katalog',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        onOpenHistory();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryBlue,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11),
                        ),
                      ),
                      child: const Text(
                        'Pantau Riwayat',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryLine extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryLine({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 118,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

