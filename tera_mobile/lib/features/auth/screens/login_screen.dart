import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/api/api_models.dart';
import '../../../core/api/tera_repository.dart';
import '../../../core/router/app_router.dart';
import '../../../core/state/auth_store.dart';
import '../../../core/state/badge_store.dart';
import '../../../core/state/company_store.dart';
import '../../../core/state/tera_sync_service.dart';
import '../../../core/state/toast_store.dart';
import '../../../core/theme/tera_theme.dart';
import '../models/auth_models.dart';
import '../widgets/auth_primary_button.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/tera_auth_ambient_background.dart';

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

    TeraRepository? repo;
    try {
      repo = Provider.of<TeraRepository>(context, listen: false);
    } catch (_) {
      repo = null;
    }

    if (repo != null && repo.isLiveBackend) {
      try {
        final companyStore = context.read<CompanyStore>();
        final badgeStore = context.read<BadgeStore>();
        final session = await repo.login(
          identifier: _emailController.text.trim(),
          password: _passwordController.text,
          rememberMe: _rememberMe,
        );
        await TeraSyncService.hydrateAll(
          repository: repo,
          companyStore: companyStore,
          badgeStore: badgeStore,
          session: session,
        );
        if (!mounted) return;
        setState(() => _isLoading = false);
        ToastStore.showSuccess(
          context,
          'Selamat datang, ${session.user.nama}!',
        );
        Navigator.of(context).pushNamedAndRemoveUntil(
          AppRoutes.home,
          (route) => false,
        );
      } on ApiException catch (e) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        ToastStore.showError(context, e.message);
      } catch (e) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        ToastStore.showError(
          context,
          'Gagal terhubung ke server Supabase. Periksa koneksi internet Anda.',
        );
      }
      return;
    }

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
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: TeraAuthAmbientBackground.bgColor,
        body: TeraAuthFullBleedLayout(
          showBackButton: false,
          isNavySheet: true,
          title: 'Masuk Akun',
          subtitle: 'Kelola penyewaan perangkat perusahaan Anda',
          child: Column(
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
                      darkSurface: true,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.username],
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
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
                      darkSurface: true,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.password],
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
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                                  side: BorderSide(
                                    color: Colors.white.withValues(alpha: 0.7),
                                    width: 1.5,
                                  ),
                                  fillColor: WidgetStateProperty.resolveWith((
                                    states,
                                  ) {
                                    if (states.contains(WidgetState.selected)) {
                                      return TeraColors.actionBlue;
                                    }
                                    return Colors.white.withValues(alpha: 0.12);
                                  }),
                                  onChanged: (checked) {
                                    setState(() {
                                      _rememberMe = checked ?? false;
                                    });
                                  },
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      _rememberMe = !_rememberMe;
                                    });
                                  },
                                  child: Text(
                                    'Ingat Saya',
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.90,
                                      ),
                                      fontSize: TeraFontSize.description,
                                      fontWeight: FontWeight.w500,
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
                              color: Color(0xFF93C5FD),
                              fontSize: TeraFontSize.description,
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
                padding: const EdgeInsets.only(top: 20),
                child: Column(
                  children: [
                    Divider(
                      height: 1,
                      thickness: 1,
                      color: Colors.white.withValues(alpha: 0.16),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 4,
                      runSpacing: 2,
                      children: [
                        Text(
                          'Belum memiliki akun rekanan resmi?',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.72),
                            fontSize: TeraFontSize.description,
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            Navigator.of(context).pushNamed(
                              AppRoutes.register,
                            );
                          },
                          child: const Text(
                            'Daftar Akun Baru',
                            style: TextStyle(
                              color: Color(0xFF93C5FD),
                              fontSize: TeraFontSize.description,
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
  }
}
