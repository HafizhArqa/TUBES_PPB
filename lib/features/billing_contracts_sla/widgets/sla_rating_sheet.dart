import 'package:flutter/material.dart';

import '../../../core/theme/tera_theme.dart';
import '../data/billing_repository.dart';
import '../models/sla_ticket_model.dart';

class SlaRatingSheet extends StatefulWidget {
  final SlaTicketModel ticket;

  const SlaRatingSheet({super.key, required this.ticket});

  static Future<int?> show(
    BuildContext context, {
    required SlaTicketModel ticket,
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
      builder: (_) => SlaRatingSheet(ticket: ticket),
    );
  }

  @override
  State<SlaRatingSheet> createState() => _SlaRatingSheetState();
}

class _SlaRatingSheetState extends State<SlaRatingSheet> {
  final _catatanController = TextEditingController();
  int _selectedRating = 5;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _catatanController.dispose();
    super.dispose();
  }

  String get _ratingLabel => switch (_selectedRating) {
        1 => 'Sangat Kurang',
        2 => 'Kurang',
        3 => 'Cukup',
        4 => 'Baik',
        _ => 'Sangat Baik',
      };

  Future<void> _confirm() async {
    if (_isSubmitting) return;
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      await BillingRepository.instance.confirmSlaTicket(
        ticket: widget.ticket,
        rating: _selectedRating,
        ulasan: _catatanController.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(_selectedRating);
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
                    Icons.task_alt_rounded,
                    size: 19,
                    color: TeraColors.success,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Konfirmasi SLA',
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
                    Text(
                      widget.ticket.nomorTiket,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TeraTheme.tabularNumber.copyWith(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: TeraColors.navy,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      widget.ticket.ringkasan,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: TeraColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: TeraColors.dangerBg,
                    borderRadius: BorderRadius.circular(TeraRadius.input),
                    border: Border.all(color: TeraColors.danger),
                  ),
                  child: Text(
                    _errorMessage!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: TeraColors.danger,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) {
                  final star = index + 1;
                  final active = star <= _selectedRating;
                  return InkWell(
                    onTap: () => setState(() => _selectedRating = star),
                    borderRadius: BorderRadius.circular(TeraRadius.pill),
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: Icon(
                        active
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        size: 32,
                        color: active ? TeraColors.warning : TeraColors.textMuted,
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 2),
              Center(
                child: Text(
                  '$_selectedRating/5 • $_ratingLabel',
                  style: TeraTheme.tabularNumber.copyWith(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: TeraColors.navy,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Ulasan (Opsional)',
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
                  hintText: 'Ulasan singkat',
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
                      onPressed: _isSubmitting ? null : _confirm,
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
                              'Konfirmasi Selesai',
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
}
