import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/router/app_router.dart';
import '../../../core/state/auth_store.dart';
import '../../../core/state/toast_store.dart';
import '../../../core/theme/tera_theme.dart';
import '../models/auth_models.dart';
import '../widgets/auth_brand_header.dart';
import '../widgets/auth_primary_button.dart';
import '../widgets/otp_digit_field.dart';

/// Screen 4 (Modul 1): Verifikasi Kode OTP 6-digit on pure white canvas.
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

  final GlobalKey<OtpDigitFieldState> _otpFieldKey =
      GlobalKey<OtpDigitFieldState>();

  Timer? _countdownTimer;
  int _remainingSeconds = _initialSeconds;
  String _otpCode = '';
  bool _isLoading = false;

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

  void _resendOtp() {
    _otpFieldKey.currentState?.clear();
    setState(() => _otpCode = '');
    _startCountdown();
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

    if (_otpCode.length < 6) {
      ToastStore.showError(
        context,
        'Masukkan 6 digit kode OTP terlebih dahulu.',
      );
      return;
    }

    setState(() => _isLoading = true);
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

    return Scaffold(
      backgroundColor: TeraColors.cardBg,
      body: SafeArea(
        child: Column(
          children: [
            const AuthWhiteBackHeader(),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final minHeight =
                      (constraints.maxHeight - 44).clamp(0.0, double.infinity);
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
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
                            Column(
                              children: [
                                const SizedBox(height: 12),
                                Container(
                                  width: 64,
                                  height: 64,
                                  decoration: const BoxDecoration(
                                    color: TeraColors.softBluePill,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.verified_user_rounded,
                                    color: TeraColors.primaryBlueDark,
                                    size: 28,
                                  ),
                                ),
                                const SizedBox(height: 22),
                                const Text(
                                  'Verifikasi Kode OTP',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: TeraColors.textPrimary,
                                    fontSize: 24,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Masukkan kode keamanan 6-digit yang telah\ndikirimkan ke email perusahaan:',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: TeraColors.textMuted,
                                    fontSize: 13.5,
                                    height: 1.45,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 9,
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
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 24),
                                OtpDigitField(
                                  key: _otpFieldKey,
                                  onChanged: (code) {
                                    setState(() => _otpCode = code);
                                  },
                                ),
                                const SizedBox(height: 18),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isExpired
                                        ? TeraColors.danger
                                            .withValues(alpha: 0.10)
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
                                            fontSize: 12.5,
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
                                const SizedBox(height: 24),
                                AuthPrimaryButton(
                                  label: buttonLabel,
                                  trailingIcon: Icons.arrow_forward_rounded,
                                  isLoading: _isLoading,
                                  onPressed: _submitVerify,
                                ),
                                const SizedBox(height: 22),
                                const Text(
                                  'Tidak menerima kode OTP?',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: TeraColors.textMuted,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                GestureDetector(
                                  onTap: _resendOtp,
                                  child: const Text(
                                    'Kirim Ulang Kode',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: TeraColors.primaryBlue,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      decoration: TextDecoration.underline,
                                      decorationColor: TeraColors.primaryBlue,
                                    ),
                                  ),
                                ),
                              ],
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
                                      onTap: () =>
                                          Navigator.of(context).maybePop(),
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
                                                fontSize: 13.5,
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
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
