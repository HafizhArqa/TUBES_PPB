import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';
import 'api_models.dart';
import 'tera_repository.dart';

/// Live REST API implementation of [TeraRepository] connected directly to the
/// shared `TUBES_PPWEB` NestJS + Prisma ORM + Neon PostgreSQL backend.
///
/// Both the Web Portal (`TUBES_PPWEB`) and Mobile App (`TUBES_PPB`) share the
/// exact same REST endpoints (`/api/auth/*`, `/api/pelanggan/*`, `/api/files/*`)
/// and single Neon PostgreSQL database, keeping accounts, companies, unit
/// catalog, rental requests, contracts, invoices, payments, and SLA tickets
/// synchronized in real time.
class NestJsTeraRepository implements TeraRepository {
  NestJsTeraRepository({http.Client? client})
    : _client = client ?? http.Client();

  static const String _tokenStorageKey = 'tera_nestjs_auth_token';
  static const String _activePelangganStorageKey =
      'tera_nestjs_active_pelanggan_id';
  static const Duration _timeout = Duration(seconds: 25);

  static const List<BankAccountDto> _officialBankAccounts = <BankAccountDto>[
    BankAccountDto(
      bankCode: 'MANDIRI',
      bankName: 'Bank Mandiri',
      accountNumber: '123-00-0987654-1',
      accountHolder: 'PT Utama Telekomindo',
    ),
    BankAccountDto(
      bankCode: 'BCA',
      bankName: 'BCA Giro',
      accountNumber: '789-0123-456',
      accountHolder: 'PT Utama Telekomindo',
    ),
  ];

  final http.Client _client;
  final Random _random = Random();

  String? _token;
  String? _currentAuthUid;
  int? _activePelangganId;
  String? _lastDevOtpPreview;
  AuthSessionDto? _cachedSession;

  final Map<int, List<CartItemDto>> _cartsByCompany =
      <int, List<CartItemDto>>{};
  final Set<int> _locallyReadNotifIds = <int>{};
  final Map<int, CompanyRatingDto> _companyRatingsCache =
      <int, CompanyRatingDto>{};

  @override
  bool get isLiveBackend => true;

  @override
  String? get currentAuthUid => _currentAuthUid;

  @override
  int get otpLength => 6;

  @override
  String? get lastDevOtpPreview => _lastDevOtpPreview;

  // ==================== PERSISTENCE & HTTP HELPERS ====================

  Future<void> _persistSession({
    required String? token,
    required bool rememberMe,
    int? activePelangganId,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (token != null && token.isNotEmpty && rememberMe) {
        await prefs.setString(_tokenStorageKey, token);
      } else {
        await prefs.remove(_tokenStorageKey);
      }
      if (activePelangganId != null && activePelangganId > 0) {
        await prefs.setInt(_activePelangganStorageKey, activePelangganId);
      } else if (token == null) {
        await prefs.remove(_activePelangganStorageKey);
      }
    } catch (_) {
      // SharedPreferences might be unavailable in isolated test contexts.
    }
  }

  Future<void> _persistActivePelangganId(int idPelanggan) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (idPelanggan > 0) {
        await prefs.setInt(_activePelangganStorageKey, idPelanggan);
      }
    } catch (_) {}
  }

  Map<String, String> _headers({
    int? activePelangganId,
    bool includeJsonContentType = true,
  }) {
    final headers = <String, String>{
      'Accept': 'application/json',
      if (includeJsonContentType) 'Content-Type': 'application/json',
    };
    final token = _token;
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    final pelId = activePelangganId ?? _activePelangganId;
    if (pelId != null && pelId > 0) {
      headers['X-Active-Pelanggan-Id'] = pelId.toString();
    }
    return headers;
  }

  void _requireToken() {
    if (_token == null || _token!.isEmpty) {
      throw const ApiException(
        message: 'Sesi Anda telah berakhir. Silakan masuk kembali.',
        statusCode: 401,
      );
    }
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? query,
    Map<String, dynamic>? body,
    int? activePelangganId,
    bool requireAuth = true,
  }) async {
    if (requireAuth) _requireToken();

    final uri = ApiConfig.resolve(path, query);
    final headers = _headers(
      activePelangganId: activePelangganId,
      includeJsonContentType: body != null,
    );

    http.Response response;
    try {
      final encoded = body != null ? jsonEncode(body) : null;
      switch (method.toUpperCase()) {
        case 'GET':
          response = await _client.get(uri, headers: headers).timeout(_timeout);
        case 'POST':
          response = await _client
              .post(uri, headers: headers, body: encoded)
              .timeout(_timeout);
        case 'PUT':
          response = await _client
              .put(uri, headers: headers, body: encoded)
              .timeout(_timeout);
        case 'PATCH':
          response = await _client
              .patch(uri, headers: headers, body: encoded)
              .timeout(_timeout);
        case 'DELETE':
          response = await _client
              .delete(uri, headers: headers, body: encoded)
              .timeout(_timeout);
        default:
          throw ApiException(message: 'HTTP method tidak didukung: $method');
      }
    } on TimeoutException {
      throw ApiException(
        message:
            'Koneksi ke Backend TERA (${ApiConfig.apiBaseUrl}) timeout. Pastikan server NestJS aktif.',
        statusCode: 408,
      );
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException(
        message:
            'Tidak dapat terhubung ke Backend NestJS (${ApiConfig.apiBaseUrl}). Pastikan server backend PPWEB sedang berjalan.',
        statusCode: 0,
      );
    }

    return _decodeResponse(response.statusCode, response.body);
  }

  Future<Map<String, dynamic>> _multipartPost(
    String path, {
    required Map<String, String> fields,
    String? fileField,
    Uint8List? fileBytes,
    String? fileName,
    int? activePelangganId,
  }) async {
    _requireToken();

    final uri = ApiConfig.resolve(path);
    final request = http.MultipartRequest('POST', uri)
      ..headers.addAll(
        _headers(
          activePelangganId: activePelangganId,
          includeJsonContentType: false,
        ),
      )
      ..fields.addAll(fields);

    if (fileField != null && fileBytes != null && fileBytes.isNotEmpty) {
      final safeName = _sanitizeFileName(fileName ?? 'lampiran.pdf');
      request.files.add(
        http.MultipartFile.fromBytes(
          fileField,
          fileBytes,
          filename: safeName,
          contentType: MediaType.parse(_mimeTypeForFileName(safeName)),
        ),
      );
    }

    http.Response response;
    try {
      final streamed = await _client.send(request).timeout(_timeout);
      response = await http.Response.fromStream(streamed);
    } on TimeoutException {
      throw ApiException(
        message:
            'Unggahan ke Backend TERA (${ApiConfig.apiBaseUrl}) timeout. Coba lagi.',
        statusCode: 408,
      );
    } catch (_) {
      throw ApiException(
        message:
            'Gagal mengunggah berkas ke Backend NestJS (${ApiConfig.apiBaseUrl}).',
        statusCode: 0,
      );
    }

    return _decodeResponse(response.statusCode, response.body);
  }

  Map<String, dynamic> _decodeResponse(int statusCode, String rawBody) {
    Map<String, dynamic> decoded = <String, dynamic>{};
    if (rawBody.trim().isNotEmpty) {
      try {
        final parsed = jsonDecode(rawBody);
        if (parsed is Map<String, dynamic>) {
          decoded = parsed;
        } else if (parsed is Map) {
          decoded = Map<String, dynamic>.from(parsed);
        }
      } catch (_) {
        // Non-JSON payload (e.g. HTML error page) handled below.
      }
    }

    if (statusCode >= 400 || decoded['success'] == false) {
      throw ApiException(
        message: _extractErrorMessage(decoded, statusCode),
        statusCode: statusCode,
      );
    }

    return decoded;
  }

  String _extractErrorMessage(Map<String, dynamic> payload, int statusCode) {
    final errors = payload['errors'];
    if (errors is List && errors.isNotEmpty) {
      return errors.first.toString();
    }
    if (errors is Map && errors.isNotEmpty) {
      final firstVal = errors.values.first;
      if (firstVal is List && firstVal.isNotEmpty) {
        return firstVal.first.toString();
      }
      if (firstVal != null) return firstVal.toString();
    }
    final msg = payload['message'];
    if (msg is List && msg.isNotEmpty) {
      return msg.first.toString();
    }
    if (msg is String && msg.trim().isNotEmpty) {
      return msg.trim();
    }
    if (statusCode == 401) {
      return 'Sesi berakhir atau kredensial tidak sesuai. Silakan masuk kembali.';
    }
    if (statusCode == 403) {
      return 'Anda tidak memiliki hak akses untuk tindakan ini.';
    }
    return 'Terjadi kesalahan pada server backend (HTTP $statusCode).';
  }

  // ==================== AUTH ====================

  @override
  Future<AuthSessionDto?> tryRestoreSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedToken = prefs.getString(_tokenStorageKey);
      if (savedToken == null || savedToken.trim().isEmpty) {
        return null;
      }
      _token = savedToken.trim();
      final savedPel = prefs.getInt(_activePelangganStorageKey);
      if (savedPel != null && savedPel > 0) {
        _activePelangganId = savedPel;
      }
      return await getCurrentSession();
    } catch (_) {
      await logout();
      return null;
    }
  }

  @override
  Future<AuthSessionDto> login({
    required String identifier,
    required String password,
    bool rememberMe = true,
  }) async {
    final cleanId = identifier.trim();
    if (cleanId.isEmpty) {
      throw const ApiException(
        message: 'Masukkan email atau username akun Anda.',
        statusCode: 422,
      );
    }

    final payload = await _request(
      'POST',
      '/auth/login',
      body: <String, dynamic>{
        'email': cleanId,
        'password': password,
      },
      requireAuth: false,
    );

    final role = (payload['role'] ?? _asMap(payload['user'])?['role'] ?? '')
        .toString()
        .toLowerCase();
    if (role == 'admin') {
      await logout();
      throw const ApiException(
        message:
            'Akun Administrator hanya dapat digunakan di Portal Web Admin TERA. Gunakan akun Klien (Pelanggan) untuk masuk ke aplikasi mobile.',
        statusCode: 403,
      );
    }

    final token = (payload['access_token'] ?? '').toString().trim();
    if (token.isEmpty) {
      throw const ApiException(
        message: 'Token autentikasi tidak diterima dari server.',
        statusCode: 500,
      );
    }

    _token = token;
    final session = _parseAuthSession(payload, token: token);
    _cachedSession = session;
    _activePelangganId = session.activePelangganId > 0
        ? session.activePelangganId
        : null;

    await _persistSession(
      token: token,
      rememberMe: rememberMe,
      activePelangganId: _activePelangganId,
    );
    return session;
  }

  @override
  Future<AuthSessionDto?> register({
    required String namaPic,
    required String namaPerusahaan,
    required String email,
    required String nomorWa,
    required String password,
    required String passwordConfirmation,
  }) async {
    if (password != passwordConfirmation) {
      throw const ApiException(
        message: 'Konfirmasi kata sandi tidak cocok.',
        statusCode: 422,
      );
    }
    if (password.length < 8) {
      throw const ApiException(
        message: 'Kata sandi minimal 8 karakter.',
        statusCode: 422,
      );
    }

    final cleanEmail = email.trim().toLowerCase();
    final cleanPic = namaPic.trim();
    final cleanCompany = namaPerusahaan.trim();
    final cleanPhone = _normalizePhone(nomorWa);
    var username = _deriveUsername(cleanEmail, cleanPic);

    Map<String, dynamic> payload;
    try {
      payload = await _request(
        'POST',
        '/auth/register-otp/request',
        body: <String, dynamic>{
          'nama': cleanPic,
          'username': username,
          'email': cleanEmail,
          'password': password,
          'nama_perusahaan': cleanCompany.isNotEmpty ? cleanCompany : cleanPic,
          if (cleanPhone.isNotEmpty) 'pic_telepon': cleanPhone,
        },
        requireAuth: false,
      );
    } on ApiException catch (e) {
      // Retry once with random numeric suffix if derived username collides.
      if (e.statusCode == 409 && e.message.toLowerCase().contains('username')) {
        username = '${username}_${1000 + _random.nextInt(9000)}';
        payload = await _request(
          'POST',
          '/auth/register-otp/request',
          body: <String, dynamic>{
            'nama': cleanPic,
            'username': username,
            'email': cleanEmail,
            'password': password,
            'nama_perusahaan':
                cleanCompany.isNotEmpty ? cleanCompany : cleanPic,
            if (cleanPhone.isNotEmpty) 'pic_telepon': cleanPhone,
          },
          requireAuth: false,
        );
      } else {
        rethrow;
      }
    }

    final preview = payload['dev_otp_preview']?.toString().trim();
    _lastDevOtpPreview = (preview != null && preview.isNotEmpty)
        ? preview
        : null;

    // Returning `null` signals RegisterScreen to navigate to VerifyOtpScreen
    // so the user enters the 6-digit OTP sent to their Gmail inbox.
    return null;
  }

  @override
  Future<AuthSessionDto?> verifyRegisterOtp({
    required String email,
    required String otpCode,
    String? picName,
    String? companyName,
    String? phone,
  }) async {
    final payload = await _request(
      'POST',
      '/auth/register-otp/verify',
      body: <String, dynamic>{
        'email': email.trim().toLowerCase(),
        'otp': otpCode.trim(),
      },
      requireAuth: false,
    );

    final token = (payload['access_token'] ?? '').toString().trim();
    if (token.isEmpty) {
      throw const ApiException(
        message: 'Verifikasi berhasil tetapi token sesi tidak diterima.',
        statusCode: 500,
      );
    }

    _token = token;
    _lastDevOtpPreview = null;
    final session = _parseAuthSession(payload, token: token);
    _cachedSession = session;
    _activePelangganId = session.activePelangganId > 0
        ? session.activePelangganId
        : null;

    await _persistSession(
      token: token,
      rememberMe: true,
      activePelangganId: _activePelangganId,
    );
    return session;
  }

  @override
  Future<void> resendRegisterOtp({required String email}) async {
    final payload = await _request(
      'POST',
      '/auth/register-otp/resend',
      body: <String, dynamic>{'email': email.trim().toLowerCase()},
      requireAuth: false,
    );
    final preview = payload['dev_otp_preview']?.toString().trim();
    _lastDevOtpPreview = (preview != null && preview.isNotEmpty)
        ? preview
        : null;
  }

  @override
  Future<void> requestPasswordReset({required String identifier}) async {
    final cleanEmail = identifier.trim().toLowerCase();
    if (!cleanEmail.contains('@')) {
      throw const ApiException(
        message: 'Masukkan alamat email terdaftar untuk menerima kode OTP.',
        statusCode: 422,
      );
    }

    final payload = await _request(
      'POST',
      '/auth/forgot-password',
      body: <String, dynamic>{'email': cleanEmail},
      requireAuth: false,
    );
    final preview = payload['dev_otp_preview']?.toString().trim();
    _lastDevOtpPreview = (preview != null && preview.isNotEmpty)
        ? preview
        : null;
  }

  @override
  Future<String> verifyResetOtp({
    required String email,
    required String otpCode,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final cleanOtp = otpCode.trim();
    await _request(
      'POST',
      '/auth/verify-otp',
      body: <String, dynamic>{
        'email': cleanEmail,
        'otp': cleanOtp,
      },
      requireAuth: false,
    );
    // NestJS `/auth/reset-password` consumes the verified 6-digit OTP code.
    return cleanOtp;
  }

  @override
  Future<void> resendResetOtp({required String email}) async {
    await requestPasswordReset(identifier: email);
  }

  @override
  Future<void> resetPassword({
    required String email,
    required String token,
    required String password,
    required String passwordConfirmation,
  }) async {
    if (password != passwordConfirmation) {
      throw const ApiException(
        message: 'Konfirmasi kata sandi baru tidak cocok.',
        statusCode: 422,
      );
    }
    if (password.length < 8) {
      throw const ApiException(
        message: 'Kata sandi baru minimal 8 karakter.',
        statusCode: 422,
      );
    }

    await _request(
      'POST',
      '/auth/reset-password',
      body: <String, dynamic>{
        'email': email.trim().toLowerCase(),
        'otp': token.trim(),
        'password': password,
      },
      requireAuth: false,
    );
    _lastDevOtpPreview = null;
  }

  @override
  Future<void> logout() async {
    _token = null;
    _currentAuthUid = null;
    _activePelangganId = null;
    _lastDevOtpPreview = null;
    _cachedSession = null;
    _cartsByCompany.clear();
    _locallyReadNotifIds.clear();
    _companyRatingsCache.clear();
    await _persistSession(token: null, rememberMe: false);
  }

  // ==================== SESSION, DASHBOARD, MULTI-PT & PROFILE ====================

  @override
  Future<AuthSessionDto> getCurrentSession() async {
    _requireToken();
    final payload = await _request('GET', '/auth/me');
    final role = (payload['role'] ?? _asMap(payload['user'])?['role'] ?? '')
        .toString()
        .toLowerCase();
    if (role == 'admin') {
      await logout();
      throw const ApiException(
        message:
            'Akun Administrator hanya dapat digunakan di Portal Web Admin TERA.',
        statusCode: 403,
      );
    }
    final session = _parseAuthSession(payload, token: _token!);
    _cachedSession = session;
    if (session.activePelangganId > 0) {
      _activePelangganId = session.activePelangganId;
    }
    return session;
  }

  @override
  Future<DashboardSummaryDto> getDashboard(int idPelanggan) async {
    final results = await Future.wait<dynamic>(<Future<dynamic>>[
      _request(
        'GET',
        '/pelanggan/dashboard',
        activePelangganId: idPelanggan,
      ),
      getNotifications(idPelanggan),
    ]);

    final payload = results[0] as Map<String, dynamic>;
    final notifs = results[1] as List<NotificationItemDto>;
    final data = _asMap(payload['data']) ?? <String, dynamic>{};
    final kpi = _asMap(data['kpi']) ?? <String, dynamic>{};

    final featuredRaw = _asMapList(data['featured_units']);
    final recentRaw = _asMapList(data['recent_requests']);

    final featuredUnits = featuredRaw.map(_mapUnit).toList();
    final recentContracts = recentRaw
        .map((r) => _mapRequestSummaryToContract(r, fallbackPelId: idPelanggan))
        .toList();

    final cartItems = _cartsByCompany[idPelanggan] ?? const <CartItemDto>[];
    final unreadNotifs = notifs.where((n) => !n.isRead).length;

    return DashboardSummaryDto(
      idPelanggan: idPelanggan,
      unitAktifDisewa: _toInt(kpi['total_perangkat_aktif']),
      kontrakBerjalan: _toInt(kpi['kontrak_aktif_count']),
      totalAjuan: _toInt(kpi['total_permintaan']),
      sisaTagihan: _toInt(kpi['total_sisa_tagihan']),
      tagihanAktifCount: _toInt(kpi['unpaid_count']),
      katalogSiapSewaUnits: _toInt(kpi['total_stok_tersedia']),
      katalogSiapSewaModels: _toInt(kpi['total_jenis_unit']),
      featuredUnits: featuredUnits,
      recentContracts: recentContracts,
      cartCount: cartItems.length,
      unpaidInvoiceCount: _toInt(kpi['unpaid_count']),
      unreadNotifCount: unreadNotifs,
    );
  }

  @override
  Future<PelangganDto> switchPerusahaan(int idPelanggan) async {
    final payload = await _request(
      'POST',
      '/pelanggan/switch-perusahaan',
      body: <String, dynamic>{'id_pelanggan': idPelanggan},
      activePelangganId: idPelanggan,
    );
    final activeMap = _asMap(payload['active_pelanggan']);
    if (activeMap == null) {
      throw const ApiException(
        message: 'Entitas perusahaan tidak ditemukan pada akun Anda.',
        statusCode: 404,
      );
    }

    _activePelangganId = idPelanggan;
    await _persistActivePelangganId(idPelanggan);
    return _mapPelanggan(activeMap, _currentAuthUid ?? '');
  }

  @override
  Future<UserDto> updatePicProfile({
    required String nama,
    required String username,
    required String email,
    required String telepon,
  }) async {
    final currentSession = _cachedSession ?? await getCurrentSession();
    final activeCompany = currentSession.companies
        .where((c) => c.idPelanggan == currentSession.activePelangganId)
        .firstOrNull;

    final cleanNama = nama.trim();
    final cleanUsername = username.trim().replaceAll(RegExp(r'\s+'), '');
    final cleanEmail = email.trim().toLowerCase();
    final cleanPhone = telepon.trim();

    // Preserve active company fields so NestJS `updateProfile` does not null
    // out existing NPWP or office address when editing PIC info only.
    final payload = await _request(
      'PUT',
      '/auth/profile',
      activePelangganId: activeCompany?.idPelanggan ?? _activePelangganId,
      body: <String, dynamic>{
        'nama': cleanNama,
        if (cleanUsername.length >= 3) 'username': cleanUsername,
        'email': cleanEmail,
        if (activeCompany != null) ...<String, dynamic>{
          'id_pelanggan': activeCompany.idPelanggan,
          'nama_perusahaan': activeCompany.namaPerusahaan.isNotEmpty
              ? activeCompany.namaPerusahaan
              : cleanNama,
          if (activeCompany.npwp.isNotEmpty) 'npwp': activeCompany.npwp,
          if (activeCompany.alamat.isNotEmpty)
            'alamat_kantor': activeCompany.alamat,
          'pic_telepon': cleanPhone.isNotEmpty
              ? cleanPhone
              : activeCompany.telepon,
        },
      },
    );

    final refreshed = _parseAuthSession(payload, token: _token!);
    _cachedSession = refreshed;
    return refreshed.user.copyWith(telepon: cleanPhone);
  }

  @override
  Future<PelangganDto> updateCompanyProfile({
    required int idPelanggan,
    required String namaPerusahaan,
    required String npwp,
    required String telepon,
    required String alamat,
    String teleponKantor = '',
  }) async {
    final currentSession = _cachedSession ?? await getCurrentSession();
    final cleanPhone = telepon.trim().isNotEmpty
        ? telepon.trim()
        : teleponKantor.trim();

    final payload = await _request(
      'PUT',
      '/auth/profile',
      activePelangganId: idPelanggan,
      body: <String, dynamic>{
        'nama': currentSession.user.nama.isNotEmpty
            ? currentSession.user.nama
            : namaPerusahaan.trim(),
        if (currentSession.user.username.isNotEmpty)
          'username': currentSession.user.username,
        if (currentSession.user.email.isNotEmpty)
          'email': currentSession.user.email,
        'id_pelanggan': idPelanggan,
        'nama_perusahaan': namaPerusahaan.trim(),
        'npwp': npwp.trim(),
        'pic_telepon': cleanPhone,
        'alamat_kantor': alamat.trim(),
      },
    );

    final refreshed = _parseAuthSession(payload, token: _token!);
    _cachedSession = refreshed;
    final updated = refreshed.companies
        .where((c) => c.idPelanggan == idPelanggan)
        .firstOrNull;
    if (updated != null) {
      return updated.copyWith(teleponKantor: teleponKantor.trim());
    }
    return refreshed.companies.first.copyWith(
      teleponKantor: teleponKantor.trim(),
    );
  }

  @override
  Future<PelangganDto> createCompanyProfile({
    required String namaPerusahaan,
    required String npwp,
    required String picNama,
    required String telepon,
    required String alamat,
    String teleponKantor = '',
  }) async {
    final payload = await _request(
      'POST',
      '/pelanggan/perusahaan',
      body: <String, dynamic>{
        'nama_perusahaan': namaPerusahaan.trim(),
        'npwp': npwp.trim(),
        'pic_nama': picNama.trim(),
        'pic_telepon': telepon.trim().isNotEmpty
            ? telepon.trim()
            : teleponKantor.trim(),
        'alamat_kantor': alamat.trim(),
        if (teleponKantor.trim().isNotEmpty) 'catatan': teleponKantor.trim(),
      },
    );

    final createdMap = _asMap(payload['data']) ?? _asMap(payload['pelanggan']);
    if (createdMap == null) {
      final refreshed = await getCurrentSession();
      _cachedSession = refreshed;
      return refreshed.companies.last;
    }

    final dto = _mapPelanggan(createdMap, _currentAuthUid ?? '');
    _activePelangganId = dto.idPelanggan;
    await _persistActivePelangganId(dto.idPelanggan);
    _cachedSession = null;
    return dto;
  }

  @override
  Future<void> updatePassword({
    required String currentPassword,
    required String newPassword,
    required String newPasswordConfirmation,
  }) async {
    if (newPassword != newPasswordConfirmation) {
      throw const ApiException(
        message: 'Konfirmasi kata sandi baru tidak cocok.',
        statusCode: 422,
      );
    }
    if (newPassword.length < 8) {
      throw const ApiException(
        message: 'Kata sandi baru minimal 8 karakter.',
        statusCode: 422,
      );
    }

    await _request(
      'PUT',
      '/auth/change-password',
      body: <String, dynamic>{
        if (currentPassword.isNotEmpty) 'current_password': currentPassword,
        'password': newPassword,
      },
    );
  }

  @override
  Future<void> deleteAccount({required String password}) async {
    await _request(
      'DELETE',
      '/auth/delete-account',
      body: <String, dynamic>{'password': password},
    );
    await logout();
  }

  // ==================== CATALOG & CART ====================

  @override
  Future<List<UnitDto>> getUnits({
    String? search,
    String? kategori,
    bool? inStockOnly,
    String? sortBy,
  }) async {
    final mappedSort = switch (sortBy) {
      'price_asc' || 'price-asc' => 'price-asc',
      'price_desc' || 'price-desc' => 'price-desc',
      'stock_desc' || 'stock-desc' => 'stock-desc',
      'name_asc' || 'name-asc' => 'name-asc',
      _ => 'default',
    };

    final payload = await _request(
      'GET',
      '/pelanggan/katalog',
      query: <String, dynamic>{
        'per_page': 100,
        'page': 1,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        if (kategori != null &&
            kategori.trim().isNotEmpty &&
            kategori.toLowerCase() != 'semua')
          'kategori': kategori.trim(),
        if (inStockOnly == true) 'status': 'Tersedia',
        if (mappedSort != 'default') 'sort': mappedSort,
      },
    );

    final data = _asMap(payload['data']) ?? <String, dynamic>{};
    final paginated = _asMap(data['units']);
    final rows = paginated != null
        ? _asMapList(paginated['data'])
        : _asMapList(data['units']);

    return rows.map(_mapUnit).toList();
  }

  @override
  Future<List<CartItemDto>> getCart(int idPelanggan) async {
    final current = _cartsByCompany[idPelanggan] ?? const <CartItemDto>[];
    if (current.isEmpty) return const <CartItemDto>[];
    try {
      final liveUnits = await getUnits();
      final byId = <int, UnitDto>{for (final u in liveUnits) u.idUnit: u};
      final refreshed = current
          .where((c) => byId.containsKey(c.unit.idUnit))
          .map((c) => c.copyWith(unit: byId[c.unit.idUnit]!))
          .toList();
      _cartsByCompany[idPelanggan] = refreshed;
      return List<CartItemDto>.unmodifiable(refreshed);
    } catch (_) {
      return List<CartItemDto>.unmodifiable(current);
    }
  }

  @override
  Future<List<CartItemDto>> addToCart({
    required int idPelanggan,
    required int idUnit,
    int qty = 1,
  }) async {
    final units = await getUnits();
    final unit = units.where((u) => u.idUnit == idUnit).firstOrNull;
    if (unit == null) {
      throw const ApiException(
        message: 'Unit tidak ditemukan di katalog.',
        statusCode: 404,
      );
    }
    if (unit.stokTersedia <= 0) {
      throw const ApiException(
        message: 'Stok unit sedang kosong.',
        statusCode: 422,
      );
    }

    final list = List<CartItemDto>.from(_cartsByCompany[idPelanggan] ?? const []);
    final idx = list.indexWhere((c) => c.unit.idUnit == idUnit);
    if (idx >= 0) {
      final nextQty = (list[idx].qty + qty).clamp(1, unit.stokTersedia);
      list[idx] = list[idx].copyWith(unit: unit, qty: nextQty);
    } else {
      list.add(CartItemDto(unit: unit, qty: qty.clamp(1, unit.stokTersedia)));
    }
    _cartsByCompany[idPelanggan] = list;
    return List<CartItemDto>.unmodifiable(list);
  }

  @override
  Future<List<CartItemDto>> updateCartItemQty({
    required int idPelanggan,
    required int idUnit,
    required int qty,
  }) async {
    final list = List<CartItemDto>.from(_cartsByCompany[idPelanggan] ?? const []);
    final idx = list.indexWhere((c) => c.unit.idUnit == idUnit);
    if (idx < 0) return List<CartItemDto>.unmodifiable(list);
    if (qty <= 0) {
      list.removeAt(idx);
    } else {
      list[idx] = list[idx].copyWith(
        qty: qty.clamp(1, max(1, list[idx].unit.stokTersedia)),
      );
    }
    _cartsByCompany[idPelanggan] = list;
    return List<CartItemDto>.unmodifiable(list);
  }

  @override
  Future<List<CartItemDto>> removeCartItem({
    required int idPelanggan,
    required int idUnit,
  }) async {
    final list = List<CartItemDto>.from(_cartsByCompany[idPelanggan] ?? const []);
    list.removeWhere((c) => c.unit.idUnit == idUnit);
    _cartsByCompany[idPelanggan] = list;
    return List<CartItemDto>.unmodifiable(list);
  }

  @override
  Future<void> clearCart(int idPelanggan) async {
    _cartsByCompany[idPelanggan] = <CartItemDto>[];
  }

  @override
  Future<KontrakSewaDto> submitRentalRequest({
    required int idPelanggan,
    required String jenisTransaksi,
    required int durasiBulan,
    required String skemaBayar,
    required String lokasiSite,
    String catatanTeknis = '',
    List<CartItemDto>? items,
  }) async {
    final cartItems = (items != null && items.isNotEmpty)
        ? items
        : (_cartsByCompany[idPelanggan] ?? const <CartItemDto>[]);

    if (cartItems.isEmpty) {
      throw const ApiException(
        message: 'Keranjang sewa kosong. Pilih minimal 1 perangkat terlebih dahulu.',
        statusCode: 422,
      );
    }

    final isBuy = jenisTransaksi.toLowerCase() == 'beli' ||
        jenisTransaksi.toLowerCase().contains('jual');
    final tipeTransaksi = isBuy ? 'Jual Lepas' : 'Sewa';
    final normalizedDuration = isBuy ? 1 : durasiBulan.clamp(6, 60);
    final normalizedScheme = _normalizePaymentScheme(skemaBayar, isBuy: isBuy);

    final payload = await _request(
      'POST',
      '/pelanggan/permintaan',
      activePelangganId: idPelanggan,
      body: <String, dynamic>{
        'id_pelanggan': idPelanggan,
        'tipe_transaksi': tipeTransaksi,
        'durasi_sewa_bulan': normalizedDuration,
        'skema_pembayaran': normalizedScheme,
        'lokasi_site': lokasiSite.trim(),
        if (catatanTeknis.trim().isNotEmpty)
          'catatan_pelanggan': catatanTeknis.trim(),
        'items': cartItems
            .map(
              (c) => <String, dynamic>{
                'id_unit': c.unit.idUnit,
                'jumlah': c.qty,
              },
            )
            .toList(),
      },
    );

    _cartsByCompany[idPelanggan] = <CartItemDto>[];

    final reqMap = _asMap(payload['data']);
    final idRequest = _toInt(reqMap?['id_request']);
    if (idRequest > 0) {
      try {
        return await getContractDetail(idRequest);
      } catch (_) {
        // Fallback to direct serialization if immediate detail fetch fails.
      }
    }
    return _mapRequestSummaryToContract(
      reqMap ?? <String, dynamic>{},
      fallbackPelId: idPelanggan,
    );
  }

  // ==================== INSTALLMENTS & PAYMENTS ====================

  @override
  Future<List<PembayaranInvoiceDto>> getInstallments(
    int idPelanggan, {
    InvoiceStatus? status,
    String? search,
  }) async {
    final payload = await _request(
      'GET',
      '/pelanggan/angsuran',
      activePelangganId: idPelanggan,
      query: <String, dynamic>{
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
    );

    final data = _asMap(payload['data']) ?? <String, dynamic>{};
    final rows = _asMapList(data['invoices']);
    var list = rows
        .map((r) => _mapInvoice(r, fallbackPelId: idPelanggan))
        .toList();

    if (status != null) {
      list = list.where((i) => i.status == status).toList();
    }
    return list;
  }

  @override
  Future<PembayaranInvoiceDto> submitPaymentConfirmation({
    required int idInvoice,
    required DateTime tanggalTransfer,
    required int nominalTransfer,
    required String namaPengirim,
    required String bankPengirim,
    required String kodeTransfer,
    String? buktiTransferPath,
    Uint8List? buktiTransferBytes,
    String? buktiTransferFileName,
  }) async {
    final isoDate =
        '${tanggalTransfer.year.toString().padLeft(4, '0')}-'
        '${tanggalTransfer.month.toString().padLeft(2, '0')}-'
        '${tanggalTransfer.day.toString().padLeft(2, '0')}';

    await _multipartPost(
      '/pelanggan/angsuran/$idInvoice/bayar',
      fields: <String, String>{
        'tanggal_bayar': isoDate,
        'nominal_diterima': nominalTransfer.toString(),
        'nama_pengirim': namaPengirim.trim(),
        'bank_pengirim': bankPengirim.trim(),
        'referensi_transfer': kodeTransfer.trim(),
      },
      fileField: (buktiTransferBytes != null && buktiTransferBytes.isNotEmpty)
          ? 'file_bukti_transfer'
          : null,
      fileBytes: buktiTransferBytes,
      fileName: buktiTransferFileName ?? buktiTransferPath ?? 'bukti_transfer.jpg',
    );

    final activePelId = _activePelangganId ?? 0;
    final refreshed = await getInstallments(activePelId);
    final match = refreshed.where((i) => i.idInvoice == idInvoice).firstOrNull;
    if (match != null) return match;

    return PembayaranInvoiceDto(
      idInvoice: idInvoice,
      idKontrak: 0,
      idRequest: 0,
      idPelanggan: activePelId,
      nomorInvoice: 'INV-$idInvoice',
      nomorKontrak: '-',
      terminKe: 1,
      periodeLabel: 'Tagihan',
      jatuhTempo: tanggalTransfer,
      nominalTagihan: nominalTransfer,
      potonganSlaNominal: 0,
      potonganSlaPersen: 0,
      status: InvoiceStatus.verifikasi,
      detailPembayaran: PembayaranDetailDto(
        idDetail: 0,
        idInvoice: idInvoice,
        kodeTransfer: kodeTransfer,
        tanggalTransfer: tanggalTransfer,
        nominalTransfer: nominalTransfer,
        namaPengirim: namaPengirim,
        bankPengirim: bankPengirim,
        buktiTransferPath: buktiTransferFileName ?? buktiTransferPath,
      ),
    );
  }

  // ==================== CONTRACTS, OFFERS, ADDENDA & DOCUMENTS ====================

  @override
  Future<List<KontrakSewaDto>> getContracts(
    int idPelanggan, {
    ContractStatus? status,
  }) async {
    final payload = await _request(
      'GET',
      '/pelanggan/riwayat',
      activePelangganId: idPelanggan,
    );

    final data = _asMap(payload['data']) ?? <String, dynamic>{};
    final requests = _asMapList(data['requests']);
    var list = requests
        .map((r) => _mapRequestSummaryToContract(r, fallbackPelId: idPelanggan))
        .toList();

    if (status != null) {
      list = list.where((c) => c.status == status).toList();
    }
    return list;
  }

  @override
  Future<KontrakSewaDto> getContractDetail(int idRequest) async {
    final payload = await _request('GET', '/pelanggan/permintaan/$idRequest');
    final data = _asMap(payload['data']) ?? <String, dynamic>{};
    final req = _asMap(data['request']);
    if (req == null) {
      throw const ApiException(
        message: 'Detail kontrak / pengajuan tidak ditemukan.',
        statusCode: 404,
      );
    }

    final addenda = _asMapList(data['addenda']).map(_mapAddendum).toList();
    final docRows = _asMapList(req['dokumen']);
    final logs = _asMapList(req['activity_logs']).map(_mapActivityLog).toList();
    final slaFinancial = _asMap(data['contract_sla_financial']);

    return _mapRequestSummaryToContract(
      req,
      fallbackPelId: _toInt(req['id_pelanggan'], fallback: _activePelangganId ?? 0),
      addendums: addenda,
      docRows: docRows,
      activityLogs: logs,
      slaFinancial: slaFinancial,
    );
  }

  @override
  Future<KontrakSewaDto> approveOffer(int idRequest) async {
    await _request('POST', '/pelanggan/permintaan/$idRequest/setujui-penawaran');
    return getContractDetail(idRequest);
  }

  @override
  Future<KontrakSewaDto> extendContract({
    required int idRequest,
    required int tambahanBulan,
    String catatan = '',
  }) async {
    await _request(
      'POST',
      '/pelanggan/permintaan/$idRequest/perpanjang',
      body: <String, dynamic>{
        'durasi_tambahan': tambahanBulan.clamp(6, 60),
        'catatan_perpanjangan': catatan.trim(),
      },
    );
    return getContractDetail(idRequest);
  }

  @override
  Future<KontrakSewaDto> requestAddendum({
    required int idRequest,
    required String judul,
    required String deskripsi,
  }) async {
    await _request(
      'POST',
      '/pelanggan/permintaan/$idRequest/ajukan-addendum',
      body: <String, dynamic>{
        'judul_addendum': judul.trim(),
        'catatan': deskripsi.trim(),
        'durasi_bulan': 12,
        'total_unit': 0,
      },
    );
    return getContractDetail(idRequest);
  }

  @override
  Future<KontrakSewaDto> uploadContractDocument({
    required int idRequest,
    required String fileName,
    required String filePath,
    required int fileSizeBytes,
    Uint8List? fileBytes,
  }) async {
    await _multipartPost(
      '/pelanggan/permintaan/$idRequest/dokumen',
      fields: <String, String>{
        'nama_file_asli': fileName,
        'keterangan': 'Ukuran $fileSizeBytes bytes',
      },
      fileField: (fileBytes != null && fileBytes.isNotEmpty)
          ? 'file_dokumen'
          : null,
      fileBytes: fileBytes,
      fileName: fileName,
    );
    return getContractDetail(idRequest);
  }

  @override
  Future<KontrakSewaDto> removeContractDocument(int idRequest) async {
    await _request('DELETE', '/pelanggan/permintaan/$idRequest/dokumen');
    final detail = await getContractDetail(idRequest);
    return detail.copyWith(clearUploadedDocument: true);
  }

  // ==================== SLA POLICIES, TICKETS & PERFORMANCE RATING ====================

  @override
  Future<List<SlaPolicyDto>> getSlaPolicies() async {
    final payload = await _request('GET', '/pelanggan/riwayat');
    final data = _asMap(payload['data']) ?? <String, dynamic>{};
    final sla = _asMap(data['sla']) ?? <String, dynamic>{};
    final rows = _asMapList(sla['policies']);

    return rows.map<SlaPolicyDto>((row) {
      final prio = SlaPriority.fromString((row['prioritas'] ?? '').toString());
      final responMenit = _toInt(row['target_respon_menit'], fallback: 60);
      final selesaiJam = _toInt(row['target_selesai_jam'], fallback: 24);
      final responLabel = responMenit < 60
          ? '≤ $responMenit Menit'
          : '≤ ${(responMenit / 60).round()} Jam';
      final penalti = switch (prio) {
        SlaPriority.kritis => 10.0,
        SlaPriority.tinggi => 5.0,
        SlaPriority.normal => 3.0,
        SlaPriority.rendah => 2.0,
      };
      return SlaPolicyDto(
        idPolicy: _toInt(row['id_policy']),
        prioritas: prio,
        judul: (row['label_layanan'] ?? prio.label).toString(),
        deskripsi: (row['deskripsi'] ?? '').toString(),
        targetResponJam: max(1, (responMenit / 60).ceil()),
        targetSelesaiJam: max(1, selesaiJam),
        penaltiPersen: penalti,
        targetResponLabel: responLabel,
        targetSelesaiLabel: '≤ ${selesaiJam}j',
      );
    }).toList();
  }

  @override
  Future<List<SlaTicketDto>> getSlaTickets(int idPelanggan) async {
    final payload = await _request(
      'GET',
      '/pelanggan/riwayat',
      activePelangganId: idPelanggan,
    );
    final data = _asMap(payload['data']) ?? <String, dynamic>{};
    final sla = _asMap(data['sla']) ?? <String, dynamic>{};
    final rows = _asMapList(sla['tickets']);
    return rows.map(_mapSlaTicket).toList();
  }

  @override
  Future<SlaTicketDto> createSlaTicket({
    required int idPelanggan,
    required int idRequest,
    required SlaPriority prioritas,
    required String kategoriGangguan,
    required String kodeUnit,
    required String namaUnit,
    required int jumlahUnit,
    required String lokasiSite,
    required String ringkasanKendala,
    required String kronologi,
    required bool klaimTukarUnit,
    String? buktiLampiranNama,
    String? buktiLampiranPath,
    Uint8List? buktiLampiranBytes,
  }) async {
    final detail = await getContractDetail(idRequest);
    if (!detail.canClaimSla || detail.idKontrak == null) {
      throw const ApiException(
        message: 'Klaim SLA hanya tersedia untuk kontrak sewa berstatus Aktif.',
        statusCode: 422,
      );
    }

    final matchedItem = detail.items
        .where((it) => it.kodeUnit == kodeUnit || it.namaUnit == namaUnit)
        .firstOrNull;

    final fullDesc = (buktiLampiranNama != null && buktiLampiranNama.trim().isNotEmpty)
        ? '${kronologi.trim()}\n\n[Lampiran: ${buktiLampiranNama.trim()}]'
        : kronologi.trim();

    final payload = await _request(
      'POST',
      '/pelanggan/sla',
      activePelangganId: idPelanggan,
      body: <String, dynamic>{
        'id_kontrak': detail.idKontrak,
        if (matchedItem != null && matchedItem.idUnit > 0)
          'id_unit': matchedItem.idUnit,
        'kategori_gangguan': kategoriGangguan.trim(),
        'judul': ringkasanKendala.trim(),
        'deskripsi': fullDesc,
        'lokasi_site': lokasiSite.trim(),
        'jumlah_unit_terdampak': max(1, jumlahUnit),
        'butuh_tukar_unit': klaimTukarUnit,
      },
    );

    final created = _asMap(payload['data']);
    if (created != null) {
      return _mapSlaTicket(created);
    }

    final all = await getSlaTickets(idPelanggan);
    return all.first;
  }

  @override
  Future<SlaTicketDto> confirmSlaTicket({
    required int idTicket,
    required int rating,
    String ulasan = '',
  }) async {
    final payload = await _request(
      'POST',
      '/pelanggan/sla/$idTicket/konfirmasi',
      body: <String, dynamic>{
        'rating_klien': rating.clamp(1, 5),
        'ulasan_klien': ulasan.trim(),
      },
    );

    final updated = _asMap(payload['data']);
    if (updated != null) {
      return _mapSlaTicket(updated);
    }

    final all = await getSlaTickets(_activePelangganId ?? 0);
    return all.firstWhere((t) => t.idTicket == idTicket);
  }

  @override
  Future<CompanyRatingDto?> getCompanyPerformanceRating(int idPelanggan) async {
    if (_companyRatingsCache.containsKey(idPelanggan)) {
      return _companyRatingsCache[idPelanggan];
    }

    try {
      final payload = await _request(
        'GET',
        '/pelanggan/riwayat',
        activePelangganId: idPelanggan,
      );
      final data = _asMap(payload['data']) ?? <String, dynamic>{};
      final sla = _asMap(data['sla']) ?? <String, dynamic>{};
      final activeContracts = _asMapList(sla['active_contracts']);

      for (final c in activeContracts) {
        if (c['sla_evaluasi_klien_at'] != null) {
          final slaVal = _toDouble(c['sla_persen_manual'], fallback: 100.0);
          final rating = slaVal >= 100
              ? 5
              : slaVal >= 98
                  ? 4
                  : slaVal >= 97
                      ? 3
                      : slaVal >= 95
                          ? 2
                          : 1;
          final dto = CompanyRatingDto(
            idPelanggan: idPelanggan,
            rating: rating,
            ulasan: (c['sla_evaluasi_klien_catatan'] ?? '').toString(),
            updatedAt: _parseDate(c['sla_evaluasi_klien_at']),
          );
          _companyRatingsCache[idPelanggan] = dto;
          return dto;
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<CompanyRatingDto> submitCompanyPerformanceRating({
    required int idPelanggan,
    required int rating,
    String ulasan = '',
  }) async {
    final safeRating = rating.clamp(1, 5);
    final tierKey = switch (safeRating) {
      5 => '100.0',
      4 => '98.5',
      3 => '97.6',
      2 => '95.0',
      _ => '90.0',
    };

    final payload = await _request(
      'GET',
      '/pelanggan/riwayat',
      activePelangganId: idPelanggan,
    );
    final data = _asMap(payload['data']) ?? <String, dynamic>{};
    final sla = _asMap(data['sla']) ?? <String, dynamic>{};
    final activeContracts = _asMapList(sla['active_contracts']);

    if (activeContracts.isNotEmpty) {
      final idKontrak = _toInt(activeContracts.first['id_kontrak']);
      if (idKontrak > 0) {
        await _request(
          'POST',
          '/pelanggan/sla/kontrak/$idKontrak/evaluasi',
          activePelangganId: idPelanggan,
          body: <String, dynamic>{
            'tingkat_kinerja': tierKey,
            'catatan_evaluasi': ulasan.trim().isEmpty
                ? 'Rating kinerja layanan $safeRating/5 dari Portal Mobile'
                : ulasan.trim(),
          },
        );
      }
    }

    final saved = CompanyRatingDto(
      idPelanggan: idPelanggan,
      rating: safeRating,
      ulasan: ulasan.trim(),
      updatedAt: DateTime.now(),
    );
    _companyRatingsCache[idPelanggan] = saved;
    return saved;
  }

  // ==================== NOTIFICATIONS & OFFICIAL BANKS ====================

  @override
  Future<List<NotificationItemDto>> getNotifications(int idPelanggan) async {
    try {
      final payload = await _request(
        'GET',
        '/pelanggan/navbar-summary',
        activePelangganId: idPelanggan,
      );
      final data = _asMap(payload['data']) ?? <String, dynamic>{};
      final notifs = <NotificationItemDto>[];

      for (final pn in _asMapList(data['penawaranNotifs'])) {
        final idPen = _toInt(pn['id_penawaran']);
        final idReq = _toInt(pn['id_request']);
        final notifId = 100000 + idPen;
        final summary = (pn['client_notif_summary'] ?? '').toString().trim();
        final statusLelang = (pn['status_lelang'] ?? 'Menunggu').toString();
        final unread = pn['client_notif_unread'] == true &&
            !_locallyReadNotifIds.contains(notifId);

        notifs.add(
          NotificationItemDto(
            id: notifId,
            idPelanggan: idPelanggan,
            type: NotificationType.penawaran,
            title: 'Pembaruan Penawaran ${pn['nomor_penawaran'] ?? ''}'.trim(),
            body: summary.isNotEmpty
                ? summary
                : 'Status penawaran saat ini: $statusLelang.',
            createdAt: _parseDate(pn['client_notif_at'] ?? pn['updated_at']),
            targetRoute: '/contracts/$idReq',
            ctaLabel: 'Lihat Detail',
            isRead: !unread,
            contractId: idReq > 0 ? idReq : null,
          ),
        );
      }

      for (final inv in _asMapList(data['unpaidInvoices'])) {
        final mapped = _mapInvoice(inv, fallbackPelId: idPelanggan);
        final notifId = 200000 + mapped.idInvoice;
        notifs.add(
          NotificationItemDto(
            id: notifId,
            idPelanggan: idPelanggan,
            type: NotificationType.tagihan,
            title: 'Tagihan ${mapped.nomorInvoice}',
            body:
                '${mapped.periodeLabel} • Total Rp ${mapped.totalKewajiban} menunggu konfirmasi pembayaran.',
            createdAt: mapped.jatuhTempo,
            targetRoute:
                '/installments?status=unpaid&payInvoiceId=${mapped.idInvoice}',
            ctaLabel: 'Bayar Sekarang',
            isRead: _locallyReadNotifIds.contains(notifId),
            invoiceId: mapped.idInvoice,
            contractId: mapped.idRequest > 0 ? mapped.idRequest : null,
          ),
        );
      }

      for (final ticket in _asMapList(data['activeSlaTickets'])) {
        final mapped = _mapSlaTicket(ticket);
        final notifId = 300000 + mapped.idTicket;
        notifs.add(
          NotificationItemDto(
            id: notifId,
            idPelanggan: idPelanggan,
            type: NotificationType.sla,
            title: 'Progres ${mapped.kodeTicket}',
            body: '${mapped.ringkasanKendala} — Status: ${mapped.status.label}.',
            createdAt: mapped.createdAt,
            targetRoute: '/history?section=sla',
            ctaLabel: 'Pantau SLA',
            isRead: mapped.status == SlaTicketStatus.selesai ||
                _locallyReadNotifIds.contains(notifId),
            contractId: mapped.idRequest > 0 ? mapped.idRequest : null,
          ),
        );
      }

      notifs.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return notifs;
    } catch (_) {
      return const <NotificationItemDto>[];
    }
  }

  @override
  Future<void> markNotificationRead(int idNotification) async {
    _locallyReadNotifIds.add(idNotification);
  }

  @override
  Future<void> markAllNotificationsRead(int idPelanggan) async {
    final items = await getNotifications(idPelanggan);
    for (final n in items) {
      _locallyReadNotifIds.add(n.id);
    }
  }

  @override
  List<BankAccountDto> getOfficialBankAccounts() => _officialBankAccounts;

  // ==================== MAPPERS & HELPERS ====================

  AuthSessionDto _parseAuthSession(
    Map<String, dynamic> payload, {
    required String token,
  }) {
    final userMap = _asMap(payload['user']) ?? <String, dynamic>{};
    final rawUid = (userMap['id'] ?? userMap['id_user'] ?? '').toString();
    _currentAuthUid = rawUid.isNotEmpty ? rawUid : _currentAuthUid;

    final companiesRaw = _asMapList(payload['daftar_perusahaan']);
    final activeMap = _asMap(payload['active_pelanggan']);
    final companies = companiesRaw
        .map((c) => _mapPelanggan(c, rawUid))
        .toList();

    final activeId = _toInt(
      activeMap?['id_pelanggan'],
      fallback: companies.isNotEmpty ? companies.first.idPelanggan : 0,
    );
    final activeCompany = companies
        .where((c) => c.idPelanggan == activeId)
        .firstOrNull;

    final user = UserDto(
      idUser: _uuidToIntId(rawUid),
      nama: (userMap['nama'] ?? userMap['displayName'] ?? '').toString().trim(),
      username: (userMap['username'] ?? '').toString().trim(),
      email: (userMap['email'] ?? '').toString().trim(),
      role: (payload['role'] ?? userMap['role'] ?? 'pelanggan').toString(),
      telepon: activeCompany?.telepon ?? '',
      isEmailVerified: true,
    );

    return AuthSessionDto(
      token: token,
      user: user,
      companies: companies,
      activePelangganId: activeId,
    );
  }

  PelangganDto _mapPelanggan(Map<String, dynamic> row, String authUid) {
    final rawPhone = (row['pic_telepon'] ?? '').toString().trim();
    final cleanPhone = rawPhone == '-' ? '' : rawPhone;
    final rawNpwp = (row['npwp'] ?? '').toString().trim();
    final rawAlamat = (row['alamat_kantor'] ?? '').toString().trim();

    return PelangganDto(
      idPelanggan: _toInt(row['id_pelanggan']),
      idUser: _uuidToIntId(authUid),
      namaPerusahaan: (row['nama_perusahaan'] ?? '').toString().trim(),
      npwp: rawNpwp,
      picNama: (row['pic_nama'] ?? '').toString().trim(),
      telepon: cleanPhone,
      alamat: rawAlamat,
      teleponKantor: (row['catatan'] ?? '').toString().trim(),
      isNpwpValid: rawNpwp.isNotEmpty,
    );
  }

  UnitDto _mapUnit(Map<String, dynamic> row) {
    final rawImage = (row['gambar_url'] ?? row['gambar'])?.toString();
    return UnitDto(
      idUnit: _toInt(row['id_unit']),
      kodeUnit: (row['kode_unit'] ?? '').toString(),
      namaUnit: (row['nama_unit'] ?? '').toString(),
      kategori: (row['kategori'] ?? 'Radio HT').toString(),
      merk: (row['merk'] ?? 'Motorola').toString(),
      hargaSewaBulanan: _toInt(row['harga_sewa']),
      hargaBeli: _toInt(row['harga_jual']),
      stokTersedia: _toInt(row['stok']),
      frekuensi: (row['info_tambahan'] ?? 'UHF / VHF Enterprise').toString(),
      spesifikasi: (row['info_tambahan'] ??
              '${row['merk'] ?? 'TERA'} • ${row['tipe_unit'] ?? 'Sewa'}')
          .toString(),
      deskripsi: (row['deskripsi'] ??
              'Perangkat komunikasi profesional siap deploy dengan garansi SLA PT Utama Telekomindo.')
          .toString(),
      imageUrl: ApiConfig.resolveUnitImageUrl(rawImage),
      isTerkalibrasi: true,
    );
  }

  RentalRequestItemDto _mapRequestItem(Map<String, dynamic> row) {
    final unitMap = _asMap(row['unit']);
    return RentalRequestItemDto(
      idItem: _toInt(row['id_item']),
      idRequest: _toInt(row['id_request']),
      idUnit: _toInt(row['id_unit']),
      kodeUnit: (row['kode_unit_snapshot'] ?? unitMap?['kode_unit'] ?? '')
          .toString(),
      namaUnit: (row['nama_unit_snapshot'] ?? unitMap?['nama_unit'] ?? '')
          .toString(),
      kategori: (unitMap?['kategori'] ?? row['catatan'] ?? 'Perangkat')
          .toString(),
      qty: _toInt(row['jumlah'], fallback: 1),
      hargaSatuanBulanan: _toInt(row['harga_sewa_snapshot']),
    );
  }

  KontrakAddendumDto _mapAddendum(Map<String, dynamic> row) {
    return KontrakAddendumDto(
      idAddendum: _toInt(row['id_addendum']),
      idKontrak: _toInt(row['id_kontrak']),
      nomorAddendum: (row['nomor_addendum'] ?? '').toString(),
      judul: (row['judul_addendum'] ?? '').toString(),
      deskripsi: (row['catatan'] ?? '').toString(),
      status: (row['status_addendum'] ?? 'Menunggu Review').toString(),
      selisihBiayaBulanan: _toInt(row['tambahan_bulanan']),
      createdAt: _parseDate(row['created_at']),
      dokumenPdfPath: row['file_dokumen']?.toString(),
    );
  }

  KontrakActivityLogDto _mapActivityLog(Map<String, dynamic> row) {
    return KontrakActivityLogDto(
      idLog: _toInt(row['id_log']),
      judul: (row['aksi'] ?? 'Aktivitas Proyek').toString(),
      deskripsi: (row['deskripsi'] ?? '').toString(),
      tanggal: _parseDate(row['created_at']),
    );
  }

  KontrakSewaDto _mapRequestSummaryToContract(
    Map<String, dynamic> req, {
    required int fallbackPelId,
    List<KontrakAddendumDto> addendums = const <KontrakAddendumDto>[],
    List<Map<String, dynamic>> docRows = const <Map<String, dynamic>>[],
    List<KontrakActivityLogDto> activityLogs = const <KontrakActivityLogDto>[],
    Map<String, dynamic>? slaFinancial,
  }) {
    final kontrak = _asMap(req['kontrak']);
    final penawaranRow = _asMap(req['penawaran']);
    final instalasiRow = _asMap(req['instalasi']);
    final items = _asMapList(req['items']).map(_mapRequestItem).toList();

    final idRequest = _toInt(
      req['id_request'],
      fallback: _toInt(kontrak?['id_request']),
    );
    final idKontrak = kontrak != null ? _toInt(kontrak['id_kontrak']) : null;
    final idPelanggan = _toInt(
      req['id_pelanggan'] ?? kontrak?['id_pelanggan'],
      fallback: fallbackPelId,
    );

    final nomorKontrak = (kontrak?['nomor_kontrak'] ??
            req['nomor_request'] ??
            'REQ/$idRequest')
        .toString();

    final rawTipe = (kontrak?['tipe_transaksi'] ??
            req['tipe_transaksi'] ??
            'Sewa')
        .toString()
        .toLowerCase();
    final jenisTransaksi =
        (rawTipe.contains('jual') || rawTipe.contains('beli')) ? 'beli' : 'sewa';

    final durasiBulan = max(
      1,
      _toInt(
        kontrak?['durasi_bulan'] ?? req['durasi_sewa_bulan'],
        fallback: 12,
      ),
    );

    final status = _deriveContractStatus(
      reqStatus: req['status']?.toString(),
      tahapProses: req['tahap_proses']?.toString(),
      kontrakStatus: kontrak?['status_kontrak']?.toString(),
      statusLelang: penawaranRow?['status_lelang']?.toString(),
      statusInstalasi: instalasiRow?['status_instalasi']?.toString(),
    );

    final baseMonthly = _toInt(
      slaFinancial?['sewa_bulanan_dasar'] ??
          kontrak?['angsuran_bulanan_dasar'],
      fallback: _toInt(
        kontrak?['angsuran_bulanan'],
        fallback: _toInt(
          req['angsuran_bulanan'],
          fallback: _toInt(req['estimasi_nilai_bulanan']),
        ),
      ),
    );
    final effectiveMonthly = _toInt(
      slaFinancial?['sewa_bulanan_efektif'] ?? kontrak?['angsuran_bulanan'],
      fallback: baseMonthly,
    );
    final biayaOtc = _toInt(
      kontrak?['biaya_otc'],
      fallback: _toInt(req['biaya_otc']),
    );
    final slaActual = _toDouble(
      slaFinancial?['sla_persen'] ??
          kontrak?['sla_persen_manual'] ??
          kontrak?['sla_persen_aktual'],
      fallback: 100.0,
    );
    final slaTarget = _toDouble(
      slaFinancial?['sla_target_persen'] ?? kontrak?['sla_target_persen'],
      fallback: 97.0,
    );

    double potonganSlaPersen = _toDouble(slaFinancial?['penalti_persen']);
    if (potonganSlaPersen <= 0) {
      if (baseMonthly > 0 && effectiveMonthly < baseMonthly) {
        potonganSlaPersen =
            ((baseMonthly - effectiveMonthly) / baseMonthly) * 100.0;
      } else if (slaActual < slaTarget) {
        potonganSlaPersen = (100.0 - slaActual).clamp(0.0, 100.0);
      }
    }

    final lokasiSite = (kontrak?['lokasi_site'] ??
            req['lokasi_site'] ??
            instalasiRow?['lokasi_instalasi'] ??
            '-')
        .toString();

    final judulProyek = (kontrak?['judul_proyek'] ??
            (items.isNotEmpty
                ? '${items.first.qty}x ${items.first.namaUnit}'
                : 'Proyek $nomorKontrak'))
        .toString();

    ProyekPenawaranDto? penawaranDto;
    if (penawaranRow != null) {
      penawaranDto = ProyekPenawaranDto(
        idPenawaran: _toInt(penawaranRow['id_penawaran']),
        idRequest: idRequest,
        nomorPenawaran: (penawaranRow['nomor_penawaran'] ?? '').toString(),
        statusPenawaran:
            (penawaranRow['status_lelang'] ?? 'Menunggu').toString(),
        tarifDasarBulanan: baseMonthly,
        diskonVolumePersen: 0.0,
        biayaOtc: biayaOtc,
        updatedAt: _parseDate(
          penawaranRow['updated_at'] ?? penawaranRow['tanggal_penawaran'],
        ),
        dokumenPdfPath: (penawaranRow['file_penawaran_resmi'] ??
                penawaranRow['file_penawaran'])
            ?.toString(),
        catatanAdmin: (penawaranRow['catatan_penawaran'] ?? '').toString(),
      );
    }

    UploadedDocumentDto? uploadedDoc;
    if (docRows.isNotEmpty) {
      final latest = docRows.first;
      uploadedDoc = UploadedDocumentDto(
        fileName: (latest['nama_file_asli'] ?? 'dokumen.pdf').toString(),
        filePath: (latest['path_file'] ?? '').toString(),
        fileSizeBytes: 0,
        uploadedAt: _parseDate(latest['created_at']),
      );
    }

    return KontrakSewaDto(
      idRequest: idRequest,
      idKontrak: idKontrak,
      idPelanggan: idPelanggan,
      nomorKontrak: nomorKontrak,
      judulProyek: judulProyek,
      jenisTransaksi: jenisTransaksi,
      status: status,
      lokasiSite: lokasiSite,
      durasiBulan: durasiBulan,
      skemaBayar: (kontrak?['skema_pembayaran'] ??
              req['skema_pembayaran'] ??
              'Bulanan')
          .toString(),
      tarifDasarBulanan: baseMonthly,
      potonganSlaPersen: potonganSlaPersen,
      biayaOtc: biayaOtc,
      slaCompliancePersen: slaActual,
      tanggalPengajuan:
          _parseDate(req['created_at'] ?? kontrak?['created_at']),
      tanggalMulai: kontrak?['tgl_mulai'] != null
          ? _parseDate(kontrak!['tgl_mulai'])
          : null,
      tanggalSelesai: kontrak?['tgl_selesai'] != null
          ? _parseDate(kontrak!['tgl_selesai'])
          : null,
      dokumenKontrakPath: kontrak?['file_kontrak']?.toString(),
      uploadedDocument: uploadedDoc,
      catatanTeknis: (req['catatan_pelanggan'] ?? kontrak?['catatan'] ?? '')
          .toString(),
      items: items,
      penawaran: penawaranDto,
      addendums: addendums,
      activityLogs: activityLogs,
    );
  }

  PembayaranInvoiceDto _mapInvoice(
    Map<String, dynamic> row, {
    required int fallbackPelId,
  }) {
    final idInvoice = _toInt(row['id_pembayaran']);
    final kontrak = _asMap(row['kontrak_sewa']);
    final req = _asMap(row['rental_request']);

    final details = _asMapList(row['pembayaran_detail'] ?? row['detail_pembayaran']);
    final latestDetail = details.isNotEmpty ? details.last : null;

    PembayaranDetailDto? detailDto;
    if (latestDetail != null) {
      detailDto = PembayaranDetailDto(
        idDetail: _toInt(latestDetail['id_detail']),
        idInvoice: idInvoice,
        kodeTransfer: (latestDetail['referensi_transfer'] ?? '').toString(),
        tanggalTransfer: _parseDate(
          latestDetail['tanggal_bayar'] ?? latestDetail['created_at'],
        ),
        nominalTransfer: _toInt(latestDetail['nominal_diterima']),
        namaPengirim: (latestDetail['nama_pengirim'] ?? '').toString(),
        bankPengirim: (latestDetail['bank_pengirim'] ?? '').toString(),
        buktiTransferPath: latestDetail['file_bukti_transfer']?.toString(),
        catatanVerifikasi: (latestDetail['catatan_admin'] ?? '').toString(),
      );
    }

    final hasPendingVerify = details.any(
      (d) => (d['status_verifikasi'] ?? '')
          .toString()
          .toLowerCase()
          .contains('menunggu verifikasi'),
    );

    final status = _mapInvoiceStatus(
      (row['status_bayar'] ?? '').toString(),
      hasPendingVerify
          ? 'menunggu verifikasi'
          : latestDetail?['status_verifikasi']?.toString(),
    );

    final totalTagihan = _toInt(row['total_tagihan']);
    final nominalDasar = _toInt(row['nominal_dasar'], fallback: totalTagihan);
    final nominalAsli = _toInt(
      row['nominal_dasar_asli'],
      fallback: max(nominalDasar, totalTagihan),
    );
    final potonganNominal = max(0, nominalAsli - nominalDasar);
    final potonganPersen = nominalAsli > 0 && potonganNominal > 0
        ? (potonganNominal / nominalAsli) * 100.0
        : 0.0;

    final periodeLabel = (row['periode_tagihan'] ?? row['tipe'] ?? 'Tagihan')
        .toString();
    final terminMatch = RegExp(r'\d+').firstMatch(periodeLabel);
    final terminKe = terminMatch != null
        ? int.tryParse(terminMatch.group(0) ?? '1') ?? 1
        : 1;

    return PembayaranInvoiceDto(
      idInvoice: idInvoice,
      idKontrak: _toInt(row['id_kontrak']),
      idRequest: _toInt(
        row['id_request'],
        fallback: _toInt(kontrak?['id_request']),
      ),
      idPelanggan: _toInt(
        kontrak?['id_pelanggan'] ?? req?['id_pelanggan'],
        fallback: fallbackPelId,
      ),
      nomorInvoice: (row['nomor_invoice'] ?? 'INV-$idInvoice').toString(),
      nomorKontrak: (kontrak?['nomor_kontrak'] ??
              req?['nomor_request'] ??
              '-')
          .toString(),
      terminKe: terminKe,
      periodeLabel: periodeLabel,
      jatuhTempo: _parseDate(row['tgl_jatuh_tempo'] ?? row['created_at']),
      nominalTagihan: max(totalTagihan + potonganNominal, nominalAsli),
      potonganSlaNominal: potonganNominal,
      potonganSlaPersen: potonganPersen,
      status: status,
      detailPembayaran: detailDto,
    );
  }

  SlaTicketDto _mapSlaTicket(Map<String, dynamic> row) {
    final kontrak = _asMap(row['kontrak']);
    final unit = _asMap(row['unit']);
    final prio = SlaPriority.fromString((row['prioritas'] ?? 'Normal').toString());
    final status = _mapSlaStatus((row['status'] ?? 'Terbuka').toString());

    final responStatus = (row['sla_respon_status'] ?? '').toString().toLowerCase();
    final selesaiStatus = (row['sla_selesai_status'] ?? '').toString().toLowerCase();
    final violated = row['is_breached'] == true ||
        responStatus.contains('terlewat') ||
        responStatus.contains('langgar') ||
        selesaiStatus.contains('terlewat') ||
        selesaiStatus.contains('langgar');

    final penalti = !violated
        ? 0.0
        : switch (prio) {
            SlaPriority.kritis => 10.0,
            SlaPriority.tinggi => 5.0,
            SlaPriority.normal => 3.0,
            SlaPriority.rendah => 2.0,
          };

    return SlaTicketDto(
      idTicket: _toInt(row['id_sla']),
      kodeTicket: (row['nomor_tiket'] ?? '').toString(),
      idKontrak: _toInt(row['id_kontrak']),
      idRequest: _toInt(kontrak?['id_request']),
      idPelanggan: _toInt(row['id_pelanggan']),
      nomorKontrak: (kontrak?['nomor_kontrak'] ?? '-').toString(),
      idPolicy: _toInt(row['id_policy']),
      prioritas: prio,
      kategoriGangguan: (row['kategori_gangguan'] ?? '').toString(),
      kodeUnit: (unit?['kode_unit'] ?? 'UNIT-SITE').toString(),
      namaUnit: (unit?['nama_unit'] ?? row['judul'] ?? 'Perangkat Site')
          .toString(),
      jumlahUnit: _toInt(row['jumlah_unit_terdampak'], fallback: 1),
      lokasiSite: (row['lokasi_site'] ?? '-').toString(),
      ringkasanKendala: (row['judul'] ?? '').toString(),
      kronologi: (row['deskripsi'] ?? '').toString(),
      klaimTukarUnit: row['butuh_tukar_unit'] == true,
      status: status,
      isMelanggarSla: violated,
      penaltiPersen: penalti,
      createdAt: _parseDate(row['created_at']),
      progressNote: (row['tindakan_teknisi'] ??
              row['catatan_penyelesaian'] ??
              'Tiket tercatat dan menunggu penanganan teknisi TERA.')
          .toString(),
      rating: row['rating_klien'] != null ? _toInt(row['rating_klien']) : null,
      ulasanPelanggan: row['ulasan_klien']?.toString(),
      resolvedAt: row['selesai_at'] != null
          ? _parseDate(row['selesai_at'])
          : null,
    );
  }

  ContractStatus _deriveContractStatus({
    String? reqStatus,
    String? tahapProses,
    String? kontrakStatus,
    String? statusLelang,
    String? statusInstalasi,
  }) {
    final k = (kontrakStatus ?? '').toLowerCase().trim();
    final r = (reqStatus ?? '').toLowerCase().trim();
    final t = (tahapProses ?? '').toLowerCase().trim();
    final l = (statusLelang ?? '').toLowerCase().trim();
    final ins = (statusInstalasi ?? '').toLowerCase().trim();

    if (k.contains('batal') ||
        r.contains('batal') ||
        r.contains('tolak') ||
        r.contains('kalah') ||
        l.contains('kalah')) {
      return ContractStatus.dibatalkan;
    }
    if (k.contains('selesai') || k.contains('berakhir') || r.contains('selesai')) {
      return ContractStatus.selesai;
    }
    if (k == 'aktif' || r == 'aktif') {
      return ContractStatus.aktif;
    }
    if (ins.contains('proses') ||
        ins.contains('jadwal') ||
        r.contains('instalasi') ||
        t.contains('instalasi')) {
      return ContractStatus.instalasi;
    }
    if (k.isNotEmpty ||
        r.contains('kontrak') ||
        r.contains('menang') ||
        r.contains('setuju') ||
        l.contains('disetujui') ||
        l.contains('menang')) {
      return ContractStatus.kontrak;
    }
    if (r.contains('tawar') ||
        r.contains('tinjau') ||
        t.contains('tawar') ||
        l.contains('dikirim') ||
        l.contains('penawaran')) {
      return ContractStatus.penawaran;
    }
    return ContractStatus.pengajuan;
  }

  InvoiceStatus _mapInvoiceStatus(
    String rawInvoiceStatus,
    String? latestDetailStatus,
  ) {
    final inv = rawInvoiceStatus.toLowerCase().trim();
    final det = (latestDetailStatus ?? '').toLowerCase().trim();

    if (inv == 'lunas' || inv == 'paid') {
      return InvoiceStatus.lunas;
    }
    if (inv.contains('verifikasi') ||
        det.contains('menunggu verifikasi') ||
        det.contains('verifikasi')) {
      return InvoiceStatus.verifikasi;
    }
    return InvoiceStatus.belumLunas;
  }

  SlaTicketStatus _mapSlaStatus(String raw) {
    final s = raw.toLowerCase().trim();
    if (s.contains('selesai') || s.contains('tutup') || s.contains('closed')) {
      return SlaTicketStatus.selesai;
    }
    if (s.contains('konfirmasi')) {
      return SlaTicketStatus.menungguKonfirmasi;
    }
    if (s.contains('proses') || s.contains('tangani') || s.contains('kirim')) {
      return SlaTicketStatus.diproses;
    }
    return SlaTicketStatus.terbuka;
  }

  String _normalizePaymentScheme(String raw, {required bool isBuy}) {
    if (isBuy) {
      return raw.toLowerCase().contains('dp') ? 'DP 50%' : 'Lunas';
    }
    final lower = raw.toLowerCase();
    if (lower.contains('3') || lower.contains('triwulan')) return 'Triwulan';
    if (lower.contains('6') || lower.contains('semester')) return 'Semesteran';
    if (lower.contains('muka') || lower.contains('lunas')) return 'Lunas';
    return 'Bulanan';
  }

  String _deriveUsername(String email, String picName) {
    final localPart = email.split('@').first.replaceAll(RegExp(r'[^a-zA-Z0-9._]'), '');
    if (localPart.length >= 3) return localPart;
    final fromName = picName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    if (fromName.length >= 3) return fromName;
    return 'klien${1000 + _random.nextInt(9000)}';
  }

  String _normalizePhone(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    if (trimmed.startsWith('+62') || trimmed.startsWith('0')) return trimmed;
    return '+62 $trimmed';
  }

  String _sanitizeFileName(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    return cleaned.isEmpty ? 'file.pdf' : cleaned;
  }

  String _mimeTypeForFileName(String name) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.pdf')) return 'application/pdf';
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.gif')) return 'image/gif';
    return 'image/jpeg';
  }

  Map<String, dynamic>? _asMap(dynamic raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return null;
  }

  List<Map<String, dynamic>> _asMapList(dynamic raw) {
    if (raw is! List) return const <Map<String, dynamic>>[];
    return raw
        .map(_asMap)
        .whereType<Map<String, dynamic>>()
        .toList();
  }

  int _uuidToIntId(String uuid) => uuid.hashCode.abs() & 0x7FFFFFFF;

  int _toInt(dynamic value, {int fallback = 0}) {
    if (value == null) return fallback;
    if (value is int) return value;
    if (value is num) return value.round();
    return num.tryParse(value.toString().trim())?.round() ?? fallback;
  }

  double _toDouble(dynamic value, {double fallback = 0.0}) {
    if (value == null) return fallback;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString().trim()) ?? fallback;
  }

  DateTime _parseDate(dynamic value) {
    if (value is DateTime) return value;
    if (value == null) return DateTime.now();
    return DateTime.tryParse(value.toString()) ?? DateTime.now();
  }
}
