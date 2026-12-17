import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/api/api_models.dart';
import '../../../core/api/tera_repository.dart';
import '../../../core/router/app_router.dart';
import '../../../core/state/toast_store.dart';
import '../../../core/theme/tera_theme.dart';
import '../models/auth_models.dart';
import '../widgets/auth_primary_button.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/tera_auth_ambient_background.dart';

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

    TeraRepository? repo;
    try {
      repo = Provider.of<TeraRepository>(context, listen: false);
    } catch (_) {
      repo = null;
    }

    if (repo != null && repo.isLiveBackend) {
      try {
        await repo.resetPassword(
          email: widget.args.email,
          token: widget.args.token,
          password: _passwordController.text,
          passwordConfirmation: _confirmController.text,
        );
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
      } on ApiException catch (e) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        ToastStore.showError(context, e.message);
      } catch (_) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        ToastStore.showError(context, 'Gagal menyimpan kata sandi baru.');
      }
      return;
    }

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
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: TeraAuthAmbientBackground.bgColor,
        body: TeraAuthFullBleedLayout(
          showBackButton: true,
          title: 'Atur Sandi Baru',
          subtitle: 'Buat kata sandi baru untuk akun Anda.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: TeraColors.inputFill,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: const BoxDecoration(
                              color: TeraColors.softBluePill,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.vpn_key_rounded,
                              color: TeraColors.navy,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Atur kata sandi baru yang kuat untuk akun ${widget.args.email}.',
                              style: const TextStyle(
                                color: TeraColors.textSecondary,
                                fontSize: TeraFontSize.description,
                                height: 1.45,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    AuthTextField(
                      label: 'Kata Sandi Baru',
                      hintText: 'Buat kata sandi minimal 8 karakter',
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
                      onFieldSubmitted: (_) => _submitResetPassword(),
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
                      label: 'Mengandung kombinasi huruf dan angka',
                    ),
                    const SizedBox(height: 20),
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
                padding: const EdgeInsets.only(top: 20),
                child: Column(
                  children: [
                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: TeraColors.divider,
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: GestureDetector(
                        onTap: () {
                          Navigator.of(context).pushNamedAndRemoveUntil(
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
                                  fontSize: TeraFontSize.description,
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
              fontSize: TeraFontSize.description,
              fontWeight: met ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
      ],
    );
  }
}
