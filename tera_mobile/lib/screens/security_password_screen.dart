import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../constants/app_colors.dart';
import '../core/api/api_models.dart';
import '../core/api/tera_repository.dart';
import '../widgets/app_dialogs.dart';
import '../widgets/tera_brand_header.dart';

// Halaman ubah kata sandi akun
class SecurityPasswordScreen extends StatefulWidget {
  const SecurityPasswordScreen({super.key});

  @override
  State<SecurityPasswordScreen> createState() => _SecurityPasswordScreenState();
}

class _SecurityPasswordScreenState extends State<SecurityPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _isSaving = false;

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  // Validasi input lalu simpan kata sandi baru ke Supabase Auth dan kembali ke profil
  Future<void> _updatePassword() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;

    TeraRepository? repo;
    try {
      repo = Provider.of<TeraRepository>(context, listen: false);
    } catch (_) {
      repo = null;
    }

    if (repo != null && repo.isLiveBackend) {
      setState(() => _isSaving = true);
      try {
        await repo.updatePassword(
          currentPassword: _currentCtrl.text,
          newPassword: _newCtrl.text,
          newPasswordConfirmation: _confirmCtrl.text,
        );
        if (!mounted) return;
        Navigator.pop(context);
        showFlashToast(context, 'Kata sandi akun berhasil diperbarui.');
      } on ApiException catch (e) {
        if (!mounted) return;
        setState(() => _isSaving = false);
        showFlashToast(context, e.message, isSuccess: false);
      } catch (_) {
        if (!mounted) return;
        setState(() => _isSaving = false);
        showFlashToast(
          context,
          'Gagal memperbarui kata sandi.',
          isSuccess: false,
        );
      }
      return;
    }

    Navigator.pop(context);
    showFlashToast(context, 'Kata sandi akun berhasil diperbarui.');
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: TeraBrandHeader.headerColor,
        body: Column(
          children: [
            const TeraSubPageHeader(
              title: 'Keamanan & Kata Sandi',
              subtitle: 'Perlindungan akses portal akun',
            ),
            Expanded(
              child: TeraCurvedContentSheet(
                backgroundColor: AppColors.scaffoldBg,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
                  child: Form(
                    key: _formKey,
                    child: Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.border),
                        boxShadow: AppColors.cardShadow,
                      ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Perbarui Kata Sandi',
                  style: TextStyle(
                    fontSize: AppFontSize.title,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Gunakan kombinasi minimal 8 karakter, angka, dan simbol untuk melindungi akses portal perusahaan Anda.',
                  style: TextStyle(
                    fontSize: AppFontSize.description,
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 20),

                _buildLabel('Kata Sandi Saat Ini'),
                _buildPasswordField(
                  controller: _currentCtrl,
                  hint: 'Masukkan kata sandi saat ini',
                  obscure: _obscureCurrent,
                  onToggle: () =>
                      setState(() => _obscureCurrent = !_obscureCurrent),
                  validator: (val) => val == null || val.isEmpty
                      ? 'Kata sandi saat ini wajib diisi'
                      : null,
                ),
                const SizedBox(height: 16),

                _buildLabel('Kata Sandi Baru'),
                _buildPasswordField(
                  controller: _newCtrl,
                  hint: 'Minimal 8 karakter & simbol',
                  obscure: _obscureNew,
                  onToggle: () => setState(() => _obscureNew = !_obscureNew),
                  validator: (val) {
                    if (val == null || val.length < 8) {
                      return 'Kata sandi baru minimal 8 karakter';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                _buildLabel('Konfirmasi Kata Sandi Baru'),
                _buildPasswordField(
                  controller: _confirmCtrl,
                  hint: 'Ulangi kata sandi baru',
                  obscure: _obscureConfirm,
                  onToggle: () =>
                      setState(() => _obscureConfirm = !_obscureConfirm),
                  validator: (val) {
                    if (val != _newCtrl.text) {
                      return 'Konfirmasi kata sandi tidak cocok';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
        ),
                ),
              ),
            ),
          ],
        ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 48,
            child: ElevatedButton(
              onPressed: _isSaving ? null : _updatePassword,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'Perbarui Kata Sandi',
                      style: TextStyle(
                        fontSize: AppFontSize.subtitle,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ),
        ),
      ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: AppFontSize.subtitle,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required String hint,
    required bool obscure,
    required VoidCallback onToggle,
    String? Function(String?)? validator,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: TextFormField(
        controller: controller,
        obscureText: obscure,
        validator: validator,
        style: const TextStyle(
          fontSize: AppFontSize.subtitle,
          fontWeight: FontWeight.w500,
          color: AppColors.textPrimary,
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(
            color: AppColors.textMuted,
            fontSize: AppFontSize.description,
          ),
          prefixIcon: const Icon(
            Icons.lock_outline_rounded,
            size: 20,
            color: AppColors.textSecondary,
          ),
          suffixIcon: IconButton(
            icon: Icon(
              obscure
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              size: 20,
              color: AppColors.textSecondary,
            ),
            onPressed: onToggle,
          ),
          filled: true,
          fillColor: Colors.white,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide:
                const BorderSide(color: AppColors.primaryBlue, width: 1.4),
          ),
        ),
      ),
    );
  }
}
