import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/api/api_models.dart';
import '../../../core/api/tera_repository.dart';
import '../../../core/router/app_router.dart';
import '../../../core/state/badge_store.dart';
import '../../../core/state/company_store.dart';
import '../../../core/state/tera_sync_service.dart';
import '../../../core/state/toast_store.dart';
import '../../../core/theme/tera_theme.dart';
import '../models/auth_models.dart';
import '../widgets/auth_primary_button.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/tera_auth_ambient_background.dart';

/// Screen 2 (Modul 1): Daftar Akun (Cobalt blue hero header + white rounded sheet).
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _picNameController = TextEditingController();
  final _companyNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _whatsappController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _acceptedTerms = false;
  bool _isLoading = false;

  late final TapGestureRecognizer _termsRecognizer;
  late final TapGestureRecognizer _privacyRecognizer;

  @override
  void initState() {
    super.initState();
    _termsRecognizer = TapGestureRecognizer()
      ..onTap = () => _showLegalDialog(
        title: 'Ketentuan Layanan B2B TERA',
        body: 'Akun ini diperuntukkan bagi PIC resmi perusahaan rekanan PT Utama Telekomindo untuk pengajuan sewa perangkat nirkabel (Handy Talky, Radio Rig, Repeater, & Antena), pemantauan kontrak, dan layanan garansi SLA.',
      );
    _privacyRecognizer = TapGestureRecognizer()
      ..onTap = () => _showLegalDialog(
        title: 'Kebijakan Privasi TERA',
        body: 'Seluruh data PIC, email korporasi, nomor WhatsApp, serta dokumen legal perusahaan dilindungi enkripsi standar ISO 27001 dan hanya digunakan untuk verifikasi akun serta operasional kontrak sewa.',
      );
  }

  @override
  void dispose() {
    _termsRecognizer.dispose();
    _privacyRecognizer.dispose();
    _picNameController.dispose();
    _companyNameController.dispose();
    _emailController.dispose();
    _whatsappController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _showLegalDialog({required String title, required String body}) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TeraRadius.card),
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: TeraColors.textPrimary,
            fontSize: TeraFontSize.title,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          body,
          style: const TextStyle(
            color: TeraColors.textSecondary,
            fontSize: TeraFontSize.description,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }

  Future<void> _submitRegister() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (!_acceptedTerms) {
      ToastStore.showError(
        context,
        'Harap setujui Ketentuan Layanan & Kebijakan Privasi TERA.',
      );
      return;
    }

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
        final session = await repo.register(
          namaPic: _picNameController.text.trim(),
          namaPerusahaan: _companyNameController.text.trim(),
          email: _emailController.text.trim(),
          nomorWa: _whatsappController.text.trim(),
          password: _passwordController.text,
          passwordConfirmation: _confirmPasswordController.text,
        );
        if (!mounted) return;

        if (session != null) {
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
            'Pendaftaran berhasil! Akun perusahaan Anda sudah aktif.',
          );
          Navigator.of(context)
              .pushNamedAndRemoveUntil(AppRoutes.home, (route) => false);
          return;
        }

        setState(() => _isLoading = false);
        ToastStore.showInfo(
          context,
          'Kode verifikasi telah dikirim ke ${_emailController.text.trim()}.',
        );
        Navigator.of(context).pushNamed(
          AppRoutes.verifyOtp,
          arguments: VerifyOtpArgs(
            mode: OtpMode.register,
            email: _emailController.text.trim(),
            picName: _picNameController.text.trim(),
            companyName: _companyNameController.text.trim(),
            phone: _whatsappController.text.trim(),
          ),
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
          'Gagal mendaftarkan akun. Periksa koneksi internet Anda.',
        );
      }
      return;
    }

    await Future<void>.delayed(const Duration(milliseconds: 550));
    if (!mounted) return;

    setState(() => _isLoading = false);
    ToastStore.showInfo(
      context,
      'Kode OTP 6-digit telah dikirim ke ${_emailController.text.trim()}.',
    );
    Navigator.of(context).pushNamed(
      AppRoutes.verifyOtp,
      arguments: VerifyOtpArgs(
        mode: OtpMode.register,
        email: _emailController.text.trim(),
        picName: _picNameController.text.trim(),
        companyName: _companyNameController.text.trim(),
        phone: _whatsappController.text.trim(),
      ),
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
          title: 'Daftar Akun',
          subtitle: 'Buat akun mitra resmi TERA',
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                                  AuthTextField(
                                    label: 'Nama Lengkap PIC',
                                    hintText:
                                        'Nama penanggung jawab operasional',
                                    controller: _picNameController,
                                    prefixIcon: Icons.person_outline_rounded,
                                    textInputAction: TextInputAction.next,
                                    validator: (value) {
                                      if (value == null ||
                                          value.trim().isEmpty) {
                                        return 'Nama lengkap PIC wajib diisi';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 16),
                                  AuthTextField(
                                    label: 'Nama Perusahaan (PT / CV)',
                                    hintText: 'PT Karya Nusantara Mandiri',
                                    controller: _companyNameController,
                                    prefixIcon: Icons.business_outlined,
                                    textInputAction: TextInputAction.next,
                                    validator: (value) {
                                      if (value == null ||
                                          value.trim().isEmpty) {
                                        return 'Nama perusahaan wajib diisi';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 16),
                                  AuthTextField(
                                    label: 'Email Korporasi',
                                    hintText: 'nama@perusahaan.co.id',
                                    controller: _emailController,
                                    prefixIcon: Icons.alternate_email_rounded,
                                    keyboardType: TextInputType.emailAddress,
                                    textInputAction: TextInputAction.next,
                                    validator: (value) {
                                      final text = value?.trim() ?? '';
                                      if (text.isEmpty) {
                                        return 'Email korporasi wajib diisi';
                                      }
                                      final emailRegex = RegExp(
                                        r'^[\w\.\-+]+@[\w\-]+\.[\w\.\-]+$',
                                      );
                                      if (!emailRegex.hasMatch(text)) {
                                        return 'Format email korporasi tidak valid';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 16),
                                  RichText(
                                    text: const TextSpan(
                                      text: 'Nomor WhatsApp PIC',
                                      style: TextStyle(
                                        color: TeraColors.textPrimary,
                                        fontSize: TeraFontSize.subtitle,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      children: [
                                        TextSpan(
                                          text: ' *',
                                          style: TextStyle(
                                            color: TeraColors.danger,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        width: 58,
                                        height: 52,
                                        decoration: BoxDecoration(
                                          color: TeraColors.softBluePill,
                                          borderRadius: BorderRadius.circular(
                                            TeraRadius.input,
                                          ),
                                        ),
                                        alignment: Alignment.center,
                                        child: const Text(
                                          '+62',
                                          style: TextStyle(
                                            color: TeraColors.navy,
                                            fontSize: TeraFontSize.subtitle,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: AuthTextField(
                                          label: '',
                                          isRequired: false,
                                          hintText: '812-3456-7890',
                                          controller: _whatsappController,
                                          suffixIcon: Icons.smartphone_rounded,
                                          keyboardType: TextInputType.phone,
                                          textInputAction: TextInputAction.next,
                                          inputFormatters: [
                                            FilteringTextInputFormatter.allow(
                                              RegExp(r'[0-9\- ]'),
                                            ),
                                          ],
                                          validator: (value) {
                                            final digits = (value ?? '')
                                                .replaceAll(RegExp(r'\D'), '');
                                            if (digits.isEmpty) {
                                              return 'Nomor WhatsApp PIC wajib diisi';
                                            }
                                            if (digits.length < 9 ||
                                                digits.length > 14) {
                                              return 'Masukkan nomor WhatsApp yang valid';
                                            }
                                            return null;
                                          },
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  AuthTextField(
                                    label: 'Kata Sandi',
                                    hintText:
                                        'Buat kata sandi minimal 8 karakter',
                                    helperRightText: 'Minimal 8 karakter',
                                    controller: _passwordController,
                                    prefixIcon: Icons.lock_outline_rounded,
                                    isPassword: true,
                                    textInputAction: TextInputAction.next,
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return 'Kata sandi wajib diisi';
                                      }
                                      if (value.length < 8) {
                                        return 'Kata sandi minimal 8 karakter';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 16),
                                  AuthTextField(
                                    label: 'Konfirmasi Kata Sandi',
                                    hintText: 'Ulangi kata sandi di atas',
                                    controller: _confirmPasswordController,
                                    prefixIcon: Icons.lock_reset_rounded,
                                    isPassword: true,
                                    textInputAction: TextInputAction.done,
                                    onFieldSubmitted: (_) => _submitRegister(),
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
                                  const SizedBox(height: 18),
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: Checkbox(
                                          value: _acceptedTerms,
                                          onChanged: (checked) {
                                            setState(() {
                                              _acceptedTerms = checked ?? false;
                                            });
                                          },
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: RichText(
                                          text: TextSpan(
                                            style: const TextStyle(
                                              color: TeraColors.textSecondary,
                                              fontSize: TeraFontSize.description,
                                              height: 1.45,
                                            ),
                                            children: [
                                              const TextSpan(
                                                text: 'Saya menyetujui ',
                                              ),
                                              TextSpan(
                                                text: 'Ketentuan Layanan',
                                                recognizer: _termsRecognizer,
                                                style: const TextStyle(
                                                  color: TeraColors.primaryBlue,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              const TextSpan(text: ' & '),
                                              TextSpan(
                                                text: 'Kebijakan Privasi',
                                                recognizer: _privacyRecognizer,
                                                style: const TextStyle(
                                                  color: TeraColors.primaryBlue,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              const TextSpan(text: ' TERA.'),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 22),
                                  AuthPrimaryButton(
                                    label: 'Daftar Sekarang',
                                    isLoading: _isLoading,
                                    onPressed: _submitRegister,
                                  ),
                                  const SizedBox(height: 22),
                                  const Divider(
                                    height: 1,
                                    thickness: 1,
                                    color: TeraColors.divider,
                                  ),
                                  const SizedBox(height: 18),
                                  Center(
                                    child: Wrap(
                                      alignment: WrapAlignment.center,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      spacing: 5,
                                      runSpacing: 4,
                                      children: [
                                        const Text(
                                          'Sudah memiliki akun?',
                                          style: TextStyle(
                                            color: TeraColors.textMuted,
                                            fontSize: TeraFontSize.description,
                                          ),
                                        ),
                                        GestureDetector(
                                          onTap: () {
                                            Navigator.of(context)
                                                .pushReplacementNamed(
                                                  AppRoutes.login,
                                                );
                                          },
                                          child: const Text(
                                            'Masuk ke Portal',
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
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
  }
}
