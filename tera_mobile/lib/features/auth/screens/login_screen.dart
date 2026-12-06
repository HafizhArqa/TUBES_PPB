import 'package:flutter/material.dart';
import '../../../core/router/app_router.dart';
import '../../../core/state/auth_store.dart';
import '../../../core/state/toast_store.dart';
import '../../../core/theme/tera_theme.dart';
import '../models/auth_models.dart';
import '../widgets/auth_brand_header.dart';
import '../widgets/auth_primary_button.dart';
import '../widgets/auth_text_field.dart';

/// Screen 5 (Modul 1): Masuk Akun (Cobalt blue hero header + white rounded sheet).
class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    this.args = const LoginArgs(),
  });

  final LoginArgs args;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _rememberMe = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.args.expired) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ToastStore.showInfo(
          context,
          'Sesi Anda telah berakhir. Silakan masuk kembali.',
        );
      });
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submitLogin() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isLoading = true);
    await Future<void>.delayed(const Duration(milliseconds: 550));
    if (!mounted) return;

    AuthStore.instance.loginMock(
      emailOrUsername: _emailController.text,
      rememberMe: _rememberMe,
    );
    setState(() => _isLoading = false);

    ToastStore.showSuccess(
      context,
      'Berhasil masuk ke Portal Klien TERA.',
    );
    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.home,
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
              companySubtitle: 'PT Utama Telekomindo',
              title: 'Masuk Akun',
              subtitle: 'Kelola penyewaan perangkat\nperusahaan Anda',
              showBottomLeftArc: true,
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
                        (constraints.maxHeight - 52).clamp(0.0, double.infinity);
                    return SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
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
                                    AuthTextField(
                                      label: 'Email Perusahaan',
                                      hintText: 'pic@karyanusantara.co.id',
                                      controller: _emailController,
                                      prefixIcon: Icons.mail_outline_rounded,
                                      keyboardType: TextInputType.emailAddress,
                                      textInputAction: TextInputAction.next,
                                      autofillHints: const [
                                        AutofillHints.username,
                                      ],
                                      validator: (value) {
                                        if (value == null ||
                                            value.trim().isEmpty) {
                                          return 'Email perusahaan wajib diisi';
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 18),
                                    AuthTextField(
                                      label: 'Kata Sandi',
                                      hintText: 'Masukkan kata sandi akun',
                                      controller: _passwordController,
                                      prefixIcon: Icons.lock_outline_rounded,
                                      isPassword: true,
                                      textInputAction: TextInputAction.done,
                                      autofillHints: const [
                                        AutofillHints.password,
                                      ],
                                      onFieldSubmitted: (_) => _submitLogin(),
                                      validator: (value) {
                                        if (value == null || value.isEmpty) {
                                          return 'Kata sandi wajib diisi';
                                        }
                                        if (value.length < 6) {
                                          return 'Kata sandi minimal 6 karakter';
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 14),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Flexible(
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              SizedBox(
                                                width: 22,
                                                height: 22,
                                                child: Checkbox(
                                                  value: _rememberMe,
                                                  onChanged: (checked) {
                                                    setState(() {
                                                      _rememberMe =
                                                          checked ?? false;
                                                    });
                                                  },
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Flexible(
                                                child: GestureDetector(
                                                  onTap: () {
                                                    setState(() {
                                                      _rememberMe =
                                                          !_rememberMe;
                                                    });
                                                  },
                                                  child: const Text(
                                                    'Ingat Saya',
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      color: TeraColors
                                                          .textSecondary,
                                                      fontSize: 13,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        GestureDetector(
                                          onTap: () {
                                            Navigator.of(context).pushNamed(
                                              AppRoutes.forgotPassword,
                                            );
                                          },
                                          child: const Text(
                                            'Lupa Kata Sandi?',
                                            style: TextStyle(
                                              color: TeraColors.primaryBlue,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 22),
                                    AuthPrimaryButton(
                                      label: 'Masuk Sekarang',
                                      trailingIcon: Icons.arrow_forward_rounded,
                                      isLoading: _isLoading,
                                      onPressed: _submitLogin,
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
                                    Wrap(
                                      alignment: WrapAlignment.center,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      spacing: 4,
                                      runSpacing: 2,
                                      children: [
                                        const Text(
                                          'Belum memiliki akun rekanan resmi?',
                                          style: TextStyle(
                                            color: TeraColors.textMuted,
                                            fontSize: 13,
                                          ),
                                        ),
                                        GestureDetector(
                                          onTap: () {
                                            Navigator.of(context)
                                                .pushNamed(AppRoutes.register);
                                          },
                                          child: const Text(
                                            'Daftar Akun Baru',
                                            style: TextStyle(
                                              color: TeraColors.primaryBlue,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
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
