/// Data models and route argument contracts for Modul 1 (Auth & Onboarding).
class AuthUser {
  const AuthUser({
    required this.idUser,
    required this.nama,
    required this.username,
    required this.email,
    required this.role,
    required this.namaPerusahaan,
    required this.nomorWhatsapp,
  });

  final String idUser;
  final String nama;
  final String username;
  final String email;
  final String role;
  final String namaPerusahaan;
  final String nomorWhatsapp;
}

/// Flow mode for the 6-digit OTP verification screen.
enum OtpMode {
  register,
  reset,
}

/// Arguments passed to `/verify-otp`.
class VerifyOtpArgs {
  const VerifyOtpArgs({
    required this.mode,
    required this.email,
    this.picName,
    this.companyName,
    this.phone,
  });

  final OtpMode mode;
  final String email;
  final String? picName;
  final String? companyName;
  final String? phone;
}

/// Arguments passed to `/reset-password`.
class ResetPasswordArgs {
  const ResetPasswordArgs({
    required this.email,
    required this.token,
  });

  final String email;
  final String token;
}

/// Arguments passed to `/login`.
class LoginArgs {
  const LoginArgs({this.expired = false});

  final bool expired;
}

