import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../constants/app_colors.dart';
import '../core/api/api_models.dart';
import '../core/api/tera_repository.dart';
import '../core/state/tera_sync_service.dart';
import '../models/app_state.dart';
import '../widgets/app_dialogs.dart';
import '../widgets/tera_brand_header.dart';

class EditPicScreen extends StatefulWidget {
  const EditPicScreen({super.key});

  @override
  State<EditPicScreen> createState() => _EditPicScreenState();
}

class _EditPicScreenState extends State<EditPicScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _usernameCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _whatsappCtrl;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final state = AppState.instance;
    _nameCtrl = TextEditingController(text: state.picName);
    _usernameCtrl = TextEditingController(text: state.username);
    _emailCtrl = TextEditingController(text: state.picEmail);
    _whatsappCtrl = TextEditingController(text: state.picWhatsapp);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _usernameCtrl.dispose();
    _emailCtrl.dispose();
    _whatsappCtrl.dispose();
    super.dispose();
  }

  // Validasi form lalu simpan perubahan data PIC ke Supabase & AppState
  Future<void> _save() async {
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
        await repo.updatePicProfile(
          nama: _nameCtrl.text.trim(),
          username: _usernameCtrl.text.trim(),
          email: _emailCtrl.text.trim(),
          telepon: _whatsappCtrl.text.trim(),
        );
        if (!mounted) return;
        await TeraSyncService.refreshActiveCompany(context);
        if (!mounted) return;
        Navigator.pop(context);
        showFlashToast(context, 'Informasi Akun & PIC berhasil disimpan.');
      } on ApiException catch (e) {
        if (!mounted) return;
        setState(() => _isSaving = false);
        showFlashToast(context, e.message, isSuccess: false);
      } catch (_) {
        if (!mounted) return;
        setState(() => _isSaving = false);
        showFlashToast(
          context,
          'Gagal menyimpan perubahan profil PIC.',
          isSuccess: false,
        );
      }
      return;
    }

    AppState.instance.updatePicInfo(
      name: _nameCtrl.text.trim(),
      newUsername: _usernameCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      whatsapp: _whatsappCtrl.text.trim(),
    );
    Navigator.pop(context);
    showFlashToast(context, 'Informasi Akun & PIC berhasil disimpan.');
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
              title: 'Informasi Akun & PIC',
              subtitle: 'Data penanggung jawab perusahaan',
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
                  'Data Penanggung Jawab (PIC)',
                  style: TextStyle(
                    fontSize: AppFontSize.title,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Informasi ini digunakan untuk koordinasi kontrak, penawaran, dan layanan teknis.',
                  style: TextStyle(
                    fontSize: AppFontSize.description,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 20),

                // Input nama lengkap PIC
                _buildLabel('Nama Lengkap PIC *'),
                _buildField(
                  controller: _nameCtrl,
                  hint: 'Masukkan nama lengkap PIC',
                  prefixIcon: Icons.person_outline_rounded,
                  validator: (val) => val == null || val.trim().isEmpty
                      ? 'Nama lengkap wajib diisi'
                      : null,
                ),
                const SizedBox(height: 16),

                // Input username
                _buildLabel(
                  'Username *',
                  helper: 'Tanpa spasi & huruf kecil',
                ),
                _buildField(
                  controller: _usernameCtrl,
                  hint: 'jack.karabiner',
                  prefixIcon: Icons.alternate_email_rounded,
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return 'Username wajib diisi';
                    }
                    if (val.contains(' ') || val != val.toLowerCase()) {
                      return 'Username tidak boleh mengandung spasi atau huruf besar';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Input email PIC
                _buildLabel('Alamat Email PIC *'),
                _buildField(
                  controller: _emailCtrl,
                  hint: 'nama@perusahaan.co.id',
                  prefixIcon: Icons.mail_outline_rounded,
                  keyboardType: TextInputType.emailAddress,
                  suffixIcon: const Padding(
                    padding: EdgeInsets.only(right: 12),
                    child: Icon(
                      Icons.verified_rounded,
                      color: AppColors.primaryBlue,
                      size: 20,
                    ),
                  ),
                  validator: (val) =>
                      val == null || !val.contains('@')
                          ? 'Format email tidak valid'
                          : null,
                ),
                const SizedBox(height: 16),

                // Input nomor WhatsApp PIC
                _buildLabel('Nomor WhatsApp PIC *'),
                _buildField(
                  controller: _whatsappCtrl,
                  hint: '+62 812-xxxx-xxxx',
                  prefixIcon: Icons.phone_android_rounded,
                  keyboardType: TextInputType.phone,
                  suffixWidget: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: const Text(
                      'Aktif',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.greenDark,
                      ),
                    ),
                  ),
                  validator: (val) => val == null || val.trim().length < 10
                      ? 'Nomor WhatsApp tidak valid'
                      : null,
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
              onPressed: _isSaving ? null : _save,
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
                      'Simpan Informasi PIC',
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

  Widget _buildLabel(String text, {String? helper}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: AppFontSize.subtitle,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          if (helper != null) ...[
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                helper,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: AppFontSize.description,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String hint,
    required IconData prefixIcon,
    TextInputType? keyboardType,
    Widget? suffixIcon,
    Widget? suffixWidget,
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
        keyboardType: keyboardType,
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
          prefixIcon: Icon(
            prefixIcon,
            size: 20,
            color: AppColors.textSecondary,
          ),
          suffixIcon: suffixIcon,
          suffix: suffixWidget,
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
