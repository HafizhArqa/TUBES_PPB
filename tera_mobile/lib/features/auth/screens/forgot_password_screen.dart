import 'package:flutter/material.dart';
import '../../../core/router/app_router.dart';
import '../../../core/state/toast_store.dart';
import '../../../core/theme/tera_theme.dart';
import '../models/auth_models.dart';
import '../widgets/auth_brand_header.dart';
import '../widgets/auth_primary_button.dart';
import '../widgets/auth_text_field.dart';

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
    await Future<void>.delayed(const Duration(milliseconds: 550));
    if (!mounted) return;

    final rawInput = _emailController.text.trim();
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
      arguments: VerifyOtpArgs(
        mode: OtpMode.reset,
        email: resolvedEmail,
      ),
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
              title: 'Lupa Kata Sandi?',
              subtitle: 'Atur ulang kata sandi akun Anda.',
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
                                              Icons.lock_reset_rounded,
                                              color: TeraColors.primaryBlue,
                                              size: 22,
                                            ),
                                          ),
                                          const SizedBox(width: 14),
                                          const Expanded(
                                            child: Text(
                                              'Masukkan email PIC atau username terdaftar. Kami akan mengirimkan tautan verifikasi dan panduan atur ulang sandi akun perusahaan Anda.',
                                              style: TextStyle(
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
                                      label: 'Email PIC / Username Perusahaan',
                                      hintText: 'pic@karyanusantara.co.id',
                                      controller: _emailController,
                                      prefixIcon: Icons.mail_outline_rounded,
                                      keyboardType: TextInputType.emailAddress,
                                      textInputAction: TextInputAction.done,
                                      onFieldSubmitted: (_) =>
                                          _submitForgotPassword(),
                                      validator: (value) {
                                        if (value == null ||
                                            value.trim().isEmpty) {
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
