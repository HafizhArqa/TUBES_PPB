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

/// Screen 3 (Modul 1): Lupa Kata Sandi (Cobalt blue hero header + white rounded sheet).
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submitForgotPassword() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isLoading = true);

    TeraRepository? repo;
    try {
      repo = Provider.of<TeraRepository>(context, listen: false);
    } catch (_) {
      repo = null;
    }

    final rawInput = _emailController.text.trim();

    if (repo != null && repo.isLiveBackend) {
      try {
        await repo.requestPasswordReset(identifier: rawInput);
        if (!mounted) return;
        setState(() => _isLoading = false);
        final devOtp = repo.lastDevOtpPreview;
        ToastStore.showInfo(
          context,
          devOtp != null && devOtp.isNotEmpty
              ? 'Kode OTP pemulihan untuk $rawInput: $devOtp (mode pengembangan).'
              : 'Tautan & kode verifikasi atur ulang dikirim ke $rawInput.',
        );
        Navigator.of(context).pushNamed(
          AppRoutes.verifyOtp,
          arguments: VerifyOtpArgs(mode: OtpMode.reset, email: rawInput),
        );
      } on ApiException catch (e) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        ToastStore.showError(context, e.message);
      } catch (_) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        ToastStore.showError(
          context,
          'Gagal mengirim tautan atur ulang sandi.',
        );
      }
      return;
    }

    await Future<void>.delayed(const Duration(milliseconds: 550));
    if (!mounted) return;

    final resolvedEmail = rawInput.contains('@')
        ? rawInput
        : '$rawInput@karyanusantara.co.id';

    setState(() => _isLoading = false);
    ToastStore.showInfo(
      context,
      'Tautan & kode verifikasi atur ulang dikirim ke $resolvedEmail.',
    );

    Navigator.of(context).pushNamed(
      AppRoutes.verifyOtp,
      arguments: VerifyOtpArgs(mode: OtpMode.reset, email: resolvedEmail),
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
          isNavySheet: true,
          title: 'Lupa Kata Sandi?',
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
                        color: Colors.white.withValues(alpha: 0.09),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.16),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.14),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.lock_reset_rounded,
                              color: Color(0xFF93C5FD),
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Masukkan email PIC atau username terdaftar. Kami akan mengirimkan tautan verifikasi dan panduan atur ulang sandi akun perusahaan Anda.',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.88),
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
                      label: 'Email PIC / Username Perusahaan',
                      hintText: 'pic@karyanusantara.co.id',
                      controller: _emailController,
                      prefixIcon: Icons.mail_outline_rounded,
                      darkSurface: true,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _submitForgotPassword(),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Email PIC atau username wajib diisi';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),
                    AuthPrimaryButton(
                      label: 'Kirim Tautan Atur Ulang',
                      leadingIcon: Icons.send_outlined,
                      isLoading: _isLoading,
                      onPressed: _submitForgotPassword,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 18),
                child: Center(
                  child: GestureDetector(
                    onTap: () {
                      Navigator.of(context).pushNamedAndRemoveUntil(
                        AppRoutes.login,
                        (route) => false,
                      );
                    },
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.arrow_back_rounded,
                          size: 17,
                          color: Color(0xFF93C5FD),
                        ),
                        SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Kembali ke Halaman Masuk',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Color(0xFF93C5FD),
                              fontSize: TeraFontSize.description,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
