import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/tera_theme.dart';
import '../data/billing_repository.dart';
import '../models/contract_model.dart';

const int _maxAddendumFileBytes = 5 * 1024 * 1024;
const List<String> _addendumAllowedExt = ['pdf', 'jpg', 'jpeg', 'png'];

class AddendumRequestSheet extends StatefulWidget {
  final ContractModel contract;

  const AddendumRequestSheet({super.key, required this.contract});

  static Future<String?> show(
    BuildContext context, {
    required ContractModel contract,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: TeraColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(TeraRadius.sheet),
        ),
      ),
      builder: (_) => AddendumRequestSheet(contract: contract),
    );
  }

  @override
  State<AddendumRequestSheet> createState() => _AddendumRequestSheetState();
}

class _AddendumRequestSheetState extends State<AddendumRequestSheet> {
  static const List<String> _changeTypes = [
    'Tambah Unit',
    'Kurangi Unit',
    'Pindah Site',
    'Tambah Kanal Frekuensi',
  ];

  final _formKey = GlobalKey<FormState>();
  final _dateFormat = DateFormat('dd/MM/yyyy');
  final _detailController = TextEditingController();
  late final TextEditingController _dateController;

  String _selectedType = _changeTypes.first;
  DateTime _tanggalEfektif = DateTime.now().add(const Duration(days: 7));
  PlatformFile? _selectedFile;
  String? _fileError;
  String? _submitError;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _dateController = TextEditingController(
      text: _dateFormat.format(_tanggalEfektif),
    );
  }

  @override
  void dispose() {
    _detailController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  Future<void> _pickEffectiveDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _tanggalEfektif,
      firstDate: DateTime.now(),
      lastDate: DateTime(2032),
    );
    if (picked == null) return;
    setState(() {
      _tanggalEfektif = picked;
      _dateController.text = _dateFormat.format(picked);
    });
  }

  Future<void> _pickFile() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: _addendumAllowedExt,
    );
    if (file == null) return;
    final size = await file.length() ?? 0;
    final ext = (file.extension ?? file.name.split('.').last).toLowerCase();
    if (!mounted) return;

    setState(() {
      if (!_addendumAllowedExt.contains(ext)) {
        _selectedFile = null;
        _fileError = 'Format wajib PDF, JPG, atau PNG.';
      } else if (size > _maxAddendumFileBytes) {
        _selectedFile = null;
        _fileError = 'Ukuran maksimal 5 MB.';
      } else {
        _selectedFile = file;
        _fileError = null;
      }
    });
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isSubmitting = true;
      _submitError = null;
    });

    try {
      final pickedFile = _selectedFile;
      final fileBytes =
          (pickedFile != null && pickedFile.path == null)
              ? await pickedFile.readAsBytes()
              : null;
      final msg = await BillingRepository.instance.requestAddendum(
        contract: widget.contract,
        judulAddendum: _selectedType,
        tanggalEfektif: _tanggalEfektif,
        catatan: _detailController.text.trim(),
        filePath: pickedFile?.path,
        fileBytes: fileBytes,
        fileName: pickedFile?.name,
      );
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop(_selectedType);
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
    final viewInsets = MediaQuery.viewInsetsOf(context);

    return Padding(
      padding: EdgeInsets.only(bottom: viewInsets.bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),
                const Divider(),
                const SizedBox(height: 12),
                _buildContractInfo(),
                if (_submitError != null) ...[
                  const SizedBox(height: 10),
                  _buildErrorBox(_submitError!),
                ],
                const SizedBox(height: 12),
                _buildTypeAndDateFields(),
                const SizedBox(height: 12),
                const Text(
                  'Detail Perubahan',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: TeraColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _detailController,
                  minLines: 2,
                  maxLines: 3,
                  style: const TextStyle(fontSize: 13),
                  decoration: const InputDecoration(
                    hintText: 'Detail perubahan',
                  ),
                  validator: (v) => (v == null || v.trim().length < 10)
                      ? 'Minimal 10 karakter'
                      : null,
                ),
                const SizedBox(height: 12),
                _buildAttachmentPicker(),
                const SizedBox(height: 16),
                _buildActions(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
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
            const Icon(Icons.note_add_outlined, size: 19, color: TeraColors.navy),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Ajukan Addendum',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: TeraColors.navy,
                ),
              ),
            ),
            IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close, size: 20),
              tooltip: 'Tutup',
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildContractInfo() {
    return Container(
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
          Text(
            widget.contract.nomorKontrak,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TeraTheme.tabularNumber.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: TeraColors.navy,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            widget.contract.lokasiSite,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              color: TeraColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypeAndDateFields() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 6,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Jenis Perubahan',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: TeraColors.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: _selectedType,
                isExpanded: true,
                decoration: const InputDecoration(isDense: true),
                items: _changeTypes
                    .map(
                      (type) => DropdownMenuItem<String>(
                        value: type,
                        child: Text(
                          type,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _selectedType = v);
                },
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 5,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Tgl Efektif',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: TeraColors.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _dateController,
                readOnly: true,
                onTap: _pickEffectiveDate,
                style: TeraTheme.tabularNumber.copyWith(fontSize: 13),
                decoration: const InputDecoration(
                  isDense: true,
                  suffixIcon: Icon(Icons.calendar_today_outlined, size: 16),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAttachmentPicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Lampiran (Opsional)',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: TeraColors.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        InkWell(
          onTap: _isSubmitting ? null : _pickFile,
          borderRadius: BorderRadius.circular(TeraRadius.input),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              color: TeraColors.blueSoft,
              borderRadius: BorderRadius.circular(TeraRadius.input),
              border: Border.all(
                color: _fileError != null ? TeraColors.danger : TeraColors.border,
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.attach_file,
                  size: 18,
                  color: TeraColors.blue,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _selectedFile?.name ?? 'PDF, JPG, PNG • Maks 5 MB',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: TeraColors.navy,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_fileError != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              _fileError!,
              style: const TextStyle(fontSize: 11.5, color: TeraColors.danger),
            ),
          ),
      ],
    );
  }

  Widget _buildActions() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
            child: const Text(
              'Batal',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 2,
          child: ElevatedButton(
            onPressed: _isSubmitting ? null : _submit,
            style: ElevatedButton.styleFrom(
              backgroundColor: TeraColors.navy,
              foregroundColor: Colors.white,
            ),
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
                    'Kirim Addendum',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildErrorBox(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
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
