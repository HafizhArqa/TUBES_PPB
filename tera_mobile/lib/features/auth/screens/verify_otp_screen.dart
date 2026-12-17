import 'dart:async';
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
import '../widgets/otp_digit_field.dart';
import '../widgets/tera_auth_ambient_background.dart';

/// Screen 4 (Modul 1): Verifikasi Kode OTP 8-digit on pure white canvas.
class VerifyOtpScreen extends StatefulWidget {
  const VerifyOtpScreen({
    super.key,
    required this.args,
  });

  final VerifyOtpArgs args;

  @override
  State<VerifyOtpScreen> createState() => _VerifyOtpScreenState();
}

class _VerifyOtpScreenState extends State<VerifyOtpScreen> {
  static const int _initialSeconds = 600; // 10:00
  static const int _otpLength = 8;

  final GlobalKey<OtpDigitFieldState> _otpFieldKey =
      GlobalKey<OtpDigitFieldState>();

  Timer? _countdownTimer;
  int _remainingSeconds = _initialSeconds;
  String _otpCode = '';
  bool _isLoading = false;
  bool _isResending = false;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    _remainingSeconds = _initialSeconds;
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        setState(() => _remainingSeconds = 0);
        timer.cancel();
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  String get _formattedTimer {
    final minutes = (_remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (_remainingSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  Future<void> _resendOtp() async {
    if (_isResending) return;

    TeraRepository? repo;
    try {
      repo = Provider.of<TeraRepository>(context, listen: false);
    } catch (_) {
      repo = null;
    }

    if (repo != null && repo.isLiveBackend) {
      setState(() => _isResending = true);
      try {
        if (widget.args.mode == OtpMode.register) {
          await repo.resendRegisterOtp(email: widget.args.email);
        } else {
          await repo.resendResetOtp(email: widget.args.email);
        }
        if (!mounted) return;
      } on ApiException catch (e) {
        if (!mounted) return;
        setState(() => _isResending = false);
        ToastStore.showError(context, e.message);
        return;
      } catch (_) {
        if (!mounted) return;
        setState(() => _isResending = false);
        ToastStore.showError(context, 'Gagal mengirim ulang kode OTP.');
        return;
      }
      setState(() => _isResending = false);
    }

    _otpFieldKey.currentState?.clear();
    setState(() => _otpCode = '');
    _startCountdown();

    if (!mounted) return;
    ToastStore.showInfo(
      context,
      'Kode OTP baru telah dikirim ulang ke ${widget.args.email}.',
    );
  }

  Future<void> _submitVerify() async {
    if (_remainingSeconds == 0) {
      ToastStore.showError(
        context,
        'Kode OTP telah kedaluwarsa. Silakan kirim ulang kode baru.',
      );
      return;
    }

    if (_otpCode.length < _otpLength) {
      ToastStore.showError(
        context,
        'Masukkan $_otpLength digit kode OTP terlebih dahulu.',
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
        if (widget.args.mode == OtpMode.register) {
          final companyStore = context.read<CompanyStore>();
          final badgeStore = context.read<BadgeStore>();
          final session = await repo.verifyRegisterOtp(
            email: widget.args.email,
            otpCode: _otpCode,
            picName: widget.args.picName,
            companyName: widget.args.companyName,
            phone: widget.args.phone,
          );
          if (session != null) {
            await TeraSyncService.hydrateAll(
              repository: repo,
              companyStore: companyStore,
              badgeStore: badgeStore,
              session: session,
            );
          }
          if (!mounted) return;
          setState(() => _isLoading = false);
          ToastStore.showSuccess(
            context,
            'Verifikasi OTP berhasil! Akun perusahaan Anda aktif.',
          );
          Navigator.of(context).pushNamedAndRemoveUntil(
            AppRoutes.home,
            (route) => false,
          );
        } else {
          final token = await repo.verifyResetOtp(
            email: widget.args.email,
            otpCode: _otpCode,
          );
          if (!mounted) return;
          setState(() => _isLoading = false);
          ToastStore.showSuccess(
            context,
            'OTP terverifikasi. Silakan buat kata sandi baru Anda.',
          );
          Navigator.of(context).pushReplacementNamed(
            AppRoutes.resetPassword,
            arguments: ResetPasswordArgs(
              email: widget.args.email,
              token: token,
            ),
          );
        }
      } on ApiException catch (e) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        ToastStore.showError(context, e.message);
      } catch (_) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        ToastStore.showError(context, 'Verifikasi kode OTP gagal.');
      }
      return;
    }

    await Future<void>.delayed(const Duration(milliseconds: 550));
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (widget.args.mode == OtpMode.register) {
      AuthStore.instance.registerMock(
        picName: widget.args.picName ?? 'PIC Perusahaan',
        companyName: widget.args.companyName ?? 'PT Karya Nusantara Mandiri',
        email: widget.args.email,
        phone: widget.args.phone ?? '812-3456-7890',
      );
      ToastStore.showSuccess(
        context,
        'Verifikasi OTP berhasil! Akun perusahaan Anda aktif.',
      );
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.home,
        (route) => false,
      );
    } else {
      ToastStore.showSuccess(
        context,
        'OTP terverifikasi. Silakan buat kata sandi baru Anda.',
      );
      Navigator.of(context).pushReplacementNamed(
        AppRoutes.resetPassword,
        arguments: ResetPasswordArgs(
          email: widget.args.email,
          token: 'mock-reset-token-$_otpCode',
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isExpired = _remainingSeconds == 0;
    final buttonLabel = widget.args.mode == OtpMode.register
        ? 'Verifikasi & Masuk'
        : 'Verifikasi & Atur Sandi';

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: TeraAuthAmbientBackground.bgColor,
        body: TeraAuthFullBleedLayout(
          showBackButton: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Column(
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: const BoxDecoration(
                      color: TeraColors.softBluePill,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.verified_user_rounded,
                      color: TeraColors.navy,
                      size: 26,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Verifikasi Kode OTP',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: TeraAuthAmbientBackground.brandNavy,
                      fontSize: TeraFontSize.title,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Masukkan kode keamanan 8-digit yang telah\ndikirimkan ke email perusahaan:',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: TeraColors.textMuted,
                      fontSize: TeraFontSize.description,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: TeraColors.inputFill,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      widget.args.email,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: TeraColors.primaryBlue,
                        fontSize: TeraFontSize.description,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  OtpDigitField(
                    key: _otpFieldKey,
                    length: _otpLength,
                    onChanged: (code) {
                      setState(() => _otpCode = code);
                    },
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: isExpired
                          ? TeraColors.danger.withValues(alpha: 0.10)
                          : TeraColors.inputFill,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.access_time_rounded,
                          size: 16,
                          color: isExpired
                              ? TeraColors.danger
                              : TeraColors.primaryBlue,
                        ),
                        const SizedBox(width: 7),
                        Flexible(
                          child: Text(
                            isExpired
                                ? 'Kode kedaluwarsa'
                                : 'Kode berlaku selama $_formattedTimer',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: isExpired
                                  ? TeraColors.danger
                                  : TeraColors.textSecondary,
                              fontSize: TeraFontSize.description,
                              fontWeight: FontWeight.w600,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  AuthPrimaryButton(
                    label: buttonLabel,
                    trailingIcon: Icons.arrow_forward_rounded,
                    isLoading: _isLoading,
                    onPressed: _submitVerify,
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Tidak menerima kode OTP?',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: TeraColors.textMuted,
                      fontSize: TeraFontSize.description,
                    ),
                  ),
                  const SizedBox(height: 4),
                  GestureDetector(
                    onTap: _isResending ? null : _resendOtp,
                    child: Text(
                      _isResending ? 'Mengirim ulang...' : 'Kirim Ulang Kode',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _isResending
                            ? TeraColors.textMuted
                            : TeraColors.primaryBlue,
                        fontSize: TeraFontSize.description,
                        fontWeight: FontWeight.w700,
                        decoration: _isResending
                            ? TextDecoration.none
                            : TextDecoration.underline,
                        decorationColor: TeraColors.primaryBlue,
                      ),
                    ),
                  ),
                  if (widget.args.mode == OtpMode.register) ...[
                    const SizedBox(height: 14),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.of(context).pushNamedAndRemoveUntil(
                          AppRoutes.login,
                          (route) => false,
                        );
                      },
                      icon: const Icon(
                        Icons.mark_email_read_outlined,
                        size: 16,
                        color: TeraColors.primaryBlue,
                      ),
                      label: const Text(
                        'Sudah klik link konfirmasi di email? Masuk',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: TeraColors.primaryBlue,
                          fontSize: TeraFontSize.description,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(top: 18),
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
                        onTap: () => Navigator.of(context).maybePop(),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Icon(
                              Icons.edit_outlined,
                              size: 17,
                              color: TeraColors.textSecondary,
                            ),
                            SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'Ubah Email Perusahaan',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: TeraColors.textSecondary,
                                  fontSize: TeraFontSize.description,
                                  fontWeight: FontWeight.w600,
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
