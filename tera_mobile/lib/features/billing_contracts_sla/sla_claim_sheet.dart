import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_models.dart';
import '../../core/api/tera_repository.dart';
import '../../core/state/auth_store.dart';
import '../../core/state/badge_store.dart';
import '../../core/state/company_store.dart';
import '../../core/state/toast_store.dart';
import '../../core/theme/tera_theme.dart';
import '../../models/app_state.dart' show AppState;
import '../../shared/components/bottom_sheet_frame.dart';
import '../../shared/components/status_pill.dart';

/// Opens the web-aligned SLA Claim Bottom Sheet (strictly restricted to active contracts).
Future<bool?> showSlaClaimSheet(
  BuildContext context, {
  required List<KontrakSewaDto> activeContracts,
  int? initialContractId,
}) {
  return showTeraBottomSheet<bool>(
    context: context,
    builder: (_) => SlaClaimSheet(
      activeContracts: activeContracts,
      initialContractId: initialContractId,
    ),
  );
}

class SlaClaimSheet extends StatefulWidget {
  const SlaClaimSheet({
    super.key,
    required this.activeContracts,
    this.initialContractId,
  });

  final List<KontrakSewaDto> activeContracts;
  final int? initialContractId;

  @override
  State<SlaClaimSheet> createState() => _SlaClaimSheetState();
}

class _SlaClaimSheetState extends State<SlaClaimSheet> {
  static const int _maxFileBytes = 5 * 1024 * 1024; // 5 MB
  static const Set<String> _allowedExtensions = <String>{
    'jpg',
    'jpeg',
    'png',
    'pdf',
  };

  /// Exact 6 SLA disturbance categories matching https://www.tera-utel.com/pelanggan/riwayat
  static const List<(SlaPriority, String)> _categoryOptions =
      <(SlaPriority, String)>[
        (SlaPriority.kritis, 'Repeater / Base Station Down (Kritis)'),
        (SlaPriority.tinggi, 'Perangkat Rusak / Mati Total (Tinggi)'),
        (SlaPriority.tinggi, 'Permintaan Tukar Unit 1×24 Jam (Tinggi)'),
        (SlaPriority.normal, 'Gangguan Sinyal / Frekuensi (Normal)'),
        (SlaPriority.normal, 'Kerusakan Baterai / Antena / Kabel (Normal)'),
        (SlaPriority.rendah, 'Maintenance Berkala / Kalibrasi (Rendah)'),
      ];

  final _formKey = GlobalKey<FormState>();
  final _siteController = TextEditingController();
  final _qtyController = TextEditingController(text: '1');
  final _summaryController = TextEditingController();
  final _chronologyController = TextEditingController();

  late List<KontrakSewaDto> _eligibleContracts;
  KontrakSewaDto? _selectedContract;
  RentalRequestItemDto? _selectedItem;
  int _selectedCategoryIndex = 1;
  bool _claimUnitSwap24h = false;

  // Optional supporting photo / document attachment
  String? _attachedFileName;
  String? _attachedFilePath;
  Uint8List? _attachedFileBytes;
  int? _attachedFileSizeBytes;
  String? _fileError;

  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    // Golden Rule #4: Strictly filter only contracts with status `aktif`.
    _eligibleContracts = widget.activeContracts
        .where((c) => c.canClaimSla)
        .toList();

    if (_eligibleContracts.isNotEmpty) {
      _selectedContract = _eligibleContracts.firstWhere(
        (c) => c.idRequest == widget.initialContractId,
        orElse: () => _eligibleContracts.first,
      );
      _syncContractDefaults(_selectedContract!);
    }
  }

  @override
  void dispose() {
    _siteController.dispose();
    _qtyController.dispose();
    _summaryController.dispose();
    _chronologyController.dispose();
    super.dispose();
  }

  void _syncContractDefaults(KontrakSewaDto contract) {
    _selectedItem = contract.items.isNotEmpty ? contract.items.first : null;
    _qtyController.text = '1';
    _siteController.text = contract.lokasiSite;
  }

  Future<void> _pickAttachment() async {
    setState(() => _fileError = null);

    try {
      final file = await FilePicker.pickFile(
        dialogTitle: 'Pilih Foto / Dokumen Bukti (JPG, PNG, PDF maks. 5 MB)',
        type: FileType.custom,
        allowedExtensions: _allowedExtensions.toList(),
      );
      if (file == null || !mounted) return;

      final ext = (file.extension ?? _extractExtension(file.name))
          .toLowerCase()
          .trim();
      if (!_allowedExtensions.contains(ext)) {
        const msg = 'Format didukung: JPG, PNG, atau PDF.';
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
        _attachedFileName = file.name;
        _attachedFilePath = file.path ?? file.name;
        _attachedFileBytes = bytes;
        _attachedFileSizeBytes = fileSize ?? bytes.length;
        _fileError = null;
      });
    } catch (_) {
      if (!mounted) return;
      ToastStore.showError(context, 'Tidak dapat membuka pemilih berkas.');
    }
  }

  void _attachMockEvidenceSample() {
    final code = _selectedContract?.nomorKontrak.replaceAll('/', '_') ?? 'SLA';
    setState(() {
      _attachedFileName = 'bukti_gangguan_$code.jpg';
      _attachedFilePath = '/mock/sla_evidence/bukti_gangguan_$code.jpg';
      _attachedFileSizeBytes = 312 * 1024;
      _fileError = null;
    });
  }

  void _clearAttachment() {
    setState(() {
      _attachedFileName = null;
      _attachedFilePath = null;
      _attachedFileBytes = null;
      _attachedFileSizeBytes = null;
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
    return '${(bytes / 1024).clamp(1, 9999).toStringAsFixed(0)} KB';
  }

  Future<void> _submit() async {
    if (_isSubmitting || _selectedContract == null) return;
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    setState(() => _isSubmitting = true);

    final repo = context.read<TeraRepository>();
    final companyStore = context.read<CompanyStore>();
    final rootNav = Navigator.of(context, rootNavigator: true);
    final navigator = Navigator.of(context);
    final companyId = companyStore.activePelanggan?.idPelanggan ?? 101;
    final (priority, categoryLabel) = _categoryOptions[_selectedCategoryIndex];
    final item = _selectedItem;
    final parsedQty = int.tryParse(_qtyController.text.trim()) ?? 1;
    final rawSummary = _summaryController.text.trim();
    final effectiveSummary = rawSummary.isNotEmpty
        ? rawSummary
        : categoryLabel.split('(').first.trim();

    try {
      final ticket = await repo.createSlaTicket(
        idPelanggan: companyId,
        idRequest: _selectedContract!.idRequest,
        prioritas: priority,
        kategoriGangguan: categoryLabel,
        kodeUnit: item?.kodeUnit ?? 'UNIT-GENERAL',
        namaUnit: item?.namaUnit ?? _selectedContract!.judulProyek,
        jumlahUnit: parsedQty.clamp(1, item?.qty ?? 999),
        lokasiSite: _siteController.text.trim().isEmpty
            ? _selectedContract!.lokasiSite
            : _siteController.text.trim(),
        ringkasanKendala: effectiveSummary,
        kronologi: _chronologyController.text.trim(),
        klaimTukarUnit: _claimUnitSwap24h,
        buktiLampiranNama: _attachedFileName,
        buktiLampiranPath: _attachedFilePath,
        buktiLampiranBytes: _attachedFileBytes,
      );

      if (navigator.canPop()) {
        navigator.pop(true);
      }
      if (rootNav.mounted) {
        ToastStore.showSuccess(
          rootNav.context,
          'Tiket ${ticket.kodeTicket} berhasil dikirim.',
        );
      }
    } on ApiException catch (e) {
      if (rootNav.mounted) {
        ToastStore.showError(rootNav.context, e.message);
      }
      if (mounted) setState(() => _isSubmitting = false);
    } catch (_) {
      if (rootNav.mounted) {
        ToastStore.showError(rootNav.context, 'Gagal mengirim tiket SLA.');
      }
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_eligibleContracts.isEmpty || _selectedContract == null) {
      return BottomSheetFrame(
        title: 'Laporkan Gangguan / Klaim Garansi SLA',
        titleMaxLines: 2,
        titleIcon: Icons.headset_mic_rounded,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: TeraColors.warningSoft,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: TeraColors.warningBorder),
          ),
          child: const Row(
            children: <Widget>[
              Icon(
                Icons.lock_outline_rounded,
                size: 22,
                color: TeraColors.warningDark,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Klaim SLA hanya tersedia untuk kontrak berstatus Aktif.',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: TeraColors.warningDark,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final picName =
        context.watch<AuthStore>().user?.nama ??
        context.watch<CompanyStore>().activePelanggan?.picNama ??
        context.watch<AppState>().picName;
    final maxQty = _selectedItem?.qty ?? 99;

    return BottomSheetFrame(
      title: 'Laporkan Gangguan / Klaim Garansi SLA',
      subtitle:
          'Pilih kontrak aktif & jelaskan kendala perangkat agar tim teknis segera menindaklanjuti.',
      titleIcon: Icons.headset_mic_rounded,
      titleMaxLines: 2,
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
            child: ElevatedButton.icon(
              onPressed: _isSubmitting ? null : _submit,
              icon: _isSubmitting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.send_rounded, size: 16),
              label: const Text(
                'Kirim Tiket SLA',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // Section label matching web modal
            const Row(
              children: <Widget>[
                Icon(
                  Icons.description_outlined,
                  size: 15,
                  color: TeraColors.actionBlue,
                ),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'KONTRAK AKTIF & PERANGKAT TERDAMPAK',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                      color: TeraColors.primaryNavy,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // 1. Kontrak Sewa Aktif *
            const _SlaFieldLabel('Kontrak Sewa Aktif *'),
            DropdownButtonFormField<int>(
              key: ValueKey<int>(_selectedContract!.idRequest),
              initialValue: _selectedContract!.idRequest,
              isExpanded: true,
              items: _eligibleContracts
                  .map(
                    (c) => DropdownMenuItem<int>(
                      value: c.idRequest,
                      child: Text(
                        '${c.nomorKontrak} — ${c.judulProyek} - $picName',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: _isSubmitting
                  ? null
                  : (id) {
                      if (id == null) return;
                      final match = _eligibleContracts.firstWhere(
                        (c) => c.idRequest == id,
                      );
                      setState(() {
                        _selectedContract = match;
                        _syncContractDefaults(match);
                      });
                    },
            ),
            const SizedBox(height: 14),

            // 2. Kategori Gangguan / SLA * (Exact 6 web options)
            const _SlaFieldLabel('Kategori Gangguan / SLA *'),
            DropdownButtonFormField<int>(
              key: ValueKey<int>(_selectedCategoryIndex),
              initialValue: _selectedCategoryIndex,
              isExpanded: true,
              items: <DropdownMenuItem<int>>[
                for (var i = 0; i < _categoryOptions.length; i++)
                  DropdownMenuItem<int>(
                    value: i,
                    child: Text(
                      _categoryOptions[i].$2,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
              ],
              onChanged: _isSubmitting
                  ? null
                  : (idx) {
                      if (idx == null) return;
                      setState(() {
                        _selectedCategoryIndex = idx;
                        if (idx == 2) {
                          _claimUnitSwap24h = true;
                        }
                      });
                    },
            ),
            const SizedBox(height: 14),

            // 3. Lokasi Site (auto-filled from selected contract, editable)
            const _SlaFieldLabel('Lokasi Site'),
            TextFormField(
              controller: _siteController,
              enabled: !_isSubmitting,
              decoration: const InputDecoration(
                hintText: 'Contoh: Site Jakarta (Warehouse Marunda Hub)',
                prefixIcon: Icon(
                  Icons.location_on_outlined,
                  size: 18,
                  color: TeraColors.textMuted,
                ),
              ),
            ),
            const SizedBox(height: 14),

            // 4. Perangkat Terdampak (Dropdown) + Jumlah Unit (Numeric Input)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const _SlaFieldLabel('Perangkat Terdampak'),
                      DropdownButtonFormField<int>(
                        key: ValueKey<int?>(_selectedItem?.idUnit),
                        initialValue: _selectedItem?.idUnit,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 12,
                          ),
                        ),
                        items: _selectedContract!.items
                            .map(
                              (item) => DropdownMenuItem<int>(
                                value: item.idUnit,
                                child: Text(
                                  item.namaUnit,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: _isSubmitting
                            ? null
                            : (unitId) {
                                if (unitId == null) return;
                                final match = _selectedContract!.items
                                    .firstWhere((it) => it.idUnit == unitId);
                                setState(() {
                                  _selectedItem = match;
                                  final currentQty =
                                      int.tryParse(_qtyController.text) ?? 1;
                                  if (currentQty > match.qty) {
                                    _qtyController.text = '${match.qty}';
                                  }
                                });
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
                      const _SlaFieldLabel('Jumlah Unit'),
                      TextFormField(
                        controller: _qtyController,
                        enabled: !_isSubmitting,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        inputFormatters: <TextInputFormatter>[
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(3),
                        ],
                        validator: (value) {
                          final qty = int.tryParse((value ?? '').trim());
                          if (qty == null || qty < 1) {
                            return 'Min. 1';
                          }
                          if (qty > maxQty) {
                            return 'Maks. $maxQty';
                          }
                          return null;
                        },
                        decoration: const InputDecoration(
                          hintText: '1',
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // 5. Judul / Ringkasan Kendala
            const _SlaFieldLabel('Judul / Ringkasan Kendala'),
            TextFormField(
              controller: _summaryController,
              enabled: !_isSubmitting,
              maxLines: 1,
              decoration: const InputDecoration(
                hintText: 'Contoh: Radio HT CP1660 mati total saat operasional',
              ),
            ),
            const SizedBox(height: 14),

            // 6. Detail Kronologi & Kondisi Perangkat *
            const _SlaFieldLabel('Detail Kronologi & Kondisi Perangkat *'),
            TextFormField(
              controller: _chronologyController,
              enabled: !_isSubmitting,
              minLines: 3,
              maxLines: 4,
              validator: (v) => (v == null || v.trim().length < 8)
                  ? 'Jelaskan kronologi kendala minimal 8 karakter.'
                  : null,
              decoration: const InputDecoration(
                hintText:
                    'Jelaskan kendala di lapangan, nomor seri (jika ada), dan waktu kejadian...',
              ),
            ),
            const SizedBox(height: 14),

            // 7. Upload Dokumen / Foto Bukti Pendukung (opsional)
            const _SlaFieldLabel('Dokumen / Foto Bukti Pendukung (Opsional)'),
            _EvidenceUploadBox(
              fileName: _attachedFileName,
              fileSizeLabel: _attachedFileSizeBytes != null
                  ? _formatFileSize(_attachedFileSizeBytes!)
                  : null,
              errorText: _fileError,
              enabled: !_isSubmitting,
              onPickTap: _pickAttachment,
              onSampleTap: _attachMockEvidenceSample,
              onRemoveTap: _clearAttachment,
            ),
            const SizedBox(height: 14),

            // 8. Kartu Toggle Garansi Tukar Unit 1x24 Jam
            Container(
              decoration: BoxDecoration(
                color: _claimUnitSwap24h
                    ? TeraColors.infoSoft
                    : TeraColors.subtleSurface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _claimUnitSwap24h
                      ? TeraColors.infoBorder
                      : TeraColors.border,
                ),
              ),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(14),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: _isSubmitting
                      ? null
                      : () => setState(
                          () => _claimUnitSwap24h = !_claimUnitSwap24h,
                        ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 11, 8, 11),
                    child: Row(
                      children: <Widget>[
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: _claimUnitSwap24h
                                ? TeraColors.actionBlue.withValues(alpha: 0.14)
                                : TeraColors.cardSurface,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.swap_horiz_rounded,
                            size: 19,
                            color: TeraColors.actionBlue,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'Ajukan Klaim Garansi Tukar Unit 1×24 Jam',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: TeraColors.primaryNavy,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Aktifkan jika perangkat mati total atau memerlukan unit cadangan pengganti.',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: TeraColors.textSecondary,
                                  height: 1.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Switch(
                          value: _claimUnitSwap24h,
                          activeThumbColor: TeraColors.actionBlue,
                          onChanged: _isSubmitting
                              ? null
                              : (v) => setState(() => _claimUnitSwap24h = v),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EvidenceUploadBox extends StatelessWidget {
  const _EvidenceUploadBox({
    required this.enabled,
    required this.onPickTap,
    required this.onSampleTap,
    required this.onRemoveTap,
    this.fileName,
    this.fileSizeLabel,
    this.errorText,
  });

  final bool enabled;
  final VoidCallback onPickTap;
  final VoidCallback onSampleTap;
  final VoidCallback onRemoveTap;
  final String? fileName;
  final String? fileSizeLabel;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final hasFile = fileName != null && fileName!.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: hasFile ? TeraColors.successSoft : TeraColors.subtleSurface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: errorText != null
                  ? TeraColors.danger
                  : hasFile
                  ? TeraColors.successBorder
                  : TeraColors.cardBorder,
            ),
          ),
          child: hasFile
              ? Row(
                  children: <Widget>[
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: TeraColors.cardSurface,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.insert_drive_file_outlined,
                        size: 18,
                        color: TeraColors.successDark,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            fileName!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: TeraColors.textPrimary,
                            ),
                          ),
                          if (fileSizeLabel != null)
                            Text(
                              '$fileSizeLabel • Siap dilampirkan',
                              style: const TextStyle(
                                fontSize: 11,
                                color: TeraColors.successDark,
                              ),
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: enabled ? onPickTap : null,
                      tooltip: 'Ganti file',
                      constraints: const BoxConstraints(
                        minWidth: 34,
                        minHeight: 34,
                      ),
                      padding: EdgeInsets.zero,
                      icon: const Icon(
                        Icons.swap_horiz_rounded,
                        size: 18,
                        color: TeraColors.actionBlue,
                      ),
                    ),
                    IconButton(
                      onPressed: enabled ? onRemoveTap : null,
                      tooltip: 'Hapus file',
                      constraints: const BoxConstraints(
                        minWidth: 34,
                        minHeight: 34,
                      ),
                      padding: EdgeInsets.zero,
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        size: 18,
                        color: TeraColors.danger,
                      ),
                    ),
                  ],
                )
              : Row(
                  children: <Widget>[
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: TeraColors.infoSoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.cloud_upload_outlined,
                        size: 19,
                        color: TeraColors.actionBlue,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Unggah Foto / Dokumen Bukti',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: TeraColors.textPrimary,
                            ),
                          ),
                          SizedBox(height: 1),
                          Text(
                            'JPG, PNG, atau PDF • Maks. 5 MB',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              color: TeraColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      height: 34,
                      child: OutlinedButton(
                        onPressed: enabled ? onPickTap : null,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 34),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          backgroundColor: TeraColors.cardSurface,
                          foregroundColor: TeraColors.actionBlue,
                          side: const BorderSide(color: TeraColors.infoBorder),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          'Pilih File',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
        ),
        if (!hasFile)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: enabled ? onSampleTap : null,
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 30),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              icon: const Icon(Icons.attachment_rounded, size: 14),
              label: const Text(
                'Gunakan Contoh Lampiran',
                style: TextStyle(fontSize: 11.5),
              ),
            ),
          ),
        if (errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 4),
            child: Text(
              errorText!,
              style: const TextStyle(fontSize: 11.5, color: TeraColors.danger),
            ),
          ),
      ],
    );
  }
}

/// Concise SLA Resolution Confirmation & 1-5 Star Rating Dialog.
Future<bool?> showSlaRatingDialog(
  BuildContext context, {
  required SlaTicketDto ticket,
}) {
  return showDialog<bool>(
    context: context,
    useRootNavigator: true,
    barrierColor: const Color(0x800F172A),
    builder: (_) => SlaRatingDialog(ticket: ticket),
  );
}

class SlaRatingDialog extends StatefulWidget {
  const SlaRatingDialog({super.key, required this.ticket});

  final SlaTicketDto ticket;

  @override
  State<SlaRatingDialog> createState() => _SlaRatingDialogState();
}

class _SlaRatingDialogState extends State<SlaRatingDialog> {
  final _reviewController = TextEditingController();
  int _selectedRating = 5;
  bool _isSubmitting = false;

  String get _ratingCaption => switch (_selectedRating) {
    1 => 'Sangat Kurang',
    2 => 'Kurang',
    3 => 'Cukup',
    4 => 'Memuaskan',
    _ => 'Sangat Memuaskan',
  };

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }

  Future<void> _submitRating() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);

    final repo = context.read<TeraRepository>();
    final companyStore = context.read<CompanyStore>();
    final badgeStore = context.read<BadgeStore>();
    final navigator = Navigator.of(context, rootNavigator: true);
    final companyId = companyStore.activePelanggan?.idPelanggan ?? 101;

    try {
      await repo.confirmSlaTicket(
        idTicket: widget.ticket.idTicket,
        rating: _selectedRating,
        ulasan: _reviewController.text.trim(),
      );

      final notifs = await repo.getNotifications(companyId);
      for (final n in notifs) {
        if (!n.isRead && n.type == NotificationType.sla) {
          await repo.markNotificationRead(n.id);
        }
      }
      final summary = await badgeStore.syncForCompany(companyId);
      companyStore.setHasActiveUnpaidBills(summary.unpaidInvoiceCount > 0);

      if (navigator.canPop()) {
        navigator.pop(true);
      }
      if (navigator.mounted) {
        ToastStore.showSuccess(
          navigator.context,
          'Tiket ${widget.ticket.kodeTicket} selesai (★ $_selectedRating/5).',
        );
      }
    } on ApiException catch (e) {
      if (navigator.mounted) {
        ToastStore.showError(navigator.context, e.message);
      }
      if (mounted) setState(() => _isSubmitting = false);
    } catch (_) {
      if (navigator.mounted) {
        ToastStore.showError(
          navigator.context,
          'Gagal menyimpan rating SLA.',
        );
      }
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20),
      backgroundColor: TeraColors.cardSurface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: TeraRadius.dialogBorder),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: StatusPill(
                label: widget.ticket.kodeTicket,
                variant: StatusPillVariant.info,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Konfirmasi & Rating SLA',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: TeraColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              widget.ticket.namaUnit,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12.5,
                color: TeraColors.textSecondary,
              ),
            ),
            const SizedBox(height: 14),

            // 1-5 Star Selector
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                for (var star = 1; star <= 5; star++)
                  Semantics(
                    button: true,
                    selected: star <= _selectedRating,
                    label: '$star bintang',
                    child: IconButton(
                      onPressed: _isSubmitting
                          ? null
                          : () => setState(() => _selectedRating = star),
                      constraints: const BoxConstraints(
                        minWidth: 42,
                        minHeight: 42,
                      ),
                      icon: Icon(
                        star <= _selectedRating
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        size: 30,
                        color: star <= _selectedRating
                            ? TeraColors.warning
                            : TeraColors.handleGray,
                      ),
                    ),
                  ),
              ],
            ),
            Text(
              '$_selectedRating/5 • $_ratingCaption',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: TeraColors.primaryNavy,
              ),
            ),
            const SizedBox(height: 14),

            TextField(
              controller: _reviewController,
              enabled: !_isSubmitting,
              minLines: 2,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Ulasan singkat (opsional)...',
              ),
            ),
            const SizedBox(height: 16),

            Row(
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
                    onPressed: _isSubmitting ? null : _submitRating,
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Selesai'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SlaFieldLabel extends StatelessWidget {
  const _SlaFieldLabel(this.label);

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
