import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_models.dart';
import '../../core/api/tera_repository.dart';
import '../../core/state/badge_store.dart';
import '../../core/state/company_store.dart';
import '../../core/state/toast_store.dart';
import '../../core/theme/tera_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/trf_code_generator.dart';
import '../../shared/components/bottom_sheet_frame.dart';
import '../../shared/components/status_pill.dart';

/// Opens the concise Payment Confirmation Bottom Sheet for [invoice].
Future<bool?> showPaymentConfirmSheet(
  BuildContext context, {
  required PembayaranInvoiceDto invoice,
}) {
  return showTeraBottomSheet<bool>(
    context: context,
    builder: (_) => PaymentConfirmSheet(invoice: invoice),
  );
}

class PaymentConfirmSheet extends StatefulWidget {
  const PaymentConfirmSheet({super.key, required this.invoice});

  final PembayaranInvoiceDto invoice;

  @override
  State<PaymentConfirmSheet> createState() => _PaymentConfirmSheetState();
}

class _PaymentConfirmSheetState extends State<PaymentConfirmSheet> {
  static const int _maxFileBytes = 5 * 1024 * 1024; // 5 MB
  static const Set<String> _allowedExtensions = <String>{
    'jpg',
    'jpeg',
    'png',
    'pdf',
  };
  static const List<String> _bankOptions = <String>[
    'Bank Mandiri',
    'BCA',
    'BNI',
    'BRI',
    'BSI',
    'Lainnya',
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _dateController;
  late final TextEditingController _amountController;
  late final TextEditingController _senderNameController;
  late final TextEditingController _trfCodeController;

  DateTime _transferDate = DateTime.now();
  String _selectedBank = _bankOptions.first;
  String? _selectedFileName;
  String? _selectedFilePath;
  Uint8List? _selectedFileBytes;
  int? _selectedFileSizeBytes;
  String? _fileError;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final activeCompany =
        context.read<CompanyStore>().activePelanggan?.namaPerusahaan ?? '';
    _dateController = TextEditingController(
      text: DateFormatter.formatNumeric(_transferDate),
    );
    _amountController = TextEditingController(
      text: CurrencyFormatter.format(
        widget.invoice.totalKewajiban,
        withSymbol: false,
      ),
    );
    _senderNameController = TextEditingController(text: activeCompany);
    _trfCodeController = TextEditingController(
      text: TrfCodeGenerator.generate(date: _transferDate),
    );
  }

  @override
  void dispose() {
    _dateController.dispose();
    _amountController.dispose();
    _senderNameController.dispose();
    _trfCodeController.dispose();
    super.dispose();
  }

  Future<void> _pickTransferDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _transferDate,
      firstDate: DateTime(2024),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _transferDate = picked;
      _dateController.text = DateFormatter.formatNumeric(picked);
      _trfCodeController.text = TrfCodeGenerator.generate(date: picked);
    });
  }

  void _refreshTrfCode() {
    setState(() {
      _trfCodeController.text = TrfCodeGenerator.generate(date: _transferDate);
    });
  }

  Future<void> _pickProofFile() async {
    setState(() => _fileError = null);

    try {
      final file = await FilePicker.pickFile(
        dialogTitle: 'Pilih Bukti Transfer (JPG, PNG, PDF maks. 5 MB)',
        type: FileType.custom,
        allowedExtensions: _allowedExtensions.toList(),
      );
      if (file == null || !mounted) return;

      final ext = (file.extension ?? _extractExtension(file.name))
          .toLowerCase()
          .trim();
      if (!_allowedExtensions.contains(ext)) {
        const msg = 'Gunakan format JPG, PNG, atau PDF.';
        setState(() => _fileError = msg);
        ToastStore.showError(context, msg);
        return;
      }

      final fileSize = file.lengthSync() ?? await file.length();
      if (!mounted) return;

      if (fileSize != null && fileSize > _maxFileBytes) {
        const msg = 'Ukuran file melebihi batas 5 MB.';
        setState(() => _fileError = msg);
        ToastStore.showError(context, msg);
        return;
      }

      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _selectedFileName = file.name;
        _selectedFilePath = file.path ?? file.name;
        _selectedFileBytes = bytes;
        _selectedFileSizeBytes = fileSize ?? bytes.length;
        _fileError = null;
      });
    } catch (_) {
      if (!mounted) return;
      ToastStore.showError(context, 'Tidak dapat membuka pemilih file.');
    }
  }

  void _attachMockProofSample() {
    setState(() {
      _selectedFileName = '${_trfCodeController.text}_struk.pdf';
      _selectedFilePath = '/mock/uploads/${_trfCodeController.text}.pdf';
      _selectedFileSizeBytes = 428 * 1024;
      _fileError = null;
    });
  }

  String _extractExtension(String name) {
    final dotIdx = name.lastIndexOf('.');
    if (dotIdx == -1 || dotIdx == name.length - 1) return '';
    return name.substring(dotIdx + 1);
  }

  String _formatFileSize(int bytes) {
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
    }
    return '${(bytes / 1024).toStringAsFixed(0)} KB';
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    if (!_formKey.currentState!.validate()) return;

    if (_selectedFileName == null) {
      setState(() => _fileError = 'Unggah bukti transfer terlebih dahulu.');
      return;
    }

    final trfCode = _trfCodeController.text.trim().toUpperCase();
    if (!TrfCodeGenerator.isValid(trfCode)) {
      ToastStore.showError(context, 'Format kode TRF tidak valid.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _isSubmitting = true);

    final repo = context.read<TeraRepository>();
    final companyStore = context.read<CompanyStore>();
    final badgeStore = context.read<BadgeStore>();
    final rootNav = Navigator.of(context, rootNavigator: true);
    final navigator = Navigator.of(context);
    final companyId = companyStore.activePelanggan?.idPelanggan ?? 101;

    try {
      await repo.submitPaymentConfirmation(
        idInvoice: widget.invoice.idInvoice,
        tanggalTransfer: _transferDate,
        nominalTransfer: CurrencyFormatter.parse(_amountController.text),
        namaPengirim: _senderNameController.text.trim(),
        bankPengirim: _selectedBank,
        kodeTransfer: trfCode,
        buktiTransferPath: _selectedFilePath,
        buktiTransferBytes: _selectedFileBytes,
        buktiTransferFileName: _selectedFileName,
      );

      final notifs = await repo.getNotifications(companyId);
      for (final notif in notifs) {
        if (!notif.isRead && notif.invoiceId == widget.invoice.idInvoice) {
          await repo.markNotificationRead(notif.id);
        }
      }
      final summary = await badgeStore.syncForCompany(companyId);
      companyStore.setHasActiveUnpaidBills(summary.unpaidInvoiceCount > 0);

      if (navigator.canPop()) {
        navigator.pop(true);
      }
      if (rootNav.mounted) {
        ToastStore.showSuccess(rootNav.context, 'Bukti bayar $trfCode terkirim.');
      }
    } on ApiException catch (e) {
      if (rootNav.mounted) {
        ToastStore.showError(rootNav.context, e.message);
      }
      if (mounted) setState(() => _isSubmitting = false);
    } catch (_) {
      if (rootNav.mounted) {
        ToastStore.showError(rootNav.context, 'Gagal mengirim bukti transfer.');
      }
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final invoice = widget.invoice;

    return BottomSheetFrame(
      title: 'Konfirmasi Pembayaran',
      subtitle: invoice.nomorInvoice,
      titleIcon: Icons.receipt_long_rounded,
      contentPadding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
      footer: Row(
        children: <Widget>[
          Expanded(
            child: OutlinedButton(
              onPressed: _isSubmitting
                  ? null
                  : () => Navigator.of(context).pop(false),
              child: const Text('Batal'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: ElevatedButton(
              onPressed: _isSubmitting ? null : _submit,
              child: _isSubmitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Kirim Bukti'),
            ),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // Compact 1-Row Target Amount Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: TeraColors.pageBackground,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: <Widget>[
                  StatusPill(
                    label: 'Angsuran #${invoice.terminKe}',
                    variant: StatusPillVariant.info,
                    compact: true,
                  ),
                  if (invoice.hasSlaDeduction) ...<Widget>[
                    const SizedBox(width: 6),
                    StatusPill(
                      label:
                          'SLA -${invoice.potonganSlaPersen.toStringAsFixed(0)}%',
                      variant: StatusPillVariant.success,
                      compact: true,
                    ),
                  ],
                  const SizedBox(width: 8),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        CurrencyFormatter.format(invoice.totalKewajiban),
                        style: TeraTextStyles.currency(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: TeraColors.primaryNavy,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Row 1: Tanggal & Nominal
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const _SheetLabel('Tanggal'),
                      TextFormField(
                        controller: _dateController,
                        readOnly: true,
                        onTap: _isSubmitting ? null : _pickTransferDate,
                        style: TeraTextStyles.code(
                          fontSize: 13,
                          color: TeraColors.textPrimary,
                        ),
                        decoration: const InputDecoration(
                          suffixIcon: Icon(
                            Icons.calendar_today_outlined,
                            size: 17,
                            color: TeraColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const _SheetLabel('Nominal (Rp)'),
                      TextFormField(
                        controller: _amountController,
                        enabled: !_isSubmitting,
                        keyboardType: TextInputType.number,
                        inputFormatters: <TextInputFormatter>[
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                        ],
                        style: TeraTextStyles.currency(fontSize: 13.5),
                        validator: (v) => CurrencyFormatter.parse(v ?? '') <= 0
                            ? 'Nominal tidak valid'
                            : null,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Nama Pengirim
            const _SheetLabel('Nama Pengirim'),
            TextFormField(
              controller: _senderNameController,
              enabled: !_isSubmitting,
              textCapitalization: TextCapitalization.words,
              validator: (v) => (v == null || v.trim().length < 2)
                  ? 'Wajib diisi'
                  : null,
              decoration: const InputDecoration(
                hintText: 'Nama pemilik rekening',
              ),
            ),
            const SizedBox(height: 14),

            // Row 2: Bank & Kode TRF + Refresh
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const _SheetLabel('Bank Pengirim'),
                      DropdownButtonFormField<String>(
                        key: ValueKey<String>(_selectedBank),
                        initialValue: _selectedBank,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                        ),
                        items: _bankOptions
                            .map(
                              (bank) => DropdownMenuItem<String>(
                                value: bank,
                                child: Text(
                                  bank,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: _isSubmitting
                            ? null
                            : (v) {
                                if (v != null) {
                                  setState(() => _selectedBank = v);
                                }
                              },
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const _SheetLabel('Kode TRF'),
                      TextFormField(
                        controller: _trfCodeController,
                        readOnly: true,
                        style: TeraTextStyles.code(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: TeraColors.primaryNavy,
                        ),
                        decoration: InputDecoration(
                          contentPadding: const EdgeInsets.fromLTRB(
                            10,
                            12,
                            4,
                            12,
                          ),
                          suffixIcon: IconButton(
                            onPressed: _isSubmitting ? null : _refreshTrfCode,
                            tooltip: 'Acak kode TRF',
                            constraints: const BoxConstraints(
                              minWidth: 36,
                              minHeight: 36,
                            ),
                            padding: EdgeInsets.zero,
                            icon: const Icon(
                              Icons.refresh_rounded,
                              size: 18,
                              color: TeraColors.actionBlue,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Clean Icon-First Upload Area
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                const _SheetLabel('Bukti Transfer'),
                if (_selectedFileName == null)
                  GestureDetector(
                    onTap: _isSubmitting ? null : _attachMockProofSample,
                    child: const Padding(
                      padding: EdgeInsets.only(bottom: 5),
                      child: Text(
                        'Pakai Contoh',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: TeraColors.actionBlue,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            Material(
              color: TeraColors.infoSoft,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                onTap: _isSubmitting ? null : _pickProofFile,
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _fileError != null
                          ? TeraColors.danger
                          : TeraColors.infoBorder,
                    ),
                  ),
                  child: _selectedFileName == null
                      ? Row(
                          children: <Widget>[
                            Container(
                              width: 40,
                              height: 40,
                              decoration: const BoxDecoration(
                                color: TeraColors.cardSurface,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.cloud_upload_outlined,
                                size: 21,
                                color: TeraColors.actionBlue,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    'Unggah Bukti Transfer',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: TeraColors.primaryNavy,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'JPG, PNG, PDF • Maks. 5 MB',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: TeraColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: TeraColors.actionBlue,
                            ),
                          ],
                        )
                      : Row(
                          children: <Widget>[
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: TeraColors.successSoft,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.description_outlined,
                                size: 19,
                                color: TeraColors.successDark,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    _selectedFileName!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: TeraColors.textPrimary,
                                    ),
                                  ),
                                  if (_selectedFileSizeBytes != null)
                                    Text(
                                      _formatFileSize(_selectedFileSizeBytes!),
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: TeraColors.successDark,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: _isSubmitting
                                  ? null
                                  : () => setState(() {
                                      _selectedFileName = null;
                                      _selectedFilePath = null;
                                      _selectedFileSizeBytes = null;
                                    }),
                              tooltip: 'Hapus lampiran',
                              icon: const Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: TeraColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
            if (_fileError != null) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                _fileError!,
                style: const TextStyle(
                  fontSize: 12,
                  color: TeraColors.danger,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SheetLabel extends StatelessWidget {
  const _SheetLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: TeraColors.textPrimary,
        ),
      ),
    );
  }
}
