import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../models/app_state.dart';
import '../widgets/app_dialogs.dart';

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

  // Validasi form lalu simpan perubahan data PIC ke AppState
  void _save() {
    if (!_formKey.currentState!.validate()) return;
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
    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: AppBar(
        backgroundColor: AppColors.scaffoldBg,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        title: const Text(
          'Informasi Akun & PIC',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: AppColors.cardShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Data Penanggung Jawab (PIC)',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Informasi ini digunakan untuk koordinasi kontrak, penawaran, dan layanan teknis.',
                  style: TextStyle(
                    fontSize: 12,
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
                      color: AppColors.greenSoft,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'Aktif',
                      style: TextStyle(
                        fontSize: 11,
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
              onPressed: _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Simpan Informasi PIC',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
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
                fontSize: 12.5,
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
                  fontSize: 11,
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
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: AppColors.textPrimary,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13.5),
        prefixIcon: Icon(prefixIcon, size: 20, color: AppColors.textSecondary),
        suffixIcon: suffixIcon,
        suffix: suffixWidget,
        filled: true,
        fillColor: AppColors.scaffoldBg,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              const BorderSide(color: AppColors.primaryBlue, width: 1.5),
        ),
      ),
    );
  }
}
