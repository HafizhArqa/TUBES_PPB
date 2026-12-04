import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/tera_theme.dart';
import '../data/billing_repository.dart';
import '../models/billing_api_models.dart';
import '../models/contract_model.dart';
import '../models/sla_ticket_model.dart';

class SlaClaimSheet extends StatefulWidget {
  final List<ContractModel> activeContracts;
  final String activePelangganId;
  final String? initialContractId;
  final List<SlaPolicyRule>? policies;
  final List<SlaCategoryOption>? categories;

  const SlaClaimSheet({
    super.key,
    required this.activeContracts,
    required this.activePelangganId,
    this.initialContractId,
    this.policies,
    this.categories,
  });

  static Future<SlaTicketModel?> show(
    BuildContext context, {
    required List<ContractModel> activeContracts,
    required String activePelangganId,
    String? initialContractId,
    List<SlaPolicyRule>? policies,
    List<SlaCategoryOption>? categories,
  }) {
    return showModalBottomSheet<SlaTicketModel>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: TeraColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(TeraRadius.sheet),
        ),
      ),
      builder: (_) => SlaClaimSheet(
        activeContracts: activeContracts,
        activePelangganId: activePelangganId,
        initialContractId: initialContractId,
        policies: policies,
        categories: categories,
      ),
    );
  }

  @override
  State<SlaClaimSheet> createState() => _SlaClaimSheetState();
}

class _SlaClaimSheetState extends State<SlaClaimSheet> {
  final _formKey = GlobalKey<FormState>();
  final _lokasiController = TextEditingController();
  final _ringkasanController = TextEditingController();
  final _kronologiController = TextEditingController();
  final _manualUnitController = TextEditingController();
  final _qtyController = TextEditingController(text: '1');

  late final List<SlaCategoryOption> _categoryOptions;
  late ContractModel _selectedContract;
  late SlaCategoryOption _selectedCategory;
  ContractItemModel? _selectedItem;
  int _jumlahUnit = 1;
  bool _klaimTukarUnit = false;
  bool _isSubmitting = false;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    _categoryOptions =
        (widget.categories != null && widget.categories!.isNotEmpty)
            ? widget.categories!
            : BillingRepository.defaultSlaCategories;
    _selectedContract = widget.activeContracts.firstWhere(
      (c) => c.idRequest == widget.initialContractId,
      orElse: () => widget.activeContracts.first,
    );
    _selectedCategory = _categoryOptions.length > 1
        ? _categoryOptions[1]
        : _categoryOptions.first;
    _syncContractFields(_selectedContract);
  }

  @override
  void dispose() {
    _lokasiController.dispose();
    _ringkasanController.dispose();
    _kronologiController.dispose();
    _manualUnitController.dispose();
    _qtyController.dispose();
    super.dispose();
  }

  void _syncContractFields(ContractModel contract) {
    _selectedItem = contract.items.isNotEmpty ? contract.items.first : null;
    _lokasiController.text = contract.lokasiSite;
    _jumlahUnit = 1;
    _qtyController.text = '1';
  }

  int get _maxUnitQty => _selectedItem?.qty ?? 99;

  int _resolveMaxResponJam(SlaPriority prioritas) {
    return BillingRepository.instance
        .getPolicyByPriority(prioritas, availablePolicies: widget.policies)
        .targetResponJam;
  }

  void _updateQty(int nextQty) {
    final clamped = nextQty.clamp(1, _maxUnitQty);
    setState(() {
      _jumlahUnit = clamped;
      _qtyController.text = '$clamped';
      _qtyController.selection = TextSelection.collapsed(
        offset: _qtyController.text.length,
      );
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
      final created = await BillingRepository.instance.submitSlaTicket(
        contract: _selectedContract,
        activePelangganId: widget.activePelangganId,
        kategoriGangguan: _selectedCategory.kategori,
        prioritas: _selectedCategory.prioritasDefault,
        maxResponJam: _resolveMaxResponJam(_selectedCategory.prioritasDefault),
        judul: _ringkasanController.text.trim(),
        deskripsi: _kronologiController.text.trim(),
        lokasiSite: _lokasiController.text.trim(),
        jumlahUnitTerdampak: _jumlahUnit,
        klaimGaransiTukarUnit: _klaimTukarUnit,
        idUnit: _selectedItem?.idUnit,
        unitKode: _selectedItem?.kodeUnit ?? 'UNIT',
        unitNama: _selectedItem?.namaUnit ?? _manualUnitController.text.trim(),
      );
      if (!mounted) return;
      Navigator.of(context).pop(created);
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
    final maxHeight = MediaQuery.sizeOf(context).height * 0.9;

    return Padding(
      padding: EdgeInsets.only(bottom: viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildHeader(),
              const Divider(),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_submitError != null) ...[
                          _buildErrorBox(_submitError!),
                          const SizedBox(height: 12),
                        ],
                        _buildContractDropdown(),
                        const SizedBox(height: 12),
                        _buildCategoryDropdown(),
                        const SizedBox(height: 12),
                        _buildUnitAndQtyRow(),
                        const SizedBox(height: 12),
                        _buildTextFields(),
                        const SizedBox(height: 12),
                        _buildGuaranteeSwitch(),
                      ],
                    ),
                  ),
                ),
              ),
              const Divider(),
              _buildFooterActions(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        const SizedBox(height: 10),
        Container(
          width: 40,
          height: 4,
          decoration: BoxDecoration(
            color: TeraColors.border,
            borderRadius: BorderRadius.circular(TeraRadius.pill),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 8, 8),
          child: Row(
            children: [
              const Icon(
                Icons.verified_user_outlined,
                size: 19,
                color: TeraColors.navy,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Klaim & Laporan SLA',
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
        ),
      ],
    );
  }

  Widget _buildContractDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _FieldLabel('Kontrak Aktif'),
        const SizedBox(height: 6),
        DropdownButtonFormField<ContractModel>(
          initialValue: _selectedContract,
          isExpanded: true,
          decoration: const InputDecoration(isDense: true),
          items: widget.activeContracts
              .map(
                (c) => DropdownMenuItem<ContractModel>(
                  value: c,
                  child: Text(
                    c.nomorKontrak,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              )
              .toList(),
          onChanged: (value) {
            if (value == null) return;
            setState(() {
              _selectedContract = value;
              _syncContractFields(value);
            });
          },
          validator: (v) => v == null ? 'Pilih kontrak aktif' : null,
        ),
      ],
    );
  }

  Widget _buildCategoryDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _FieldLabel('Kategori Gangguan'),
        const SizedBox(height: 6),
        DropdownButtonFormField<SlaCategoryOption>(
          initialValue: _selectedCategory,
          isExpanded: true,
          decoration: const InputDecoration(isDense: true),
          items: _categoryOptions
              .map(
                (opt) => DropdownMenuItem<SlaCategoryOption>(
                  value: opt,
                  child: Text(
                    '${opt.kategori} (${opt.prioritasDefault.label})',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              )
              .toList(),
          onChanged: (value) {
            if (value != null) setState(() => _selectedCategory = value);
          },
          validator: (v) => v == null ? 'Pilih kategori' : null,
        ),
      ],
    );
  }

  Widget _buildUnitAndQtyRow() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _FieldLabel('Perangkat'),
              const SizedBox(height: 6),
              if (_selectedContract.items.isNotEmpty)
                DropdownButtonFormField<ContractItemModel>(
                  key: ValueKey(_selectedContract.idRequest),
                  initialValue: _selectedItem,
                  isExpanded: true,
                  decoration: const InputDecoration(isDense: true),
                  items: _selectedContract.items
                      .map(
                        (item) => DropdownMenuItem<ContractItemModel>(
                          value: item,
                          child: Text(
                            item.namaUnit,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() {
                      _selectedItem = value;
                      _jumlahUnit = _jumlahUnit.clamp(1, value.qty);
                      _qtyController.text = '$_jumlahUnit';
                    });
                  },
                )
              else
                TextFormField(
                  controller: _manualUnitController,
                  decoration: const InputDecoration(
                    isDense: true,
                    hintText: 'Nama perangkat',
                  ),
                  style: const TextStyle(fontSize: 13),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 108,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _FieldLabel('Jumlah'),
              const SizedBox(height: 6),
              _QtyStepper(
                controller: _qtyController,
                value: _jumlahUnit,
                max: _maxUnitQty,
                onChanged: _updateQty,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTextFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _FieldLabel('Lokasi Site'),
        const SizedBox(height: 6),
        TextFormField(
          controller: _lokasiController,
          style: const TextStyle(fontSize: 13),
          decoration: const InputDecoration(
            isDense: true,
            prefixIcon: Icon(Icons.location_on_outlined, size: 18),
            hintText: 'Lokasi site',
          ),
          validator: (v) =>
              (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
        ),
        const SizedBox(height: 12),
        const _FieldLabel('Ringkasan Kendala'),
        const SizedBox(height: 6),
        TextFormField(
          controller: _ringkasanController,
          style: const TextStyle(fontSize: 13),
          decoration: const InputDecoration(
            isDense: true,
            hintText: 'Judul kendala',
          ),
          validator: (v) =>
              (v == null || v.trim().length < 5) ? 'Minimal 5 karakter' : null,
        ),
        const SizedBox(height: 12),
        const _FieldLabel('Kronologi'),
        const SizedBox(height: 6),
        TextFormField(
          controller: _kronologiController,
          minLines: 2,
          maxLines: 3,
          style: const TextStyle(fontSize: 13),
          decoration: const InputDecoration(hintText: 'Kronologi gangguan'),
          validator: (v) => (v == null || v.trim().length < 10)
              ? 'Minimal 10 karakter'
              : null,
        ),
      ],
    );
  }

  Widget _buildGuaranteeSwitch() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: _klaimTukarUnit ? TeraColors.blueSoft : TeraColors.background,
        borderRadius: BorderRadius.circular(TeraRadius.input),
        border: Border.all(
          color: _klaimTukarUnit ? TeraColors.blue : TeraColors.border,
        ),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Garansi Tukar Unit 1x24j',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: TeraColors.navy,
              ),
            ),
          ),
          Switch.adaptive(
            value: _klaimTukarUnit,
            activeThumbColor: TeraColors.blue,
            onChanged: (val) => setState(() => _klaimTukarUnit = val),
          ),
        ],
      ),
    );
  }

  Widget _buildFooterActions() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      child: Row(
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
                      'Kirim Tiket SLA',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorBox(String message) {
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

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: TeraColors.textSecondary,
      ),
    );
  }
}

class _QtyStepper extends StatelessWidget {
  const _QtyStepper({
    required this.controller,
    required this.value,
    required this.max,
    required this.onChanged,
  });

  final TextEditingController controller;
  final int value;
  final int max;
  final void Function(int next) onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: TeraColors.surface,
        borderRadius: BorderRadius.circular(TeraRadius.input),
        border: Border.all(color: TeraColors.border),
      ),
      child: Row(
        children: [
          _stepBtn(Icons.remove, value > 1, () => onChanged(value - 1)),
          Expanded(
            child: TextFormField(
              controller: controller,
              textAlign: TextAlign.center,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: TeraTheme.tabularNumber.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: TeraColors.textPrimary,
              ),
              decoration: const InputDecoration(
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
                filled: false,
              ),
              onChanged: (raw) {
                final parsed = int.tryParse(raw);
                if (parsed != null) onChanged(parsed);
              },
            ),
          ),
          _stepBtn(Icons.add, value < max, () => onChanged(value + 1)),
        ],
      ),
    );
  }

  Widget _stepBtn(IconData icon, bool enabled, VoidCallback onTap) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(TeraRadius.input),
      child: SizedBox(
        width: 30,
        height: 44,
        child: Icon(
          icon,
          size: 16,
          color: enabled ? TeraColors.navy : TeraColors.textMuted,
        ),
      ),
    );
  }
}
