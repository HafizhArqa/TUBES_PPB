import 'package:flutter/material.dart';
import '../../../core/router/app_router.dart';
import '../../../core/state/toast_store.dart';
import '../../../core/theme/tera_theme.dart';
import '../models/auth_models.dart';
import '../widgets/auth_brand_header.dart';
import '../widgets/auth_primary_button.dart';
import '../widgets/auth_text_field.dart';

/// Screen 4b (Modul 1): Atur Sandi Baru harmonized with the blue-header + white-sheet theme.
class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({
    super.key,
    required this.args,
  });

  final ResetPasswordArgs args;

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  String _passwordValue = '';
  bool _isLoading = false;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  bool get _hasMinLength => _passwordValue.length >= 8;
  bool get _hasLetterAndNumber =>
      RegExp(r'[A-Za-z]').hasMatch(_passwordValue) &&
      RegExp(r'\d').hasMatch(_passwordValue);

  Future<void> _submitResetPassword() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isLoading = true);
    await Future<void>.delayed(const Duration(milliseconds: 550));
    if (!mounted) return;
    setState(() => _isLoading = false);

    ToastStore.showSuccess(
      context,
      'Kata sandi baru berhasil disimpan. Silakan masuk kembali.',
    );
    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.login,
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TeraColors.primaryBlue,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const AuthBlueHeader(
              showBackButton: true,
              title: 'Atur Sandi Baru',
              subtitle: 'Buat kata sandi baru untuk akun Anda.',
            ),
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: TeraColors.cardBg,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(TeraRadius.sheetTop),
                  ),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final minHeight =
                        (constraints.maxHeight - 50).clamp(0.0, double.infinity);
                    return SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(24, 26, 24, 24),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: 460,
                            minHeight: minHeight,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Form(
                                key: _formKey,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.all(16),
                                      decoration: BoxDecoration(
                                        color: TeraColors.inputFill,
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Container(
                                            width: 44,
                                            height: 44,
                                            decoration: const BoxDecoration(
                                              color: TeraColors.softBluePill,
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(
                                              Icons.vpn_key_rounded,
                                              color: TeraColors.primaryBlue,
                                              size: 21,
                                            ),
                                          ),
                                          const SizedBox(width: 14),
                                          Expanded(
                                            child: Text(
                                              'Atur kata sandi baru yang kuat untuk akun ${widget.args.email}.',
                                              style: const TextStyle(
                                                color: TeraColors.textSecondary,
                                                fontSize: 13,
                                                height: 1.5,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 22),
                                    AuthTextField(
                                      label: 'Kata Sandi Baru',
                                      hintText:
                                          'Buat kata sandi minimal 8 karakter',
                                      helperRightText: 'Minimal 8 karakter',
                                      controller: _passwordController,
                                      prefixIcon: Icons.lock_outline_rounded,
                                      isPassword: true,
                                      textInputAction: TextInputAction.next,
                                      onChanged: (value) {
                                        setState(() => _passwordValue = value);
                                      },
                                      validator: (value) {
                                        if (value == null || value.isEmpty) {
                                          return 'Kata sandi baru wajib diisi';
                                        }
                                        if (value.length < 8) {
                                          return 'Kata sandi minimal 8 karakter';
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 16),
                                    AuthTextField(
                                      label: 'Konfirmasi Kata Sandi Baru',
                                      hintText: 'Ulangi kata sandi di atas',
                                      controller: _confirmController,
                                      prefixIcon: Icons.lock_reset_rounded,
                                      isPassword: true,
                                      textInputAction: TextInputAction.done,
                                      onFieldSubmitted: (_) =>
                                          _submitResetPassword(),
                                      validator: (value) {
                                        if (value == null || value.isEmpty) {
                                          return 'Konfirmasi kata sandi wajib diisi';
                                        }
                                        if (value != _passwordController.text) {
                                          return 'Konfirmasi kata sandi tidak cocok';
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 14),
                                    _PasswordRuleRow(
                                      met: _hasMinLength,
                                      label: 'Minimal 8 karakter',
                                    ),
                                    const SizedBox(height: 6),
                                    _PasswordRuleRow(
                                      met: _hasLetterAndNumber,
                                      label:
                                          'Mengandung kombinasi huruf dan angka',
                                    ),
                                    const SizedBox(height: 22),
                                    AuthPrimaryButton(
                                      label: 'Simpan Kata Sandi Baru',
                                      trailingIcon: Icons.arrow_forward_rounded,
                                      isLoading: _isLoading,
                                      onPressed: _submitResetPassword,
                                    ),
                                  ],
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.only(top: 28),
                                child: Column(
                                  children: [
                                    const Divider(
                                      height: 1,
                                      thickness: 1,
                                      color: TeraColors.divider,
                                    ),
                                    const SizedBox(height: 18),
                                    Center(
                                      child: GestureDetector(
                                        onTap: () {
                                          Navigator.of(context)
                                              .pushNamedAndRemoveUntil(
                                            AppRoutes.login,
                                            (route) => false,
                                          );
                                        },
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: const [
                                            Icon(
                                              Icons.arrow_back_rounded,
                                              size: 17,
                                              color: TeraColors.primaryBlue,
                                            ),
                                            SizedBox(width: 8),
                                            Flexible(
                                              child: Text(
                                                'Kembali ke Halaman Masuk',
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  color: TeraColors.primaryBlue,
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PasswordRuleRow extends StatelessWidget {
  const _PasswordRuleRow({
    required this.met,
    required this.label,
  });

  final bool met;
  final String label;

  @override
  Widget build(BuildContext context) {
    final color = met ? TeraColors.success : TeraColors.textMuted;
    return Row(
      children: [
        Icon(
          met ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
          size: 16,
          color: color,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: met ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
      ],
    );
  }
}
