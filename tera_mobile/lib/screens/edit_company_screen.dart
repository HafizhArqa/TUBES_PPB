import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../models/app_state.dart';
import '../widgets/app_dialogs.dart';

class EditCompanyScreen extends StatefulWidget {
  const EditCompanyScreen({super.key});

  @override
  State<EditCompanyScreen> createState() => _EditCompanyScreenState();
}

class _EditCompanyScreenState extends State<EditCompanyScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _companyCtrl;
  late final TextEditingController _npwpCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _phoneCtrl;

  // Status mode edit (awal tampil detail dulu, klik Edit di atas buat ubah)
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    final state = AppState.instance;
    _companyCtrl = TextEditingController(text: state.companyName);
    _npwpCtrl = TextEditingController(text: state.companyNpwp);
    _addressCtrl = TextEditingController(text: state.companyAddress);
    _phoneCtrl = TextEditingController(text: state.companyPhone);
  }

  void _resetControllersToSaved() {
    final state = AppState.instance;
    _companyCtrl.text = state.companyName;
    _npwpCtrl.text = state.companyNpwp;
    _addressCtrl.text = state.companyAddress;
    _phoneCtrl.text = state.companyPhone;
  }

  @override
  void dispose() {
    _companyCtrl.dispose();
    _npwpCtrl.dispose();
    _addressCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _startEditing() {
    setState(() => _isEditing = true);
  }

  void _cancelEditing() {
    _resetControllersToSaved();
    setState(() => _isEditing = false);
  }

  void _handleSave() {
    if (!_isEditing) {
      showFlashToast(
        context,
        'Data Perusahaan & NPWP sudah tersimpan. Tekan Edit di atas jika ingin mengubah.',
      );
      return;
    }

    if (!_formKey.currentState!.validate()) return;
    AppState.instance.updateCompanyInfo(
      name: _companyCtrl.text.trim(),
      npwp: _npwpCtrl.text.trim(),
      address: _addressCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
    );
    setState(() => _isEditing = false);
    showFlashToast(context, 'Data Perusahaan & NPWP berhasil disimpan.');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.instance,
      builder: (context, _) {
        final state = AppState.instance;

        return Scaffold(
          backgroundColor: AppColors.scaffoldBg,
          appBar: AppBar(
            backgroundColor: AppColors.scaffoldBg,
            foregroundColor: AppColors.textPrimary,
            elevation: 0,
            title: Text(
              _isEditing ? 'Edit Perusahaan' : 'Profil Perusahaan & NPWP',
              style: const TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
            actions: [
              if (!_isEditing)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: TextButton.icon(
                    onPressed: _startEditing,
                    style: TextButton.styleFrom(
                      backgroundColor: AppColors.primaryBlueSoft,
                      foregroundColor: AppColors.primaryBlue,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    icon: const Icon(Icons.edit_outlined, size: 15),
                    label: const Text(
                      'Edit',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: TextButton(
                    onPressed: _cancelEditing,
                    style: TextButton.styleFrom(
                      backgroundColor: AppColors.redSoft,
                      foregroundColor: AppColors.redDanger,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: const Text(
                      'Batal',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: Column(
              children: [
                // Banner info status verifikasi / mode edit
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _isEditing
                        ? AppColors.primaryBlueSoft
                        : AppColors.greenSoft,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _isEditing
                            ? Icons.edit_note_rounded
                            : Icons.verified_rounded,
                        color: _isEditing
                            ? AppColors.primaryBlue
                            : AppColors.greenSuccess,
                        size: 21,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _isEditing
                                  ? 'Mode Edit Aktif'
                                  : 'NPWP Terverifikasi DJP',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: _isEditing
                                    ? AppColors.primaryBlue
                                    : AppColors.greenDark,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _isEditing
                                  ? 'Perbaiki nama perusahaan, NPWP, alamat, atau telepon lalu tekan Simpan Data Perusahaan.'
                                  : 'Data perusahaan tersimpan. Tekan "Edit" di kanan atas kapan saja jika perlu perbaikan.',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: _isEditing
                                    ? AppColors.navyMid
                                    : AppColors.greenDark,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                if (!_isEditing)
                  _buildSavedDetailCard(state)
                else
                  _buildEditFormCard(),
              ],
            ),
          ),
          // Tombol simpan data perusahaan di bagian bawah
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
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _handleSave,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Simpan Data Perusahaan',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSavedDetailCard(AppState state) {
    return Container(
      width: double.infinity,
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
          _buildInfoRow(
            icon: Icons.apartment_rounded,
            label: 'Nama Perusahaan (PT / CV)',
            value: state.companyName,
          ),
          const Divider(height: 24, color: AppColors.divider),
          _buildInfoRow(
            icon: Icons.badge_outlined,
            label: 'Nomor NPWP Perusahaan (16 Digit)',
            value: state.companyNpwp,
            badgeText: 'VALID DJP',
          ),
          const Divider(height: 24, color: AppColors.divider),
          _buildInfoRow(
            icon: Icons.location_on_outlined,
            label: 'Alamat Lengkap Kantor & Site',
            value: state.companyAddress,
          ),
          const Divider(height: 24, color: AppColors.divider),
          _buildInfoRow(
            icon: Icons.call_outlined,
            label: 'No. Telepon Kantor (PABX)',
            value: state.companyPhone.isEmpty ? '-' : state.companyPhone,
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
    String? badgeText,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: AppColors.primaryBlueSoft,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 19, color: AppColors.primaryBlue),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      value,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                        height: 1.4,
                      ),
                    ),
                  ),
                  if (badgeText != null) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlueSoft,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        badgeText,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEditFormCard() {
    return Form(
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
            _buildLabel('Nama Perusahaan (PT / CV) *'),
            _buildField(
              controller: _companyCtrl,
              hint: 'Nama resmi perusahaan',
              prefixIcon: Icons.apartment_rounded,
              validator: (val) => val == null || val.trim().isEmpty
                  ? 'Nama perusahaan wajib diisi'
                  : null,
            ),
            const SizedBox(height: 16),

            _buildLabel('Nomor NPWP Perusahaan (16 Digit) *'),
            _buildField(
              controller: _npwpCtrl,
              hint: '01.234.567.8-901.000',
              prefixIcon: Icons.badge_outlined,
              suffixWidget: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 7,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlueSoft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'VALID DJP',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryBlue,
                  ),
                ),
              ),
              validator: (val) => val == null || val.trim().length < 15
                  ? 'Nomor NPWP tidak valid'
                  : null,
            ),
            const SizedBox(height: 16),

            _buildLabel('Alamat Lengkap Kantor & Site *'),
            _buildField(
              controller: _addressCtrl,
              hint: 'Alamat lengkap kantor atau lokasi site',
              prefixIcon: Icons.location_on_outlined,
              maxLines: 3,
              validator: (val) => val == null || val.trim().isEmpty
                  ? 'Alamat kantor wajib diisi'
                  : null,
            ),
            const SizedBox(height: 16),

            _buildLabel('No. Telepon Kantor (PABX)'),
            _buildField(
              controller: _phoneCtrl,
              hint: '(021) xxxx-xxxx',
              prefixIcon: Icons.call_outlined,
              keyboardType: TextInputType.phone,
            ),
          ],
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
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String hint,
    required IconData prefixIcon,
    TextInputType? keyboardType,
    Widget? suffixWidget,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      validator: validator,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: AppColors.textPrimary,
        height: 1.4,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13.5),
        prefixIcon: Padding(
          padding: EdgeInsets.only(bottom: maxLines > 1 ? 36 : 0),
          child: Icon(prefixIcon, size: 20, color: AppColors.textSecondary),
        ),
        suffix: suffixWidget,
        filled: true,
        fillColor: AppColors.scaffoldBg,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:
              const BorderSide(color: AppColors.primaryBlue, width: 1.5),
        ),
      ),
    );
  }
}
