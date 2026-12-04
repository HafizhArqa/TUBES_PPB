import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/tera_theme.dart';
import '../data/billing_repository.dart';
import '../models/invoice_model.dart';
import '../utils/billing_formatters.dart';

const int _maxFileBytes = 5 * 1024 * 1024;
const List<String> _allowedExtensions = ['jpg', 'jpeg', 'png', 'pdf'];
const List<String> _bankOptions = [
  'Bank Mandiri',
  'Bank BCA',
  'BNI',
  'BRI',
  'BSI',
  'CIMB Niaga',
  'Transfer Antar Bank',
];

class _ThousandsSeparatorInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return const TextEditingValue(text: '');
    final formatted = _groupThousands(digits);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

String _groupThousands(String digits) {
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final remaining = digits.length - i;
    buffer.write(digits[i]);
    if (remaining > 1 && remaining % 3 == 1) buffer.write('.');
  }
  return buffer.toString();
}

String _formatBytes(int bytes) {
  if (bytes >= 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }
  if (bytes >= 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  return '$bytes B';
}

class PaymentConfirmationSheet extends StatefulWidget {
  const PaymentConfirmationSheet({
    super.key,
    required this.invoice,
    this.recommendedCode,
  });

  final InvoiceModel invoice;
  final String? recommendedCode;

  static Future<bool?> show(
    BuildContext context, {
    required InvoiceModel invoice,
    String? recommendedCode,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: TeraColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(TeraRadius.sheet),
        ),
      ),
      builder: (_) => PaymentConfirmationSheet(
        invoice: invoice,
        recommendedCode: recommendedCode,
      ),
    );
  }

  @override
  State<PaymentConfirmationSheet> createState() =>
      _PaymentConfirmationSheetState();
}

class _PaymentConfirmationSheetState extends State<PaymentConfirmationSheet> {
  static final RegExp _trfRegex = RegExp(r'^TRF-\d{8}-\d{4}$');

  final _formKey = GlobalKey<FormState>();
  final _dateFormat = DateFormat('dd/MM/yyyy');

  late DateTime _tanggalTransfer;
  late final TextEditingController _tanggalController;
  late final TextEditingController _nominalController;
  late final TextEditingController _namaController;
  late final TextEditingController _kodeController;

  String _bank = _bankOptions.first;
  PlatformFile? _selectedFile;
  int _selectedSize = 0;
  String? _fileError;
  String? _submitError;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _tanggalTransfer = DateTime.now();
    _tanggalController = TextEditingController(
      text: _dateFormat.format(_tanggalTransfer),
    );
    _nominalController = TextEditingController(
      text: _groupThousands(widget.invoice.effectiveSisaTagihan.toString()),
    );
    _namaController = TextEditingController();
    final initialCode = widget.recommendedCode;
    _kodeController = TextEditingController(
      text: (initialCode != null && _trfRegex.hasMatch(initialCode))
          ? initialCode
          : generateTrfCode(date: _tanggalTransfer),
    );
  }

  @override
  void dispose() {
    _tanggalController.dispose();
    _nominalController.dispose();
    _namaController.dispose();
    _kodeController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _tanggalTransfer,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (picked == null) return;
    setState(() {
      _tanggalTransfer = picked;
      _tanggalController.text = _dateFormat.format(picked);
      _kodeController.text = generateTrfCode(date: picked);
    });
  }

  void _refreshCode() {
    setState(() {
      _kodeController.text = generateTrfCode(date: _tanggalTransfer);
    });
  }

  Future<void> _pickFile() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: _allowedExtensions,
    );
    if (file == null) return;
    final size = await file.length() ?? 0;
    final ext = (file.extension ?? file.name.split('.').last).toLowerCase();
    if (!mounted) return;

    setState(() {
      if (!_allowedExtensions.contains(ext)) {
        _selectedFile = null;
        _selectedSize = 0;
        _fileError = 'Format wajib JPG, PNG, atau PDF.';
      } else if (size > _maxFileBytes) {
        _selectedFile = null;
        _selectedSize = 0;
        _fileError = 'Ukuran ${_formatBytes(size)} melebihi 5 MB.';
      } else {
        _selectedFile = file;
        _selectedSize = size;
        _fileError = null;
      }
    });
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    final formValid = _formKey.currentState?.validate() ?? false;
    if (_selectedFile == null) {
      setState(() => _fileError ??= 'Bukti transfer wajib diunggah.');
    }
    if (!formValid || _selectedFile == null || _fileError != null) return;

    setState(() {
      _isSubmitting = true;
      _submitError = null;
    });

    final file = _selectedFile!;
    final nominal = int.parse(
      _nominalController.text.replaceAll(RegExp(r'[^0-9]'), ''),
    );

    try {
      final fileBytes = file.path == null ? await file.readAsBytes() : null;
      final msg = await BillingRepository.instance.submitPaymentConfirmation(
        invoice: widget.invoice,
        tanggalTransfer: _tanggalTransfer,
        nominal: nominal,
        namaPengirim: _namaController.text.trim(),
        bankPengirim: _bank,
        kodeTransfer: _kodeController.text.trim().toUpperCase(),
        fileName: file.name,
        filePath: file.path,
        fileBytes: fileBytes,
      );
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop(true);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: TeraColors.success,
            content: Text(msg),
          ),
        );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _submitError = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildHandleAndHeader(),
              const SizedBox(height: 12),
              _buildSummaryBox(),
              if (_submitError != null) ...[
                const SizedBox(height: 10),
                _ErrorBanner(message: _submitError!),
              ],
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _dateField()),
                  const SizedBox(width: 10),
                  Expanded(child: _nominalField()),
                ],
              ),
              const SizedBox(height: 12),
              _labeledField(
                'Nama Pengirim',
                TextFormField(
                  controller: _namaController,
                  textCapitalization: TextCapitalization.words,
                  decoration: _inputDecoration(hint: 'Nama pengirim'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                ),
              ),
              const SizedBox(height: 12),
              _buildBankAndCodeRow(),
              const SizedBox(height: 12),
              _buildUploadArea(),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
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
                      : const Text(
                          'Kirim Konfirmasi',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHandleAndHeader() {
    return Column(
      children: [
        Center(
          child: Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: TeraColors.border,
              borderRadius: BorderRadius.circular(TeraRadius.pill),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Konfirmasi Bayar',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: TeraColors.navy,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Tutup',
              icon: const Icon(Icons.close, size: 20),
              onPressed: () => Navigator.of(context).pop(false),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSummaryBox() {
    final inv = widget.invoice;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: TeraColors.blueSoft,
        borderRadius: BorderRadius.circular(TeraRadius.input),
        border: Border.all(color: TeraColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${inv.nomorInvoice} • ${inv.periodeLabel}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TeraTheme.tabularNumber.copyWith(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: TeraColors.navy,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            formatRupiah(inv.effectiveSisaTagihan),
            style: TeraTheme.tabularNumber.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: TeraColors.danger,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBankAndCodeRow() {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 340) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 5, child: _bankField(compact: true)),
              const SizedBox(width: 10),
              Expanded(flex: 6, child: _codeField(compact: true)),
            ],
          );
        }
        return Column(
          children: [
            _bankField(compact: false),
            const SizedBox(height: 12),
            _codeField(compact: false),
          ],
        );
      },
    );
  }

  Widget _dateField() {
    return _labeledField(
      'Tanggal Transfer',
      TextFormField(
        controller: _tanggalController,
        readOnly: true,
        onTap: _pickDate,
        style: TeraTheme.tabularNumber.copyWith(fontSize: 13.5),
        decoration: _inputDecoration(
          compact: true,
          suffixIcon: const Icon(
            Icons.calendar_today_outlined,
            size: 17,
            color: TeraColors.textSecondary,
          ),
        ),
        validator: (v) => (v == null || v.isEmpty) ? 'Wajib diisi' : null,
      ),
    );
  }

  Widget _nominalField() {
    return _labeledField(
      'Nominal (Rp)',
      TextFormField(
        controller: _nominalController,
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          _ThousandsSeparatorInputFormatter(),
        ],
        style: TeraTheme.tabularNumber.copyWith(fontSize: 13.5),
        decoration: _inputDecoration(compact: true),
        validator: (v) {
          final value = int.tryParse((v ?? '').replaceAll('.', '')) ?? 0;
          return value >= 1000 ? null : 'Min. Rp 1.000';
        },
      ),
    );
  }

  Widget _bankField({required bool compact}) {
    return _labeledField(
      'Bank Pengirim',
      DropdownButtonFormField<String>(
        initialValue: _bank,
        isExpanded: true,
        decoration: _inputDecoration(compact: compact),
        items: _bankOptions
            .map(
              (b) => DropdownMenuItem<String>(
                value: b,
                child: Text(b, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            )
            .toList(),
        onChanged: (v) {
          if (v != null) setState(() => _bank = v);
        },
      ),
    );
  }

  Widget _codeField({required bool compact}) {
    return _labeledField(
      'Kode Transfer',
      TextFormField(
        controller: _kodeController,
        readOnly: true,
        style: TeraTheme.tabularNumber.copyWith(fontSize: 12),
        decoration: _inputDecoration(
          compact: compact,
          suffixIcon: IconButton(
            tooltip: 'Buat kode baru',
            padding: EdgeInsets.zero,
            iconSize: 18,
            color: TeraColors.blue,
            icon: const Icon(Icons.refresh),
            onPressed: _refreshCode,
          ),
        ),
        validator: (v) => (v == null || !_trfRegex.hasMatch(v.trim()))
            ? 'Format TRF-YYYYMMDD-XXXX'
            : null,
      ),
    );
  }

  Widget _buildUploadArea() {
    final file = _selectedFile;
    final hasError = _fileError != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel('Bukti Transfer'),
        InkWell(
          borderRadius: BorderRadius.circular(TeraRadius.card),
          onTap: _isSubmitting ? null : _pickFile,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: hasError ? TeraColors.dangerBg : TeraColors.blueSoft,
              borderRadius: BorderRadius.circular(TeraRadius.card),
              border: Border.all(
                color: hasError ? TeraColors.danger : TeraColors.border,
              ),
            ),
            child: file == null
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.cloud_upload_outlined,
                        size: 22,
                        color: hasError ? TeraColors.danger : TeraColors.blue,
                      ),
                      const SizedBox(width: 8),
                      const Flexible(
                        child: Text(
                          'JPG, PNG, PDF • Maks 5 MB',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: TeraColors.navy,
                          ),
                        ),
                      ),
                    ],
                  )
                : Row(
                    children: [
                      Icon(
                        file.extension?.toLowerCase() == 'pdf'
                            ? Icons.picture_as_pdf_outlined
                            : Icons.image_outlined,
                        color: TeraColors.blue,
                        size: 24,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              file.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: TeraColors.textPrimary,
                              ),
                            ),
                            Text(
                              _formatBytes(_selectedSize),
                              style: TeraTheme.tabularNumber.copyWith(
                                fontSize: 11,
                                color: TeraColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Ganti',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: TeraColors.blue,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              _fileError!,
              style: const TextStyle(fontSize: 11.5, color: TeraColors.danger),
            ),
          ),
      ],
    );
  }

  InputDecoration _inputDecoration({
    String? hint,
    Widget? suffixIcon,
    bool compact = false,
  }) {
    return InputDecoration(
      hintText: hint,
      isDense: true,
      contentPadding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 12,
        vertical: 12,
      ),
      suffixIcon: suffixIcon,
      suffixIconConstraints: const BoxConstraints.tightFor(
        width: 36,
        height: 36,
      ),
    );
  }

  Widget _fieldLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: TeraColors.textSecondary,
        ),
      ),
    );
  }

  Widget _labeledField(String label, Widget child) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [_fieldLabel(label), child],
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: TeraColors.dangerBg,
        borderRadius: BorderRadius.circular(TeraRadius.input),
        border: Border.all(color: TeraColors.danger),
      ),
      child: Text(
        message,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: TeraColors.danger,
        ),
      ),
    );
  }
}
