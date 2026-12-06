import 'package:flutter/foundation.dart';
import '../../features/auth/models/auth_models.dart';

/// Mock global authentication state shared across modules (Phase 1 frontend only).
class AuthStore extends ChangeNotifier {
  AuthStore._();

  static final AuthStore instance = AuthStore._();

  bool _isAuthenticated = false;
  String? _token;
  AuthUser? _user;

  bool get isAuthenticated => _isAuthenticated;
  String? get token => _token;
  AuthUser? get user => _user;

  /// Simulates signing in locally without any backend API call.
  void loginMock({
    required String emailOrUsername,
    bool rememberMe = false,
  }) {
    final trimmed = emailOrUsername.trim();
    final isEmail = trimmed.contains('@');
    final derivedUsername =
        isEmail ? trimmed.split('@').first : trimmed;
    final derivedEmail =
        isEmail ? trimmed : '$trimmed@karyanusantara.co.id';
    final displayName = _formatNameFromHandle(derivedUsername);

    _isAuthenticated = true;
    _token = rememberMe
        ? 'mock-tera-remember-token-2025'
        : 'mock-tera-session-token-2025';
    _user = AuthUser(
      idUser: 'USR-MOCK-001',
      nama: displayName,
      username: derivedUsername,
      email: derivedEmail,
      role: 'pelanggan',
      namaPerusahaan: 'PT Karya Nusantara Mandiri',
      nomorWhatsapp: '+62 812-3456-7890',
    );
    notifyListeners();
  }

  /// Simulates registering a new B2B PIC client account after OTP verification.
  void registerMock({
    required String picName,
    required String companyName,
    required String email,
    required String phone,
  }) {
    final cleanEmail = email.trim();
    final handle = cleanEmail.contains('@')
        ? cleanEmail.split('@').first
        : cleanEmail;
    final cleanPhone = phone.trim().startsWith('+62')
        ? phone.trim()
        : '+62 ${phone.trim()}';

    _isAuthenticated = true;
    _token = 'mock-tera-register-token-2025';
    _user = AuthUser(
      idUser: 'USR-MOCK-NEW',
      nama: picName.trim(),
      username: handle,
      email: cleanEmail,
      role: 'pelanggan',
      namaPerusahaan: companyName.trim(),
      nomorWhatsapp: cleanPhone,
    );
    notifyListeners();
  }

  /// Clears the mock session state.
  void logout() {
    _isAuthenticated = false;
    _token = null;
    _user = null;
    notifyListeners();
  }

  String _formatNameFromHandle(String handle) {
    final parts = handle
        .split(RegExp(r'[._-]+'))
        .where((part) => part.isNotEmpty)
        .map(
          (part) => part[0].toUpperCase() + part.substring(1).toLowerCase(),
        )
        .toList();
    return parts.isEmpty ? 'Jack Karabiner' : parts.join(' ');
  }
}

