import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../models/app_state.dart';
import '../models/cart_models.dart';
import 'app_dialogs.dart';

/// Bottom Sheet untuk mendaftarkan Perusahaan Mitra (PT/CV) baru langsung saat checkout.
class CompanyFormBottomSheet extends StatefulWidget {
  const CompanyFormBottomSheet({super.key});

  static Future<CompanyEntity?> show(BuildContext context) {
    return showModalBottomSheet<CompanyEntity>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const CompanyFormBottomSheet(),
    );
  }

  @override
  State<CompanyFormBottomSheet> createState() => _CompanyFormBottomSheetState();
}

class _CompanyFormBottomSheetState extends State<CompanyFormBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _npwpCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _npwpCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final created = AppState.instance.addCompany(
      namaPerusahaan: _nameCtrl.text.trim(),
      npwp: _npwpCtrl.text.trim(),
      telepon: _phoneCtrl.text.trim(),
      alamat: _addressCtrl.text.trim(),
      setActive: true,
    );
    Navigator.pop(context, created);
    showFlashToast(
      context,
      '${created.namaPerusahaan} berhasil didaftarkan & dipilih.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      padding: EdgeInsets.fromLTRB(20, 10, 20, bottomInset + 20),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Daftarkan Perusahaan Mitra Baru',
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Lengkapi 4 data wajib B2B agar langsung terverifikasi untuk pengajuan kontrak.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),

                _buildField(
                  controller: _nameCtrl,
                  label: 'Nama Perusahaan (PT / CV) *',
                  hint: 'Contoh: PT Sinar Tambang Sejahtera',
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Nama perusahaan wajib diisi'
                      : null,
                ),
                const SizedBox(height: 12),
                _buildField(
                  controller: _npwpCtrl,
                  label: 'NPWP Perusahaan (15/16 Digit) *',
                  hint: 'Contoh: 02.456.789.1-012.000',
                  validator: (v) => (v == null || v.trim().length < 15)
                      ? 'Masukkan nomor NPWP yang valid'
                      : null,
                ),
                const SizedBox(height: 12),
                _buildField(
                  controller: _phoneCtrl,
                  label: 'Telepon Kantor / WhatsApp PIC *',
                  hint: 'Contoh: (021) 7890-1122',
                  keyboardType: TextInputType.phone,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Nomor telepon wajib diisi'
                      : null,
                ),
                const SizedBox(height: 12),
                _buildField(
                  controller: _addressCtrl,
                  label: 'Alamat Kantor / Site Utama *',
                  hint: 'Jl. Industri Raya No. 88, Bekasi',
                  maxLines: 2,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Alamat perusahaan wajib diisi'
                      : null,
                ),
                const SizedBox(height: 18),

                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    onPressed: _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Simpan & Gunakan Perusahaan Ini',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required String hint,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: keyboardType,
          validator: validator,
          style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(
              fontSize: 12.5,
              color: AppColors.textMuted,
            ),
            filled: true,
            fillColor: AppColors.scaffoldBg,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 11,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.primaryBlue),
            ),
          ),
        ),
      ],
    );
  }
}

