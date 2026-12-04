import 'package:flutter/material.dart';

import '../../../core/theme/tera_theme.dart';
import '../data/billing_repository.dart';
import '../models/contract_model.dart';
import '../utils/billing_formatters.dart';

class ExtendContractSheet extends StatefulWidget {
  final ContractModel contract;

  const ExtendContractSheet({super.key, required this.contract});

  static Future<int?> show(
    BuildContext context, {
    required ContractModel contract,
  }) {
    return showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: TeraColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(TeraRadius.sheet),
        ),
      ),
      builder: (_) => ExtendContractSheet(contract: contract),
    );
  }

  @override
  State<ExtendContractSheet> createState() => _ExtendContractSheetState();
}

class _ExtendContractSheetState extends State<ExtendContractSheet> {
  static const List<int> _durationOptions = [6, 12, 24, 36];

  final _catatanController = TextEditingController();
  int _selectedMonths = 12;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _catatanController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final msg = await BillingRepository.instance.requestExtendContract(
        contract: widget.contract,
        durasiTambahan: _selectedMonths,
        catatan: _catatanController.text,
      );
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop(_selectedMonths);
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
        _errorMessage = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewInsets = MediaQuery.viewInsetsOf(context);
    final estimasiTambahan =
        widget.contract.sewaEfektifBulanan * _selectedMonths;
    final durasiBaru = widget.contract.durasiBulan + _selectedMonths;

    return Padding(
      padding: EdgeInsets.only(bottom: viewInsets.bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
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
                  const Icon(
                    Icons.event_repeat_rounded,
                    size: 19,
                    color: TeraColors.navy,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Perpanjang Sewa',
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
              const Divider(),
              const SizedBox(height: 12),
              _buildSummaryBox(durasiBaru, estimasiTambahan),
              if (_errorMessage != null) ...[
                const SizedBox(height: 10),
                _buildErrorBox(_errorMessage!),
              ],
              const SizedBox(height: 14),
              const Text(
                'Tambahan Durasi',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: TeraColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              GridView.count(
                crossAxisCount: 2,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 3.4,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: _durationOptions.map(_durationOptionTile).toList(),
              ),
              const SizedBox(height: 14),
              const Text(
                'Catatan (Opsional)',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: TeraColors.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _catatanController,
                minLines: 2,
                maxLines: 3,
                style: const TextStyle(fontSize: 13),
                decoration: const InputDecoration(
                  hintText: 'Catatan tambahan',
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed:
                          _isSubmitting ? null : () => Navigator.of(context).pop(),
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
                              'Kirim Perpanjangan',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontWeight: FontWeight.w700),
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

  Widget _buildSummaryBox(int durasiBaru, int estimasiTambahan) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: TeraColors.blueSoft,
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
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${widget.contract.durasiBulan} Bln → $durasiBaru Bln',
                  style: TeraTheme.tabularNumber.copyWith(
                    fontSize: 12,
                    color: TeraColors.textSecondary,
                  ),
                ),
              ),
              Text(
                formatRupiah(estimasiTambahan),
                style: TeraTheme.tabularNumber.copyWith(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: TeraColors.blue,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _durationOptionTile(int months) {
    final selected = _selectedMonths == months;
    return InkWell(
      onTap: () => setState(() => _selectedMonths = months),
      borderRadius: BorderRadius.circular(TeraRadius.input),
      child: Container(
        decoration: BoxDecoration(
          color: selected ? TeraColors.blueSoft : TeraColors.surface,
          borderRadius: BorderRadius.circular(TeraRadius.input),
          border: Border.all(
            color: selected ? TeraColors.blue : TeraColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              size: 16,
              color: selected ? TeraColors.blue : TeraColors.textMuted,
            ),
            const SizedBox(width: 6),
            Text(
              '+$months Bln',
              style: TeraTheme.tabularNumber.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: selected ? TeraColors.blue : TeraColors.navy,
              ),
            ),
          ],
        ),
      ),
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
