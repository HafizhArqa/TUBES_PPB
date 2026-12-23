import 'dart:math';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/supabase_config.dart';
import 'api_models.dart';
import 'tera_repository.dart';

/// Live Supabase implementation of [TeraRepository] backed by project
/// `FlutterTest101` (`ooijlsvbjttpudvmlult`), sharing the exact Postgres schema,
/// RLS policies, RPCs, storage buckets, and Edge Function used by `TUBES_PPWEB`.
class SupabaseTeraRepository implements TeraRepository {
  SupabaseTeraRepository({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;
  final Random _random = Random();

  int? _activePelangganId;
  final Map<int, List<CartItemDto>> _cartsByCompany = <int, List<CartItemDto>>{};
  final Set<int> _locallyReadNotifIds = <int>{};
  final Map<int, CompanyRatingDto> _companyRatingsCache =
      <int, CompanyRatingDto>{};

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

  @override
  bool get isLiveBackend => true;

  @override
  String? get currentAuthUid => _client.auth.currentUser?.id;

  @override
  int get otpLength => 8;

  @override
  String? get lastDevOtpPreview => null;

  User _requireAuthUser() {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const ApiException(
        message: 'Sesi Anda telah berakhir. Silakan masuk kembali.',
        statusCode: 401,
      );
    }
    return user;
  }

  /// Verifies that the authenticated account is an active `pelanggan` client
  /// (blocks `admin` & suspended accounts via `public.verify_mobile_client_access()`).
  Future<void> _enforceMobileClientAccess() async {
    try {
      final raw = await _client.rpc<dynamic>('verify_mobile_client_access');
      if (raw is Map) {
        final allowed = raw['allowed'] == true;
        if (!allowed) {
          final msg = (raw['message'] ?? '').toString().trim();
          await _client.auth.signOut();
          throw ApiException(
            message: msg.isNotEmpty
                ? msg
                : 'Akses mobile hanya diperuntukkan bagi akun Klien (Pelanggan).',
            statusCode: 403,
          );
        }
      }
    } on ApiException {
      rethrow;
    } on PostgrestException catch (e) {
      await _client.auth.signOut();
      throw ApiException(
        message: _friendlyPostgrestMessage(e),
        statusCode: int.tryParse(e.code ?? ''),
      );
    }
  }

  @override
  Future<AuthSessionDto?> tryRestoreSession() async {
    final session = _client.auth.currentSession;
    if (session == null || _client.auth.currentUser == null) {
      return null;
    }
    try {
      await _enforceMobileClientAccess();
      return await getCurrentSession();
    } catch (_) {
      return null;
    }
  }

  // ==================== AUTH ====================

  @override
  Future<AuthSessionDto> login({
    required String identifier,
    required String password,
    bool rememberMe = true,
  }) async {
    final cleanId = identifier.trim().toLowerCase();
    if (!cleanId.contains('@')) {
      throw const ApiException(
        message: 'Gunakan alamat email yang terdaftar untuk masuk ke portal.',
        statusCode: 422,
      );
    }

    try {
      await _client.auth.signInWithPassword(
        email: cleanId,
        password: password,
      );
      await _enforceMobileClientAccess();
      return await getCurrentSession();
    } on ApiException {
      rethrow;
    } on AuthException catch (e) {
      throw ApiException(
        message: _friendlyAuthMessage(e),
        statusCode: int.tryParse(e.statusCode ?? '') ?? 401,
      );
    } on PostgrestException catch (e) {
      throw ApiException(
        message: _friendlyPostgrestMessage(e),
        statusCode: 500,
      );
    }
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

    final cleanEmail = email.trim().toLowerCase();
    final cleanPic = namaPic.trim();
    final cleanCompany = namaPerusahaan.trim();
    final cleanPhone = _normalizePhone(nomorWa);
    final rawHandle = cleanEmail.split('@').first.replaceAll(
      RegExp(r'[^a-z0-9_.-]'),
      '',
    );
    final username = rawHandle.length >= 3
        ? rawHandle
        : 'klien_${100 + _random.nextInt(900)}';

    try {
      final response = await _client.auth.signUp(
        email: cleanEmail,
        password: password,
        data: <String, dynamic>{
          'nama': cleanPic,
          'full_name': cleanPic,
          'username': username,
          'nama_perusahaan': cleanCompany,
          'nomor_wa': cleanPhone,
        },
      );

      // Supabase returns HTTP 200 with an empty `identities` list (and sends NO email)
      // when `signUp` is called with an email that is already registered.
      final identities = response.user?.identities;
      if (response.session == null &&
          response.user != null &&
          identities != null &&
          identities.isEmpty) {
        throw const ApiException(
          message:
              'Email ini sudah terdaftar dan aktif. Silakan langsung Masuk atau gunakan fitur Lupa Kata Sandi.',
          statusCode: 409,
        );
      }

      // If email confirmation is disabled, Supabase returns an active session immediately.
      if (response.session != null && response.user != null) {
        await _enforceMobileClientAccess();
        await _syncInitialPelangganAfterRegister(
          userId: response.user!.id,
          picName: cleanPic,
          companyName: cleanCompany,
          email: cleanEmail,
          phone: cleanPhone,
        );
        return await getCurrentSession();
      }

      // Otherwise OTP / email verification is required before session becomes active.
      return null;
    } on ApiException {
      rethrow;
    } on AuthException catch (e) {
      throw ApiException(
        message: _friendlyAuthMessage(e),
        statusCode: int.tryParse(e.statusCode ?? '') ?? 422,
      );
    } on PostgrestException catch (e) {
      throw ApiException(
        message: _friendlyPostgrestMessage(e),
        statusCode: 422,
      );
    }
  }

  @override
  Future<AuthSessionDto?> verifyRegisterOtp({
    required String email,
    required String otpCode,
    String? picName,
    String? companyName,
    String? phone,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final cleanToken = otpCode.trim();

    try {
      final response = await _client.auth.verifyOTP(
        type: OtpType.signup,
        email: cleanEmail,
        token: cleanToken,
      );
      final user = response.user ?? _client.auth.currentUser;
      if (user == null) {
        throw const ApiException(
          message: 'Verifikasi OTP gagal. Periksa kembali kode OTP Anda.',
          statusCode: 422,
        );
      }

      await _enforceMobileClientAccess();

      final meta = user.userMetadata ?? const <String, dynamic>{};
      final resolvedPic =
          (picName != null && picName.trim().isNotEmpty)
              ? picName.trim()
              : (meta['nama'] ?? meta['full_name'] ?? '').toString().trim();
      final resolvedCompany =
          (companyName != null && companyName.trim().isNotEmpty)
              ? companyName.trim()
              : (meta['nama_perusahaan'] ?? '').toString().trim();
      final resolvedPhone =
          (phone != null && phone.trim().isNotEmpty)
              ? _normalizePhone(phone)
              : (meta['nomor_wa'] ?? '').toString().trim();

      if (resolvedCompany.isNotEmpty || resolvedPhone.isNotEmpty) {
        await _syncInitialPelangganAfterRegister(
          userId: user.id,
          picName: resolvedPic.isEmpty ? cleanEmail.split('@').first : resolvedPic,
          companyName: resolvedCompany.isEmpty ? resolvedPic : resolvedCompany,
          email: cleanEmail,
          phone: resolvedPhone,
        );
      }

      return await getCurrentSession();
    } on ApiException {
      rethrow;
    } on AuthException catch (e) {
      throw ApiException(
        message: _friendlyAuthMessage(e),
        statusCode: int.tryParse(e.statusCode ?? '') ?? 422,
      );
    }
  }

  @override
  Future<void> resendRegisterOtp({required String email}) async {
    try {
      await _client.auth.resend(
        type: OtpType.signup,
        email: email.trim().toLowerCase(),
      );
    } on AuthException catch (e) {
      throw ApiException(
        message: _friendlyAuthMessage(e),
        statusCode: int.tryParse(e.statusCode ?? '') ?? 422,
      );
    }
  }

  @override
  Future<void> requestPasswordReset({required String identifier}) async {
    final cleanEmail = identifier.trim().toLowerCase();
    if (!cleanEmail.contains('@')) {
      throw const ApiException(
        message: 'Masukkan alamat email perusahaan yang terdaftar.',
        statusCode: 422,
      );
    }
    try {
      await _client.auth.resetPasswordForEmail(cleanEmail);
    } on AuthException catch (e) {
      throw ApiException(
        message: _friendlyAuthMessage(e),
        statusCode: int.tryParse(e.statusCode ?? '') ?? 422,
      );
    }
  }

  @override
  Future<String> verifyResetOtp({
    required String email,
    required String otpCode,
  }) async {
    try {
      final res = await _client.auth.verifyOTP(
        type: OtpType.recovery,
        email: email.trim().toLowerCase(),
        token: otpCode.trim(),
      );
      return res.session?.accessToken ?? otpCode.trim();
    } on AuthException catch (e) {
      throw ApiException(
        message: _friendlyAuthMessage(e),
        statusCode: int.tryParse(e.statusCode ?? '') ?? 422,
      );
    }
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
    try {
      await _client.auth.updateUser(UserAttributes(password: password));
      await _client.auth.signOut();
    } on AuthException catch (e) {
      throw ApiException(
        message: _friendlyAuthMessage(e),
        statusCode: int.tryParse(e.statusCode ?? '') ?? 422,
      );
    }
  }

  @override
  Future<void> logout() async {
    _activePelangganId = null;
    _cartsByCompany.clear();
    _locallyReadNotifIds.clear();
    _companyRatingsCache.clear();
    try {
      await _client.auth.signOut();
    } catch (_) {
      // Ignore network errors on signOut so local state always clears.
    }
  }

  Future<void> _syncInitialPelangganAfterRegister({
    required String userId,
    required String picName,
    required String companyName,
    required String email,
    required String phone,
  }) async {
    final existing = await _client
        .from('pelanggan')
        .select('id_pelanggan')
        .eq('user_id', userId)
        .order('id_pelanggan', ascending: true)
        .limit(1);

    if (existing.isNotEmpty) {
      final idPelanggan = _toInt(existing.first['id_pelanggan']);
      await _client
          .from('pelanggan')
          .update(<String, dynamic>{
            if (companyName.isNotEmpty) 'nama_perusahaan': companyName,
            if (picName.isNotEmpty) 'pic_nama': picName,
            if (phone.isNotEmpty) 'pic_telepon': phone,
            'pic_email': email,
          })
          .eq('id_pelanggan', idPelanggan);
    } else {
      await _client.from('pelanggan').insert(<String, dynamic>{
        'user_id': userId,
        'nama_perusahaan': companyName.isEmpty ? picName : companyName,
        'pic_nama': picName,
        'pic_jabatan': 'PIC Perusahaan',
        'pic_telepon': phone.isEmpty ? '-' : phone,
        'pic_email': email,
        'status_aktif': 'Aktif',
      });
    }
  }

  // ==================== SESSION, PROFILE & MULTI-PT ====================

  @override
  Future<AuthSessionDto> getCurrentSession() async {
    final authUser = _requireAuthUser();
    final token = _client.auth.currentSession?.accessToken ?? '';

    final profileRow = await _client
        .from('profiles')
        .select('id, nama, username, email, role, is_suspended')
        .eq('id', authUser.id)
        .maybeSingle();

    var companyRows = await _client
        .from('pelanggan')
        .select('*')
        .eq('user_id', authUser.id)
        .order('id_pelanggan', ascending: true);

    final meta = authUser.userMetadata ?? const <String, dynamic>{};
    final metaPic =
        (meta['nama'] ?? meta['full_name'] ?? '').toString().trim();
    final metaCompany = (meta['nama_perusahaan'] ?? '').toString().trim();
    final metaPhone = (meta['nomor_wa'] ?? '').toString().trim();

    // Ensure every authenticated client has at least 1 pelanggan row.
    if (companyRows.isEmpty) {
      final fallbackName =
          (profileRow?['nama'] ??
                  (metaPic.isNotEmpty ? metaPic : null) ??
                  authUser.email?.split('@').first ??
                  'Mitra TERA')
              .toString()
              .trim();
      await _client.from('pelanggan').insert(<String, dynamic>{
        'user_id': authUser.id,
        'nama_perusahaan': metaCompany.isNotEmpty ? metaCompany : fallbackName,
        'pic_nama': fallbackName,
        'pic_jabatan': 'PIC Perusahaan',
        'pic_telepon': metaPhone.isNotEmpty ? metaPhone : '-',
        'pic_email': authUser.email,
        'status_aktif': 'Aktif',
      });
      companyRows = await _client
          .from('pelanggan')
          .select('*')
          .eq('user_id', authUser.id)
          .order('id_pelanggan', ascending: true);
    } else if (companyRows.length == 1 &&
        (metaCompany.isNotEmpty || metaPhone.isNotEmpty)) {
      // If the user verified via confirmation link instead of in-app OTP,
      // hydrate placeholder values created by the auth trigger from metadata.
      final row = companyRows.first;
      final currentCompany = (row['nama_perusahaan'] ?? '').toString().trim();
      final currentPic = (row['pic_nama'] ?? '').toString().trim();
      final currentPhone = (row['pic_telepon'] ?? '').toString().trim();
      final needsCompanySync =
          metaCompany.isNotEmpty &&
          metaCompany != currentCompany &&
          (currentCompany.isEmpty || currentCompany == currentPic);
      final needsPhoneSync =
          metaPhone.isNotEmpty &&
          (currentPhone.isEmpty || currentPhone == '-');

      if (needsCompanySync || needsPhoneSync) {
        final idPelanggan = _toInt(row['id_pelanggan']);
        await _client
            .from('pelanggan')
            .update(<String, dynamic>{
              if (needsCompanySync) 'nama_perusahaan': metaCompany,
              if (needsPhoneSync) 'pic_telepon': metaPhone,
            })
            .eq('id_pelanggan', idPelanggan);
        companyRows = await _client
            .from('pelanggan')
            .select('*')
            .eq('user_id', authUser.id)
            .order('id_pelanggan', ascending: true);
      }
    }

    final companies = companyRows
        .map<PelangganDto>((row) => _mapPelanggan(row, authUser.id))
        .toList();

    final firstCompany = companies.isNotEmpty ? companies.first : null;
    if (_activePelangganId == null ||
        !companies.any((c) => c.idPelanggan == _activePelangganId)) {
      _activePelangganId = firstCompany?.idPelanggan ?? 0;
    }

    final activeCompany = companies.firstWhere(
      (c) => c.idPelanggan == _activePelangganId,
      orElse: () => firstCompany!,
    );

    final email = (profileRow?['email'] ?? authUser.email ?? '').toString();
    final nama = (profileRow?['nama'] ?? activeCompany.picNama).toString().trim();
    final username =
        (profileRow?['username'] ?? email.split('@').first).toString();
    final role = (profileRow?['role'] ?? 'pelanggan').toString();

    final userDto = UserDto(
      idUser: _uuidToIntId(authUser.id),
      nama: nama.isEmpty ? 'Mitra TERA' : nama,
      username: username,
      email: email,
      role: role,
      telepon: activeCompany.telepon,
      isEmailVerified: authUser.emailConfirmedAt != null,
    );

    return AuthSessionDto(
      token: token,
      user: userDto,
      companies: companies,
      activePelangganId: activeCompany.idPelanggan,
    );
  }

  @override
  Future<DashboardSummaryDto> getDashboard(int idPelanggan) async {
    final results = await Future.wait<dynamic>(<Future<dynamic>>[
      getContracts(idPelanggan),
      getInstallments(idPelanggan),
      getUnits(),
      getNotifications(idPelanggan),
    ]);

    final contracts = results[0] as List<KontrakSewaDto>;
    final invoices = results[1] as List<PembayaranInvoiceDto>;
    final units = results[2] as List<UnitDto>;
    final notifs = results[3] as List<NotificationItemDto>;

    final activeContracts =
        contracts.where((c) => c.status == ContractStatus.aktif).toList();
    final pendingRequests = contracts
        .where(
          (c) =>
              c.status == ContractStatus.pengajuan ||
              c.status == ContractStatus.penawaran ||
              c.status == ContractStatus.kontrak ||
              c.status == ContractStatus.instalasi,
        )
        .toList();
    final unpaidInvoices =
        invoices.where((i) => i.status == InvoiceStatus.belumLunas).toList();

    final unitAktifDisewa = activeContracts.fold<int>(
      0,
      (sum, c) => sum + c.totalUnitQty,
    );
    final sisaTagihan = unpaidInvoices.fold<int>(
      0,
      (sum, i) => sum + i.totalKewajiban,
    );
    final totalStockUnits = units.fold<int>(
      0,
      (sum, u) => sum + u.stokTersedia,
    );
    final cartItems = _cartsByCompany[idPelanggan] ?? const <CartItemDto>[];
    final unreadNotifs = notifs.where((n) => !n.isRead).length;

    return DashboardSummaryDto(
      idPelanggan: idPelanggan,
      unitAktifDisewa: unitAktifDisewa,
      kontrakBerjalan: activeContracts.length,
      totalAjuan: pendingRequests.length,
      sisaTagihan: sisaTagihan,
      tagihanAktifCount: unpaidInvoices.length,
      katalogSiapSewaUnits: totalStockUnits,
      katalogSiapSewaModels: units.length,
      featuredUnits: units.take(5).toList(),
      recentContracts: contracts.take(4).toList(),
      cartCount: cartItems.length,
      unpaidInvoiceCount: unpaidInvoices.length,
      unreadNotifCount: unreadNotifs,
    );
  }

  @override
  Future<PelangganDto> switchPerusahaan(int idPelanggan) async {
    final authUser = _requireAuthUser();
    final row = await _client
        .from('pelanggan')
        .select('*')
        .eq('id_pelanggan', idPelanggan)
        .eq('user_id', authUser.id)
        .maybeSingle();

    if (row == null) {
      throw const ApiException(
        message: 'Entitas perusahaan tidak ditemukan pada akun Anda.',
        statusCode: 404,
      );
    }

    _activePelangganId = idPelanggan;
    return _mapPelanggan(row, authUser.id);
  }

  @override
  Future<UserDto> updatePicProfile({
    required String nama,
    required String username,
    required String email,
    required String telepon,
  }) async {
    final authUser = _requireAuthUser();
    final cleanNama = nama.trim();
    final cleanUsername = username.trim().toLowerCase();
    final cleanEmail = email.trim().toLowerCase();
    final cleanPhone = telepon.trim();

    try {
      await _client
          .from('profiles')
          .update(<String, dynamic>{
            'nama': cleanNama,
            if (cleanUsername.length >= 3) 'username': cleanUsername,
            'email': cleanEmail,
          })
          .eq('id', authUser.id);

      // Keep active pelanggan PIC columns synchronized too.
      if (_activePelangganId != null && _activePelangganId! > 0) {
        await _client
            .from('pelanggan')
            .update(<String, dynamic>{
              'pic_nama': cleanNama,
              'pic_telepon': cleanPhone.isEmpty ? '-' : cleanPhone,
              'pic_email': cleanEmail,
            })
            .eq('id_pelanggan', _activePelangganId!)
            .eq('user_id', authUser.id);
      }

      if (cleanEmail.isNotEmpty &&
          cleanEmail != (authUser.email ?? '').toLowerCase()) {
        await _client.auth.updateUser(UserAttributes(email: cleanEmail));
      }

      return UserDto(
        idUser: _uuidToIntId(authUser.id),
        nama: cleanNama,
        username: cleanUsername,
        email: cleanEmail,
        role: 'pelanggan',
        telepon: cleanPhone,
        isEmailVerified: authUser.emailConfirmedAt != null,
      );
    } on PostgrestException catch (e) {
      throw ApiException(
        message: _friendlyPostgrestMessage(e),
        statusCode: 422,
      );
    } on AuthException catch (e) {
      throw ApiException(
        message: _friendlyAuthMessage(e),
        statusCode: 422,
      );
    }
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
    final authUser = _requireAuthUser();
    final cleanCompany = namaPerusahaan.trim();
    final cleanNpwp = npwp.trim();
    final cleanPhone = telepon.trim();
    final cleanAlamat = alamat.trim();
    final cleanOfficePhone = teleponKantor.trim();

    await _checkB2bDuplicates(
      namaPerusahaan: cleanCompany,
      npwp: cleanNpwp,
      excludePelangganId: idPelanggan,
    );

    try {
      final updated = await _client
          .from('pelanggan')
          .update(<String, dynamic>{
            'nama_perusahaan': cleanCompany,
            'npwp': cleanNpwp.isEmpty ? null : cleanNpwp,
            'pic_telepon': cleanPhone.isEmpty
                ? (cleanOfficePhone.isEmpty ? '-' : cleanOfficePhone)
                : cleanPhone,
            'alamat_kantor': cleanAlamat.isEmpty ? null : cleanAlamat,
            if (cleanOfficePhone.isNotEmpty) 'catatan': cleanOfficePhone,
          })
          .eq('id_pelanggan', idPelanggan)
          .eq('user_id', authUser.id)
          .select()
          .single();

      return _mapPelanggan(updated, authUser.id);
    } on PostgrestException catch (e) {
      throw ApiException(
        message: _friendlyPostgrestMessage(e),
        statusCode: 422,
      );
    }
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
    final authUser = _requireAuthUser();
    final cleanCompany = namaPerusahaan.trim();
    final cleanNpwp = npwp.trim();
    final cleanPhone = telepon.trim();
    final cleanAlamat = alamat.trim();

    await _checkB2bDuplicates(
      namaPerusahaan: cleanCompany,
      npwp: cleanNpwp,
    );

    try {
      final inserted = await _client
          .from('pelanggan')
          .insert(<String, dynamic>{
            'user_id': authUser.id,
            'nama_perusahaan': cleanCompany,
            'npwp': cleanNpwp.isEmpty ? null : cleanNpwp,
            'pic_nama': picNama.trim(),
            'pic_jabatan': 'PIC Perusahaan',
            'pic_telepon': cleanPhone.isEmpty ? '-' : cleanPhone,
            'pic_email': authUser.email,
            'alamat_kantor': cleanAlamat.isEmpty ? null : cleanAlamat,
            'catatan': teleponKantor.trim().isEmpty ? null : teleponKantor.trim(),
            'status_aktif': 'Aktif',
          })
          .select()
          .single();

      final dto = _mapPelanggan(inserted, authUser.id);
      _activePelangganId = dto.idPelanggan;
      return dto;
    } on PostgrestException catch (e) {
      throw ApiException(
        message: _friendlyPostgrestMessage(e),
        statusCode: 422,
      );
    }
  }

  Future<void> _checkB2bDuplicates({
    required String namaPerusahaan,
    required String npwp,
    int? excludePelangganId,
  }) async {
    try {
      final raw = await _client.rpc<dynamic>(
        'check_b2b_duplicates',
        params: <String, dynamic>{
          'p_nama_perusahaan': namaPerusahaan,
          'p_npwp': npwp,
          'p_exclude_pelanggan_id': excludePelangganId,
        },
      );
      if (raw is Map) {
        if (raw['duplicate_company'] == true) {
          throw const ApiException(
            message: 'Nama perusahaan tersebut sudah terdaftar oleh akun lain.',
            statusCode: 422,
          );
        }
        if (raw['duplicate_npwp'] == true) {
          throw const ApiException(
            message: 'Nomor NPWP tersebut sudah terdaftar oleh perusahaan lain.',
            statusCode: 422,
          );
        }
      }
    } on ApiException {
      rethrow;
    } catch (_) {
      // Do not block saving if duplicate check RPC is temporarily unavailable.
    }
  }

  @override
  Future<void> updatePassword({
    required String currentPassword,
    required String newPassword,
    required String newPasswordConfirmation,
  }) async {
    final authUser = _requireAuthUser();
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

    try {
      // Verify current password first via signInWithPassword.
      if (currentPassword.isNotEmpty && (authUser.email ?? '').isNotEmpty) {
        await _client.auth.signInWithPassword(
          email: authUser.email!,
          password: currentPassword,
        );
      }
      await _client.auth.updateUser(UserAttributes(password: newPassword));
    } on AuthException catch (e) {
      throw ApiException(
        message: _friendlyAuthMessage(e),
        statusCode: int.tryParse(e.statusCode ?? '') ?? 422,
      );
    }
  }

  @override
  Future<void> deleteAccount({required String password}) async {
    _requireAuthUser();
    try {
      final res = await _client.functions.invoke(
        SupabaseConfig.accountAdminFunction,
        body: <String, dynamic>{
          'action': 'delete_own_account',
          'password': password,
        },
      );
      final data = res.data;
      if (res.status >= 400 || (data is Map && data['success'] == false)) {
        final msg = (data is Map ? data['message'] : null)?.toString() ??
            'Gagal menghapus akun.';
        throw ApiException(message: msg, statusCode: res.status);
      }
      await logout();
    } on ApiException {
      rethrow;
    } on FunctionException catch (e) {
      final details = e.details;
      final msg = details is Map && details['message'] != null
          ? details['message'].toString()
          : 'Gagal menghapus akun.';
      throw ApiException(message: msg, statusCode: e.status);
    }
  }

  // ==================== CATALOG & CART ====================

  @override
  Future<List<UnitDto>> getUnits({
    String? search,
    String? kategori,
    bool? inStockOnly,
    String? sortBy,
  }) async {
    try {
      final rows = await _client
          .from('units')
          .select('*')
          .eq('is_internal', false)
          .order('id_unit', ascending: true);

      var list = rows.map<UnitDto>(_mapUnit).toList();

      if (kategori != null &&
          kategori.trim().isNotEmpty &&
          kategori.toLowerCase() != 'semua') {
        final target = kategori.toLowerCase().trim();
        list = list
            .where((u) => u.kategori.toLowerCase().contains(target))
            .toList();
      }
      if (inStockOnly == true) {
        list = list.where((u) => u.stokTersedia > 0).toList();
      }
      if (search != null && search.trim().isNotEmpty) {
        final q = search.trim().toLowerCase();
        list = list
            .where(
              (u) =>
                  u.namaUnit.toLowerCase().contains(q) ||
                  u.kodeUnit.toLowerCase().contains(q) ||
                  u.merk.toLowerCase().contains(q) ||
                  u.kategori.toLowerCase().contains(q),
            )
            .toList();
      }

      switch (sortBy) {
        case 'price_asc':
          list.sort((a, b) => a.hargaSewaBulanan.compareTo(b.hargaSewaBulanan));
        case 'price_desc':
          list.sort((a, b) => b.hargaSewaBulanan.compareTo(a.hargaSewaBulanan));
        case 'stock_desc':
          list.sort((a, b) => b.stokTersedia.compareTo(a.stokTersedia));
        default:
          break;
      }

      return list;
    } on PostgrestException catch (e) {
      throw ApiException(
        message: _friendlyPostgrestMessage(e),
        statusCode: 500,
      );
    }
  }

  @override
  Future<List<CartItemDto>> getCart(int idPelanggan) async {
    return List<CartItemDto>.unmodifiable(
      _cartsByCompany[idPelanggan] ?? const <CartItemDto>[],
    );
  }

  @override
  Future<List<CartItemDto>> addToCart({
    required int idPelanggan,
    required int idUnit,
    int qty = 1,
  }) async {
    final units = await getUnits();
    final unit = units.firstWhere(
      (u) => u.idUnit == idUnit,
      orElse: () => throw const ApiException(
        message: 'Unit perangkat tidak ditemukan.',
        statusCode: 404,
      ),
    );
    final items = List<CartItemDto>.from(
      _cartsByCompany[idPelanggan] ?? const <CartItemDto>[],
    );
    final idx = items.indexWhere((i) => i.unit.idUnit == idUnit);
    if (idx >= 0) {
      final nextQty =
          (items[idx].qty + qty).clamp(1, max(1, unit.stokTersedia)).toInt();
      items[idx] = items[idx].copyWith(qty: nextQty);
    } else {
      items.add(
        CartItemDto(
          unit: unit,
          qty: qty.clamp(1, max(1, unit.stokTersedia)).toInt(),
        ),
      );
    }
    _cartsByCompany[idPelanggan] = items;
    return List<CartItemDto>.unmodifiable(items);
  }

  @override
  Future<List<CartItemDto>> updateCartItemQty({
    required int idPelanggan,
    required int idUnit,
    required int qty,
  }) async {
    final items = List<CartItemDto>.from(
      _cartsByCompany[idPelanggan] ?? const <CartItemDto>[],
    );
    if (qty <= 0) {
      items.removeWhere((i) => i.unit.idUnit == idUnit);
    } else {
      final idx = items.indexWhere((i) => i.unit.idUnit == idUnit);
      if (idx >= 0) {
        items[idx] = items[idx].copyWith(qty: qty);
      }
    }
    _cartsByCompany[idPelanggan] = items;
    return List<CartItemDto>.unmodifiable(items);
  }

  @override
  Future<List<CartItemDto>> removeCartItem({
    required int idPelanggan,
    required int idUnit,
  }) async {
    final items = List<CartItemDto>.from(
      _cartsByCompany[idPelanggan] ?? const <CartItemDto>[],
    )..removeWhere((i) => i.unit.idUnit == idUnit);
    _cartsByCompany[idPelanggan] = items;
    return List<CartItemDto>.unmodifiable(items);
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
    final authUser = _requireAuthUser();
    final cartItems =
        items ?? _cartsByCompany[idPelanggan] ?? const <CartItemDto>[];
    if (cartItems.isEmpty) {
      throw const ApiException(
        message: 'Keranjang masih kosong. Tambahkan perangkat terlebih dahulu.',
        statusCode: 422,
      );
    }

    final isBuy = jenisTransaksi.toLowerCase().contains('beli') ||
        jenisTransaksi.toLowerCase().contains('jual');
    final tipeTransaksi = isBuy ? 'Jual Lepas' : 'Sewa';
    final normalizedSkema = _normalizePaymentScheme(skemaBayar, isBuy: isBuy);

    final monthlySubtotal = cartItems.fold<int>(
      0,
      (sum, i) => sum + i.subtotalBulanan,
    );
    final buySubtotal = cartItems.fold<int>(
      0,
      (sum, i) => sum + i.subtotalBeli,
    );
    final estimasiTotal = isBuy ? buySubtotal : monthlySubtotal * durasiBulan;
    final now = DateTime.now();
    final ym = '${now.year}${now.month.toString().padLeft(2, '0')}';
    final rand4 = (1000 + _random.nextInt(9000)).toString();
    final nomorRequest = isBuy ? 'REQ/BELI/$ym/$rand4' : 'REQ/SEWA/$ym/$rand4';

    try {
      // 1. Insert rental_requests
      final reqRow = await _client
          .from('rental_requests')
          .insert(<String, dynamic>{
            'nomor_request': nomorRequest,
            'tipe_transaksi': tipeTransaksi,
            'skema_pembayaran': normalizedSkema,
            'user_id': authUser.id,
            'id_pelanggan': idPelanggan,
            'status': 'Baru',
            'tahap_proses': 'Permohonan Diajukan',
            'lokasi_site': lokasiSite.trim(),
            'durasi_sewa_bulan': isBuy ? 1 : durasiBulan,
            'estimasi_nilai_bulanan': isBuy ? 0 : monthlySubtotal,
            'estimasi_total': estimasiTotal,
            'angsuran_bulanan': isBuy ? 0 : monthlySubtotal,
            'biaya_otc': 0,
            'catatan_pelanggan':
                catatanTeknis.trim().isEmpty ? null : catatanTeknis.trim(),
          })
          .select()
          .single();

      final idRequest = _toInt(reqRow['id_request']);

      // 2. Insert rental_request_items
      final itemPayloads = cartItems.map((item) {
        final unitPrice =
            isBuy ? item.unit.hargaBeli : item.unit.hargaSewaBulanan;
        return <String, dynamic>{
          'id_request': idRequest,
          if (item.unit.idUnit > 0) 'id_unit': item.unit.idUnit,
          'nama_unit_snapshot': item.unit.namaUnit,
          'kode_unit_snapshot': item.unit.kodeUnit,
          'harga_sewa_snapshot': unitPrice,
          'jumlah': item.qty,
          'subtotal_per_bulan': unitPrice * item.qty,
          'catatan': item.unit.kategori,
        };
      }).toList();

      await _client.from('rental_request_items').insert(itemPayloads);

      // 3. Create initial proyek_penawaran & proyek_instalasi rows (exact web parity)
      final quoRand = (1000 + _random.nextInt(9000)).toString();
      await _client.from('proyek_penawaran').insert(<String, dynamic>{
        'id_request': idRequest,
        'nomor_penawaran': 'QUO/$ym/$quoRand',
        'nilai_penawaran': estimasiTotal,
        'status_lelang': 'Menunggu',
      });

      await _client.from('proyek_instalasi').insert(<String, dynamic>{
        'id_request': idRequest,
        'lokasi_instalasi': lokasiSite.trim(),
        'status_instalasi': 'Belum Dimulai',
      });

      // 4. Write activity log
      final profileRow = await _client
          .from('profiles')
          .select('nama')
          .eq('id', authUser.id)
          .maybeSingle();
      final pelRow = await _client
          .from('pelanggan')
          .select('nama_perusahaan')
          .eq('id_pelanggan', idPelanggan)
          .maybeSingle();

      final actorName =
          (profileRow?['nama'] ?? authUser.email ?? 'Klien').toString();
      final companyName = (pelRow?['nama_perusahaan'] ?? 'Klien').toString();

      await _client.from('activity_logs').insert(<String, dynamic>{
        'id_request': idRequest,
        'user_id': authUser.id,
        'aktor_nama': actorName,
        'aktor_role': 'Klien',
        'aksi': 'Pengajuan Baru (Portal Mobile)',
        'deskripsi':
            '$companyName mengajukan $nomorRequest ($tipeTransaksi, ${isBuy ? "Beli Lepas" : "$durasiBulan bln"}, estimasi Rp $estimasiTotal).',
      });

      _cartsByCompany[idPelanggan] = <CartItemDto>[];
      return await getContractDetail(idRequest);
    } on PostgrestException catch (e) {
      throw ApiException(
        message: _friendlyPostgrestMessage(e),
        statusCode: 422,
      );
    }
  }

  // ==================== INSTALLMENTS ====================

  @override
  Future<List<PembayaranInvoiceDto>> getInstallments(
    int idPelanggan, {
    InvoiceStatus? status,
    String? search,
  }) async {
    _requireAuthUser();

    try {
      final results = await Future.wait<dynamic>(<Future<dynamic>>[
        _client
            .from('kontrak_sewa')
            .select('id_kontrak, id_request, nomor_kontrak, sla_persen_aktual, sla_persen_manual, sla_target_persen, potongan_sla_nominal')
            .eq('id_pelanggan', idPelanggan),
        _client
            .from('rental_requests')
            .select('id_request, nomor_request')
            .eq('id_pelanggan', idPelanggan),
      ]);

      final kontrakRows = List<Map<String, dynamic>>.from(results[0] as List);
      final reqRows = List<Map<String, dynamic>>.from(results[1] as List);

      final kontrakIds =
          kontrakRows.map<int>((r) => _toInt(r['id_kontrak'])).toSet();
      final reqIds = reqRows.map<int>((r) => _toInt(r['id_request'])).toSet();

      if (kontrakIds.isEmpty && reqIds.isEmpty) {
        return const <PembayaranInvoiceDto>[];
      }

      final kontrakById = <int, Map<String, dynamic>>{
        for (final k in kontrakRows) _toInt(k['id_kontrak']): k,
      };
      final reqById = <int, Map<String, dynamic>>{
        for (final r in reqRows) _toInt(r['id_request']): r,
      };

      final allInvoiceRows = await _client
          .from('pembayaran_invoice')
          .select('*, pembayaran_detail(*)')
          .order('tgl_jatuh_tempo', ascending: false);

      final filteredRows = allInvoiceRows.where((row) {
        final kId = _toInt(row['id_kontrak']);
        final rId = _toInt(row['id_request']);
        return (kId > 0 && kontrakIds.contains(kId)) ||
            (rId > 0 && reqIds.contains(rId));
      }).toList();

      var invoices = <PembayaranInvoiceDto>[];
      for (var i = 0; i < filteredRows.length; i++) {
        final row = filteredRows[i];
        final kId = _toInt(row['id_kontrak']);
        final rId = _toInt(row['id_request']);
        final kontrak = kontrakById[kId];
        final req = reqById[rId];

        final detailsRaw = row['pembayaran_detail'];
        final details = detailsRaw is List
            ? detailsRaw
                .whereType<Map<String, dynamic>>()
                .toList()
            : <Map<String, dynamic>>[];
        details.sort((a, b) {
          final da = _parseDate(a['created_at']);
          final db = _parseDate(b['created_at']);
          return db.compareTo(da);
        });
        final latestDetail = details.isNotEmpty ? details.first : null;

        final mappedStatus = _mapInvoiceStatus(
          (row['status_bayar'] ?? '').toString(),
          latestDetail?['status_verifikasi']?.toString(),
        );

        final totalTagihan = _toInt(row['total_tagihan']);
        final nominalDasar = _toInt(row['nominal_dasar']);
        final nominalDasarAsli = _toInt(row['nominal_dasar_asli']);
        final potonganSla = (nominalDasarAsli > nominalDasar && nominalDasar > 0)
            ? (nominalDasarAsli - nominalDasar)
            : 0;
        final nominalBeforeSla = totalTagihan + potonganSla;
        final potonganPersen = (nominalDasarAsli > 0 && potonganSla > 0)
            ? ((potonganSla / nominalDasarAsli) * 100)
            : 0.0;

        final nomorKontrak = (kontrak?['nomor_kontrak'] ??
                req?['nomor_request'] ??
                'TERA/KONT/-')
            .toString();

        invoices.add(
          PembayaranInvoiceDto(
            idInvoice: _toInt(row['id_pembayaran']),
            idKontrak: kId,
            idRequest: rId > 0 ? rId : _toInt(kontrak?['id_request']),
            idPelanggan: idPelanggan,
            nomorInvoice: (row['nomor_invoice'] ?? '').toString(),
            nomorKontrak: nomorKontrak,
            terminKe: filteredRows.length - i,
            periodeLabel: (row['periode_tagihan'] ??
                    row['tipe'] ??
                    'Tagihan Sewa')
                .toString(),
            jatuhTempo: _parseDate(row['tgl_jatuh_tempo'] ?? row['created_at']),
            nominalTagihan: nominalBeforeSla,
            potonganSlaNominal: potonganSla,
            potonganSlaPersen: potonganPersen,
            status: mappedStatus,
            detailPembayaran: latestDetail == null
                ? null
                : PembayaranDetailDto(
                    idDetail: _toInt(latestDetail['id_detail']),
                    idInvoice: _toInt(row['id_pembayaran']),
                    kodeTransfer:
                        (latestDetail['referensi_transfer'] ?? '').toString(),
                    tanggalTransfer: _parseDate(
                      latestDetail['tanggal_bayar'] ?? latestDetail['created_at'],
                    ),
                    nominalTransfer: _toInt(latestDetail['nominal_diterima']),
                    namaPengirim:
                        (latestDetail['nama_pengirim'] ?? '').toString(),
                    bankPengirim:
                        (latestDetail['bank_pengirim'] ?? '').toString(),
                    buktiTransferPath:
                        latestDetail['file_bukti_transfer']?.toString(),
                    catatanVerifikasi: (latestDetail['catatan_admin'] ??
                            latestDetail['status_verifikasi'] ??
                            '')
                        .toString(),
                  ),
          ),
        );
      }

      if (status != null) {
        invoices = invoices.where((i) => i.status == status).toList();
      }
      if (search != null && search.trim().isNotEmpty) {
        final q = search.trim().toLowerCase();
        invoices = invoices
            .where(
              (i) =>
                  i.nomorInvoice.toLowerCase().contains(q) ||
                  i.nomorKontrak.toLowerCase().contains(q) ||
                  i.periodeLabel.toLowerCase().contains(q),
            )
            .toList();
      }

      return invoices;
    } on PostgrestException catch (e) {
      throw ApiException(
        message: _friendlyPostgrestMessage(e),
        statusCode: 500,
      );
    }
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
    final authUser = _requireAuthUser();
    final cleanRef = kodeTransfer.trim().toUpperCase();

    try {
      // 1. Check duplicate transfer reference via RPC
      final exists = await _client.rpc<dynamic>(
        'check_transfer_ref_exists',
        params: <String, dynamic>{'p_ref': cleanRef},
      );
      if (exists == true) {
        throw const ApiException(
          message:
              'Kode referensi transfer sudah pernah digunakan. Tekan refresh untuk kode baru.',
          statusCode: 422,
        );
      }

      // 2. Upload proof file to private bucket `tera-files` when bytes are provided
      String? storagePath = buktiTransferPath;
      if (buktiTransferBytes != null && buktiTransferBytes.isNotEmpty) {
        final safeName = _sanitizeFileName(
          buktiTransferFileName ?? '${cleanRef}_bukti.pdf',
        );
        final objectPath =
            'pembayaran/${authUser.id}/${idInvoice}_${DateTime.now().millisecondsSinceEpoch}_$safeName';
        await _client.storage.from(SupabaseConfig.privateFilesBucket).uploadBinary(
              objectPath,
              buktiTransferBytes,
              fileOptions: FileOptions(
                contentType: _mimeTypeForFileName(safeName),
                upsert: true,
              ),
            );
        storagePath = objectPath;
      }

      // 3. Insert into pembayaran_detail (trigger auto-syncs pembayaran_invoice)
      final dateStr =
          '${tanggalTransfer.year.toString().padLeft(4, '0')}-${tanggalTransfer.month.toString().padLeft(2, '0')}-${tanggalTransfer.day.toString().padLeft(2, '0')}';

      await _client.from('pembayaran_detail').insert(<String, dynamic>{
        'id_pembayaran': idInvoice,
        'tanggal_bayar': dateStr,
        'nominal_diterima': nominalTransfer,
        'pph23_potongan_nominal': 0,
        'nama_pengirim': namaPengirim.trim(),
        'bank_pengirim': bankPengirim.trim(),
        'referensi_transfer': cleanRef,
        'file_bukti_transfer': storagePath,
        'status_verifikasi': 'Menunggu Verifikasi',
      });

      final invRow = await _client
          .from('pembayaran_invoice')
          .select('id_kontrak, id_request')
          .eq('id_pembayaran', idInvoice)
          .maybeSingle();

      if (invRow != null) {
        await _client.from('activity_logs').insert(<String, dynamic>{
          if (invRow['id_request'] != null) 'id_request': invRow['id_request'],
          if (invRow['id_kontrak'] != null) 'id_kontrak': invRow['id_kontrak'],
          'user_id': authUser.id,
          'aktor_nama': namaPengirim.trim(),
          'aktor_role': 'Klien',
          'aksi': 'Konfirmasi Pembayaran (Portal Mobile)',
          'deskripsi':
              'Bukti transfer $cleanRef sebesar Rp $nominalTransfer via $bankPengirim dikirim untuk verifikasi finance.',
        });
      }

      final activePel = _activePelangganId ?? 0;
      final refreshed = await getInstallments(activePel);
      return refreshed.firstWhere(
        (i) => i.idInvoice == idInvoice,
        orElse: () => PembayaranInvoiceDto(
          idInvoice: idInvoice,
          idKontrak: _toInt(invRow?['id_kontrak']),
          idRequest: _toInt(invRow?['id_request']),
          idPelanggan: activePel,
          nomorInvoice: 'INV/$idInvoice',
          nomorKontrak: '-',
          terminKe: 1,
          periodeLabel: 'Pembayaran Tagihan',
          jatuhTempo: tanggalTransfer,
          nominalTagihan: nominalTransfer,
          potonganSlaNominal: 0,
          potonganSlaPersen: 0,
          status: InvoiceStatus.verifikasi,
        ),
      );
    } on ApiException {
      rethrow;
    } on StorageException catch (e) {
      throw ApiException(
        message: 'Gagal mengunggah bukti transfer: ${e.message}',
        statusCode: 500,
      );
    } on PostgrestException catch (e) {
      throw ApiException(
        message: _friendlyPostgrestMessage(e),
        statusCode: 422,
      );
    }
  }

  // ==================== CONTRACTS & DOCUMENTS ====================

  @override
  Future<List<KontrakSewaDto>> getContracts(
    int idPelanggan, {
    ContractStatus? status,
  }) async {
    _requireAuthUser();

    try {
      final baseResults = await Future.wait<dynamic>(<Future<dynamic>>[
        _client
            .from('rental_requests')
            .select('*')
            .eq('id_pelanggan', idPelanggan)
            .order('created_at', ascending: false),
        _client
            .from('kontrak_sewa')
            .select('*')
            .eq('id_pelanggan', idPelanggan)
            .order('created_at', ascending: false),
      ]);

      final reqRows = List<Map<String, dynamic>>.from(baseResults[0] as List);
      final kontrakRows =
          List<Map<String, dynamic>>.from(baseResults[1] as List);

      if (reqRows.isEmpty && kontrakRows.isEmpty) {
        return const <KontrakSewaDto>[];
      }

      final reqIds = reqRows.map<int>((r) => _toInt(r['id_request'])).toList();
      final kontrakIds =
          kontrakRows.map<int>((k) => _toInt(k['id_kontrak'])).toList();

      final childResults = await Future.wait<dynamic>(<Future<dynamic>>[
        reqIds.isEmpty
            ? Future.value(<Map<String, dynamic>>[])
            : _client
                .from('rental_request_items')
                .select('*')
                .inFilter('id_request', reqIds),
        reqIds.isEmpty
            ? Future.value(<Map<String, dynamic>>[])
            : _client
                .from('proyek_penawaran')
                .select('*')
                .inFilter('id_request', reqIds),
        reqIds.isEmpty
            ? Future.value(<Map<String, dynamic>>[])
            : _client
                .from('proyek_instalasi')
                .select('*')
                .inFilter('id_request', reqIds),
        reqIds.isEmpty
            ? Future.value(<Map<String, dynamic>>[])
            : _client
                .from('kontrak_addendum')
                .select('*')
                .inFilter('id_request', reqIds)
                .order('created_at', ascending: false),
        reqIds.isEmpty
            ? Future.value(<Map<String, dynamic>>[])
            : _client
                .from('proyek_dokumen')
                .select('*')
                .inFilter('id_request', reqIds)
                .order('created_at', ascending: false),
        reqIds.isEmpty && kontrakIds.isEmpty
            ? Future.value(<Map<String, dynamic>>[])
            : _client
                .from('activity_logs')
                .select('*')
                .order('created_at', ascending: false)
                .limit(100),
      ]);

      final itemRows = List<Map<String, dynamic>>.from(childResults[0] as List);
      final penawaranRows =
          List<Map<String, dynamic>>.from(childResults[1] as List);
      final instalasiRows =
          List<Map<String, dynamic>>.from(childResults[2] as List);
      final addendumRows =
          List<Map<String, dynamic>>.from(childResults[3] as List);
      final docRows = List<Map<String, dynamic>>.from(childResults[4] as List);
      final logRows = List<Map<String, dynamic>>.from(childResults[5] as List);

      final kontrakByReqId = <int, Map<String, dynamic>>{};
      final matchedKontrakIds = <int>{};
      for (final k in kontrakRows) {
        final rId = _toInt(k['id_request']);
        if (rId > 0) {
          kontrakByReqId[rId] = k;
          matchedKontrakIds.add(_toInt(k['id_kontrak']));
        }
      }

      var contracts = <KontrakSewaDto>[];
      for (final req in reqRows) {
        final rId = _toInt(req['id_request']);
        final kontrak = kontrakByReqId[rId];
        final kId = kontrak != null ? _toInt(kontrak['id_kontrak']) : null;

        final reqItems = itemRows
            .where((it) => _toInt(it['id_request']) == rId)
            .map<RentalRequestItemDto>(_mapRequestItem)
            .toList();
        final penawaranRow = penawaranRows
            .where((p) => _toInt(p['id_request']) == rId)
            .firstOrNull;
        final instalasiRow = instalasiRows
            .where((ins) => _toInt(ins['id_request']) == rId)
            .firstOrNull;
        final reqAddendums = addendumRows
            .where((a) => _toInt(a['id_request']) == rId)
            .map<KontrakAddendumDto>(_mapAddendum)
            .toList();
        final reqDocs =
            docRows.where((d) => _toInt(d['id_request']) == rId).toList();
        final reqLogs = logRows
            .where(
              (l) =>
                  _toInt(l['id_request']) == rId ||
                  (kId != null && _toInt(l['id_kontrak']) == kId),
            )
            .map<KontrakActivityLogDto>(_mapActivityLog)
            .toList();

        contracts.add(
          _assembleContractDto(
            idPelanggan: idPelanggan,
            req: req,
            kontrak: kontrak,
            items: reqItems,
            penawaranRow: penawaranRow,
            instalasiRow: instalasiRow,
            addendums: reqAddendums,
            docRows: reqDocs,
            logs: reqLogs,
          ),
        );
      }

      // Include any standalone kontrak_sewa rows created directly by Admin.
      for (final k in kontrakRows) {
        final kId = _toInt(k['id_kontrak']);
        if (matchedKontrakIds.contains(kId)) continue;
        final kLogs = logRows
            .where((l) => _toInt(l['id_kontrak']) == kId)
            .map<KontrakActivityLogDto>(_mapActivityLog)
            .toList();
        contracts.add(
          _assembleContractDto(
            idPelanggan: idPelanggan,
            req: null,
            kontrak: k,
            items: const <RentalRequestItemDto>[],
            penawaranRow: null,
            instalasiRow: null,
            addendums: const <KontrakAddendumDto>[],
            docRows: const <Map<String, dynamic>>[],
            logs: kLogs,
          ),
        );
      }

      if (status != null) {
        contracts = contracts.where((c) => c.status == status).toList();
      }
      return contracts;
    } on PostgrestException catch (e) {
      throw ApiException(
        message: _friendlyPostgrestMessage(e),
        statusCode: 500,
      );
    }
  }

  @override
  Future<KontrakSewaDto> getContractDetail(int idRequest) async {
    _requireAuthUser();

    try {
      final reqRow = await _client
          .from('rental_requests')
          .select('*')
          .eq('id_request', idRequest)
          .maybeSingle();

      Map<String, dynamic>? kontrakRow;
      int idPelanggan;

      if (reqRow != null) {
        idPelanggan = _toInt(reqRow['id_pelanggan']);
        kontrakRow = await _client
            .from('kontrak_sewa')
            .select('*')
            .eq('id_request', idRequest)
            .maybeSingle();
      } else {
        kontrakRow = await _client
            .from('kontrak_sewa')
            .select('*')
            .eq('id_kontrak', idRequest)
            .maybeSingle();
        if (kontrakRow == null) {
          throw const ApiException(
            message: 'Detail kontrak tidak ditemukan.',
            statusCode: 404,
          );
        }
        idPelanggan = _toInt(kontrakRow['id_pelanggan']);
      }

      final effectiveReqId =
          reqRow != null ? _toInt(reqRow['id_request']) : _toInt(kontrakRow?['id_request']);
      final effectiveKontrakId =
          kontrakRow != null ? _toInt(kontrakRow['id_kontrak']) : null;

      final childResults = await Future.wait<dynamic>(<Future<dynamic>>[
        effectiveReqId > 0
            ? _client
                .from('rental_request_items')
                .select('*')
                .eq('id_request', effectiveReqId)
            : Future.value(<Map<String, dynamic>>[]),
        effectiveReqId > 0
            ? _client
                .from('proyek_penawaran')
                .select('*')
                .eq('id_request', effectiveReqId)
                .maybeSingle()
            : Future.value(null),
        effectiveReqId > 0
            ? _client
                .from('proyek_instalasi')
                .select('*')
                .eq('id_request', effectiveReqId)
                .maybeSingle()
            : Future.value(null),
        effectiveReqId > 0
            ? _client
                .from('kontrak_addendum')
                .select('*')
                .eq('id_request', effectiveReqId)
                .order('created_at', ascending: false)
            : Future.value(<Map<String, dynamic>>[]),
        effectiveReqId > 0
            ? _client
                .from('proyek_dokumen')
                .select('*')
                .eq('id_request', effectiveReqId)
                .order('created_at', ascending: false)
            : Future.value(<Map<String, dynamic>>[]),
        effectiveReqId > 0
            ? _client
                .from('activity_logs')
                .select('*')
                .eq('id_request', effectiveReqId)
                .order('created_at', ascending: false)
            : (effectiveKontrakId != null
                ? _client
                    .from('activity_logs')
                    .select('*')
                    .eq('id_kontrak', effectiveKontrakId)
                    .order('created_at', ascending: false)
                : Future.value(<Map<String, dynamic>>[])),
      ]);

      final items = List<Map<String, dynamic>>.from(childResults[0] as List)
          .map<RentalRequestItemDto>(_mapRequestItem)
          .toList();
      final penawaranRow = childResults[1] as Map<String, dynamic>?;
      final instalasiRow = childResults[2] as Map<String, dynamic>?;
      final addendums = List<Map<String, dynamic>>.from(childResults[3] as List)
          .map<KontrakAddendumDto>(_mapAddendum)
          .toList();
      final docs = List<Map<String, dynamic>>.from(childResults[4] as List);
      final logs = List<Map<String, dynamic>>.from(childResults[5] as List)
          .map<KontrakActivityLogDto>(_mapActivityLog)
          .toList();

      return _assembleContractDto(
        idPelanggan: idPelanggan,
        req: reqRow,
        kontrak: kontrakRow,
        items: items,
        penawaranRow: penawaranRow,
        instalasiRow: instalasiRow,
        addendums: addendums,
        docRows: docs,
        logs: logs,
      );
    } on ApiException {
      rethrow;
    } on PostgrestException catch (e) {
      throw ApiException(
        message: _friendlyPostgrestMessage(e),
        statusCode: 500,
      );
    }
  }

  @override
  Future<KontrakSewaDto> approveOffer(int idRequest) async {
    final authUser = _requireAuthUser();
    try {
      await _client
          .from('proyek_penawaran')
          .update(<String, dynamic>{
            'status_lelang': 'Disetujui Klien',
            'client_notif_unread': false,
          })
          .eq('id_request', idRequest);

      await _client.from('activity_logs').insert(<String, dynamic>{
        'id_request': idRequest,
        'user_id': authUser.id,
        'aktor_nama': authUser.email ?? 'Klien',
        'aktor_role': 'Klien',
        'aksi': 'Penawaran Disetujui Klien',
        'deskripsi':
            'Pelanggan menyetujui dokumen penawaran resmi melalui Portal Mobile TERA.',
      });

      return await getContractDetail(idRequest);
    } on PostgrestException catch (e) {
      throw ApiException(
        message: _friendlyPostgrestMessage(e),
        statusCode: 422,
      );
    }
  }

  @override
  Future<KontrakSewaDto> extendContract({
    required int idRequest,
    required int tambahanBulan,
    String catatan = '',
  }) async {
    return requestAddendum(
      idRequest: idRequest,
      judul: 'Perpanjangan Kontrak +$tambahanBulan Bulan',
      deskripsi: catatan.trim().isEmpty
          ? 'Permintaan perpanjangan tenor kontrak selama $tambahanBulan bulan dari Portal Mobile.'
          : catatan.trim(),
      durasiBulan: tambahanBulan,
    );
  }

  @override
  Future<KontrakSewaDto> requestAddendum({
    required int idRequest,
    required String judul,
    required String deskripsi,
    int durasiBulan = 12,
  }) async {
    final authUser = _requireAuthUser();
    try {
      final detail = await getContractDetail(idRequest);
      final now = DateTime.now();
      final ym = '${now.year}${now.month.toString().padLeft(2, '0')}';
      final rand4 = (1000 + _random.nextInt(9000)).toString();
      final effectiveDate =
          '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      await _client.from('kontrak_addendum').insert(<String, dynamic>{
        if (detail.idKontrak != null) 'id_kontrak': detail.idKontrak,
        'id_request': detail.idRequest,
        'user_id': authUser.id,
        'nomor_addendum': 'ADD/$ym/$rand4',
        'judul_addendum': judul.trim(),
        'tanggal_efektif': effectiveDate,
        'durasi_bulan': durasiBulan,
        'total_unit': detail.totalUnitQty,
        'tambahan_bulanan': 0,
        'total_nilai_addendum': 0,
        'status_addendum': 'Menunggu Review',
        'catatan': deskripsi.trim(),
      });

      await _client.from('activity_logs').insert(<String, dynamic>{
        'id_request': detail.idRequest,
        if (detail.idKontrak != null) 'id_kontrak': detail.idKontrak,
        'user_id': authUser.id,
        'aktor_nama': authUser.email ?? 'Klien',
        'aktor_role': 'Klien',
        'aksi': 'Pengajuan Addendum',
        'deskripsi': '${judul.trim()} — ${deskripsi.trim()}',
      });

      return await getContractDetail(idRequest);
    } on PostgrestException catch (e) {
      throw ApiException(
        message: _friendlyPostgrestMessage(e),
        statusCode: 422,
      );
    }
  }

  @override
  Future<KontrakSewaDto> uploadContractDocument({
    required int idRequest,
    required String fileName,
    required String filePath,
    required int fileSizeBytes,
    Uint8List? fileBytes,
  }) async {
    final authUser = _requireAuthUser();
    try {
      final detail = await getContractDetail(idRequest);
      final safeName = _sanitizeFileName(fileName);
      var storedPath = filePath;

      if (fileBytes != null && fileBytes.isNotEmpty) {
        final objectPath =
            'dokumen/${authUser.id}/${detail.idRequest}_${DateTime.now().millisecondsSinceEpoch}_$safeName';
        await _client.storage.from(SupabaseConfig.privateFilesBucket).uploadBinary(
              objectPath,
              fileBytes,
              fileOptions: FileOptions(
                contentType: _mimeTypeForFileName(safeName),
                upsert: true,
              ),
            );
        storedPath = objectPath;
      }

      await _client.from('proyek_dokumen').insert(<String, dynamic>{
        'id_request': detail.idRequest,
        if (detail.idKontrak != null) 'id_kontrak': detail.idKontrak,
        'jenis_dokumen': 'Dokumen Klien (Mobile)',
        'nama_file_asli': fileName,
        'path_file': storedPath,
        'keterangan': 'Ukuran $fileSizeBytes bytes',
        'uploaded_by': authUser.id,
      });

      await _client.from('activity_logs').insert(<String, dynamic>{
        'id_request': detail.idRequest,
        if (detail.idKontrak != null) 'id_kontrak': detail.idKontrak,
        'user_id': authUser.id,
        'aktor_nama': authUser.email ?? 'Klien',
        'aktor_role': 'Klien',
        'aksi': 'Unggah Dokumen Proyek',
        'deskripsi': 'Dokumen $fileName diunggah oleh klien melalui Portal Mobile.',
      });

      return await getContractDetail(idRequest);
    } on StorageException catch (e) {
      throw ApiException(
        message: 'Gagal mengunggah dokumen ke penyimpanan: ${e.message}',
        statusCode: 500,
      );
    } on PostgrestException catch (e) {
      throw ApiException(
        message: _friendlyPostgrestMessage(e),
        statusCode: 422,
      );
    }
  }

  @override
  Future<KontrakSewaDto> removeContractDocument(int idRequest) async {
    final authUser = _requireAuthUser();
    final detail = await getContractDetail(idRequest);
    final uploaded = detail.uploadedDocument;
    if (uploaded != null &&
        uploaded.filePath.startsWith('dokumen/${authUser.id}/')) {
      try {
        await _client.storage
            .from(SupabaseConfig.privateFilesBucket)
            .remove(<String>[uploaded.filePath]);
      } catch (_) {
        // Storage removal best-effort.
      }
    }
    return detail.copyWith(clearUploadedDocument: true);
  }

  // ==================== SLA POLICIES & TICKETS ====================

  @override
  Future<List<SlaPolicyDto>> getSlaPolicies() async {
    try {
      final rows = await _client
          .from('sla_policies')
          .select('*')
          .eq('is_active', true)
          .order('id_policy', ascending: true);

      return rows.map<SlaPolicyDto>((row) {
        final prio = SlaPriority.fromString((row['prioritas'] ?? '').toString());
        final responMenit = _toInt(row['target_respon_menit']);
        final selesaiJam = _toInt(row['target_selesai_jam']);
        final responLabel = responMenit < 60
            ? '≤ $responMenit Menit'
            : '≤ ${(responMenit / 60).round()} Jam';
        final penalti = switch (prio) {
          SlaPriority.kritis => 10.0,
          SlaPriority.tinggi => 5.0,
          SlaPriority.normal => 2.0,
          SlaPriority.rendah => 1.0,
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
    } on PostgrestException catch (e) {
      throw ApiException(
        message: _friendlyPostgrestMessage(e),
        statusCode: 500,
      );
    }
  }

  @override
  Future<List<SlaTicketDto>> getSlaTickets(int idPelanggan) async {
    _requireAuthUser();
    try {
      final results = await Future.wait<dynamic>(<Future<dynamic>>[
        _client
            .from('sla_tickets')
            .select('*')
            .eq('id_pelanggan', idPelanggan)
            .order('created_at', ascending: false),
        _client
            .from('kontrak_sewa')
            .select('id_kontrak, id_request, nomor_kontrak')
            .eq('id_pelanggan', idPelanggan),
        _client.from('units').select('id_unit, kode_unit, nama_unit'),
      ]);

      final ticketRows = List<Map<String, dynamic>>.from(results[0] as List);
      final kontrakRows = List<Map<String, dynamic>>.from(results[1] as List);
      final unitRows = List<Map<String, dynamic>>.from(results[2] as List);

      final kontrakById = <int, Map<String, dynamic>>{
        for (final k in kontrakRows) _toInt(k['id_kontrak']): k,
      };
      final unitById = <int, Map<String, dynamic>>{
        for (final u in unitRows) _toInt(u['id_unit']): u,
      };

      return ticketRows.map<SlaTicketDto>((row) {
        final kId = _toInt(row['id_kontrak']);
        final uId = _toInt(row['id_unit']);
        final kontrak = kontrakById[kId];
        final unit = unitById[uId];
        final prio =
            SlaPriority.fromString((row['prioritas'] ?? 'Normal').toString());
        final status = _mapSlaStatus((row['status'] ?? 'Terbuka').toString());
        final responStatus =
            (row['sla_respon_status'] ?? '').toString().toLowerCase();
        final selesaiStatus =
            (row['sla_selesai_status'] ?? '').toString().toLowerCase();
        final violated = responStatus.contains('langgar') ||
            responStatus.contains('terlambat') ||
            selesaiStatus.contains('langgar') ||
            selesaiStatus.contains('terlambat');

        final penalti = !violated
            ? 0.0
            : switch (prio) {
                SlaPriority.kritis => 10.0,
                SlaPriority.tinggi => 5.0,
                SlaPriority.normal => 2.0,
                SlaPriority.rendah => 1.0,
              };

        return SlaTicketDto(
          idTicket: _toInt(row['id_sla']),
          kodeTicket: (row['nomor_tiket'] ?? '').toString(),
          idKontrak: kId,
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
      }).toList();
    } on PostgrestException catch (e) {
      throw ApiException(
        message: _friendlyPostgrestMessage(e),
        statusCode: 500,
      );
    }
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
    final authUser = _requireAuthUser();
    try {
      final detail = await getContractDetail(idRequest);
      if (!detail.canClaimSla) {
        throw const ApiException(
          message: 'Klaim SLA hanya tersedia untuk kontrak berstatus Aktif.',
          statusCode: 422,
        );
      }

      final policies = await getSlaPolicies();
      final matchedPolicy = policies
          .where((p) => p.prioritas == prioritas)
          .firstOrNull;

      // Optional attachment upload to private bucket `tera-files`
      String? uploadedPath;
      if (buktiLampiranBytes != null && buktiLampiranBytes.isNotEmpty) {
        final safeName = _sanitizeFileName(buktiLampiranNama ?? 'bukti_sla.jpg');
        final objectPath =
            'sla/${authUser.id}/${DateTime.now().millisecondsSinceEpoch}_$safeName';
        await _client.storage.from(SupabaseConfig.privateFilesBucket).uploadBinary(
              objectPath,
              buktiLampiranBytes,
              fileOptions: FileOptions(
                contentType: _mimeTypeForFileName(safeName),
                upsert: true,
              ),
            );
        uploadedPath = objectPath;
      }

      final now = DateTime.now();
      final ym = '${now.year}${now.month.toString().padLeft(2, '0')}';
      final rand4 = (1000 + _random.nextInt(9000)).toString();
      final nomorTiket = 'SLA-$ym-$rand4';

      final matchedItem = detail.items
          .where((it) => it.kodeUnit == kodeUnit || it.namaUnit == namaUnit)
          .firstOrNull;

      final fullDescription = uploadedPath != null
          ? '${kronologi.trim()}\n\n[Lampiran: $uploadedPath]'
          : kronologi.trim();

      final responHours = matchedPolicy?.targetResponJam ?? 2;
      final selesaiHours = matchedPolicy?.targetSelesaiJam ?? 24;

      final inserted = await _client
          .from('sla_tickets')
          .insert(<String, dynamic>{
            'nomor_tiket': nomorTiket,
            if (detail.idKontrak != null) 'id_kontrak': detail.idKontrak,
            'id_pelanggan': idPelanggan,
            if (matchedItem != null && matchedItem.idUnit > 0)
              'id_unit': matchedItem.idUnit,
            if (matchedPolicy != null) 'id_policy': matchedPolicy.idPolicy,
            'pelapor_id': authUser.id,
            'kategori_gangguan': kategoriGangguan.trim(),
            'prioritas': prioritas.label,
            'judul': ringkasanKendala.trim(),
            'deskripsi': fullDescription,
            'lokasi_site': lokasiSite.trim(),
            'jumlah_unit_terdampak': max(1, jumlahUnit),
            'butuh_tukar_unit': klaimTukarUnit,
            'status': 'Terbuka',
            'batas_respon_at':
                now.add(Duration(hours: responHours)).toIso8601String(),
            'batas_selesai_at':
                now.add(Duration(hours: selesaiHours)).toIso8601String(),
          })
          .select()
          .single();

      final idSla = _toInt(inserted['id_sla']);
      await _client.from('sla_logs').insert(<String, dynamic>{
        'id_sla': idSla,
        'user_id': authUser.id,
        'aktor_role': 'Klien',
        'aktor_nama': authUser.email ?? 'Klien',
        'aksi': 'Tiket SLA Dibuat (Portal Mobile)',
        'keterangan':
            '${ringkasanKendala.trim()} ($jumlahUnit unit di ${lokasiSite.trim()}).',
      });

      final all = await getSlaTickets(idPelanggan);
      return all.firstWhere((t) => t.idTicket == idSla);
    } on ApiException {
      rethrow;
    } on StorageException catch (e) {
      throw ApiException(
        message: 'Gagal mengunggah lampiran SLA: ${e.message}',
        statusCode: 500,
      );
    } on PostgrestException catch (e) {
      throw ApiException(
        message: _friendlyPostgrestMessage(e),
        statusCode: 422,
      );
    }
  }

  @override
  Future<SlaTicketDto> confirmSlaTicket({
    required int idTicket,
    required int rating,
    String ulasan = '',
  }) async {
    final authUser = _requireAuthUser();
    try {
      final updated = await _client
          .from('sla_tickets')
          .update(<String, dynamic>{
            'status': 'Selesai',
            'rating_klien': rating.clamp(1, 5),
            'ulasan_klien': ulasan.trim().isEmpty ? null : ulasan.trim(),
            'selesai_at': DateTime.now().toIso8601String(),
          })
          .eq('id_sla', idTicket)
          .select()
          .single();

      await _client.from('sla_logs').insert(<String, dynamic>{
        'id_sla': idTicket,
        'user_id': authUser.id,
        'aktor_role': 'Klien',
        'aktor_nama': authUser.email ?? 'Klien',
        'aksi': 'Konfirmasi Penyelesaian & Rating',
        'keterangan':
            'Pelanggan memberikan rating ${rating.clamp(1, 5)}/5. ${ulasan.trim()}',
      });

      final idPelanggan = _toInt(updated['id_pelanggan']);
      final all = await getSlaTickets(idPelanggan);
      return all.firstWhere((t) => t.idTicket == idTicket);
    } on PostgrestException catch (e) {
      throw ApiException(
        message: _friendlyPostgrestMessage(e),
        statusCode: 422,
      );
    }
  }

  @override
  Future<CompanyRatingDto?> getCompanyPerformanceRating(
    int idPelanggan,
  ) async {
    if (_companyRatingsCache.containsKey(idPelanggan)) {
      return _companyRatingsCache[idPelanggan];
    }
    try {
      final row = await _client
          .from('kontrak_sewa')
          .select('sla_persen_manual, sla_evaluasi_klien_catatan, sla_evaluasi_klien_at')
          .eq('id_pelanggan', idPelanggan)
          .not('sla_evaluasi_klien_at', 'is', null)
          .order('sla_evaluasi_klien_at', ascending: false)
          .limit(1)
          .maybeSingle();

      if (row == null) return null;
      final slaVal = _toDouble(row['sla_persen_manual'], fallback: 100.0);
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
        ulasan: (row['sla_evaluasi_klien_catatan'] ?? '').toString(),
        updatedAt: _parseDate(row['sla_evaluasi_klien_at']),
      );
      _companyRatingsCache[idPelanggan] = dto;
      return dto;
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
    _requireAuthUser();
    final safeRating = rating.clamp(1, 5);
    // Allowed standard tiers enforced by `private.guard_kontrak_sla_update()`.
    final slaTier = switch (safeRating) {
      5 => 100.00,
      4 => 98.50,
      3 => 97.60,
      2 => 95.00,
      _ => 90.00,
    };

    try {
      final activeSewa = await _client
          .from('kontrak_sewa')
          .select('id_kontrak')
          .eq('id_pelanggan', idPelanggan)
          .eq('status_kontrak', 'Aktif')
          .eq('tipe_transaksi', 'Sewa')
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();

      if (activeSewa != null) {
        await _client
            .from('kontrak_sewa')
            .update(<String, dynamic>{
              'sla_persen_manual': slaTier,
              'sla_evaluasi_klien_catatan':
                  ulasan.trim().isEmpty ? 'Rating layanan $safeRating/5' : ulasan.trim(),
            })
            .eq('id_kontrak', activeSewa['id_kontrak']);
      }

      final saved = CompanyRatingDto(
        idPelanggan: idPelanggan,
        rating: safeRating,
        ulasan: ulasan.trim(),
        updatedAt: DateTime.now(),
      );
      _companyRatingsCache[idPelanggan] = saved;
      return saved;
    } on PostgrestException catch (e) {
      throw ApiException(
        message: _friendlyPostgrestMessage(e),
        statusCode: 422,
      );
    }
  }

  // ==================== NOTIFICATIONS & OFFICIAL BANKS ====================

  @override
  Future<List<NotificationItemDto>> getNotifications(int idPelanggan) async {
    _requireAuthUser();
    try {
      final results = await Future.wait<dynamic>(<Future<dynamic>>[
        _client
            .from('rental_requests')
            .select('id_request, nomor_request, status, updated_at')
            .eq('id_pelanggan', idPelanggan)
            .order('updated_at', ascending: false),
        getInstallments(idPelanggan),
        getSlaTickets(idPelanggan),
      ]);

      final reqRows = List<Map<String, dynamic>>.from(results[0] as List);
      final invoices = results[1] as List<PembayaranInvoiceDto>;
      final tickets = results[2] as List<SlaTicketDto>;

      final notifs = <NotificationItemDto>[];
      final reqIds = reqRows.map<int>((r) => _toInt(r['id_request'])).toList();

      if (reqIds.isNotEmpty) {
        final penawaranRows = await _client
            .from('proyek_penawaran')
            .select('*')
            .inFilter('id_request', reqIds)
            .order('updated_at', ascending: false);

        for (final pn in penawaranRows) {
          final idPen = _toInt(pn['id_penawaran']);
          final idReq = _toInt(pn['id_request']);
          final summary = (pn['client_notif_summary'] ?? '').toString().trim();
          final unread = pn['client_notif_unread'] == true &&
              !_locallyReadNotifIds.contains(100000 + idPen);
          final statusLelang = (pn['status_lelang'] ?? 'Menunggu').toString();

          if (summary.isNotEmpty || unread || statusLelang != 'Menunggu') {
            notifs.add(
              NotificationItemDto(
                id: 100000 + idPen,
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
                contractId: idReq,
              ),
            );
          }
        }
      }

      for (final inv in invoices) {
        if (inv.status == InvoiceStatus.belumLunas) {
          final id = 200000 + inv.idInvoice;
          notifs.add(
            NotificationItemDto(
              id: id,
              idPelanggan: idPelanggan,
              type: NotificationType.tagihan,
              title: 'Tagihan ${inv.nomorInvoice}',
              body:
                  '${inv.periodeLabel} • Total Rp ${inv.totalKewajiban} menunggu konfirmasi pembayaran.',
              createdAt: inv.jatuhTempo,
              targetRoute: '/installments?status=unpaid&payInvoiceId=${inv.idInvoice}',
              ctaLabel: 'Bayar Sekarang',
              isRead: _locallyReadNotifIds.contains(id),
              invoiceId: inv.idInvoice,
              contractId: inv.idRequest > 0 ? inv.idRequest : null,
            ),
          );
        }
      }

      for (final t in tickets) {
        final id = 300000 + t.idTicket;
        notifs.add(
          NotificationItemDto(
            id: id,
            idPelanggan: idPelanggan,
            type: NotificationType.sla,
            title: 'Progres ${t.kodeTicket}',
            body: '${t.ringkasanKendala} — Status: ${t.status.label}.',
            createdAt: t.createdAt,
            targetRoute: '/history?section=sla',
            ctaLabel: 'Pantau SLA',
            isRead: t.status == SlaTicketStatus.selesai ||
                _locallyReadNotifIds.contains(id),
            contractId: t.idRequest > 0 ? t.idRequest : null,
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
    if (idNotification >= 100000 && idNotification < 200000) {
      final idPenawaran = idNotification - 100000;
      try {
        await _client
            .from('proyek_penawaran')
            .update(<String, dynamic>{'client_notif_unread': false})
            .eq('id_penawaran', idPenawaran);
      } catch (_) {
        // Ignore if not permitted or already updated.
      }
    }
  }

  @override
  Future<void> markAllNotificationsRead(int idPelanggan) async {
    final items = await getNotifications(idPelanggan);
    for (final n in items) {
      await markNotificationRead(n.id);
    }
  }

  @override
  List<BankAccountDto> getOfficialBankAccounts() => _officialBankAccounts;

  // ==================== MAPPERS & HELPERS ====================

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
      imageUrl: SupabaseConfig.resolvePublicUnitImageUrl(
        row['gambar']?.toString(),
      ),
      isTerkalibrasi: true,
    );
  }

  RentalRequestItemDto _mapRequestItem(Map<String, dynamic> row) {
    return RentalRequestItemDto(
      idItem: _toInt(row['id_item']),
      idRequest: _toInt(row['id_request']),
      idUnit: _toInt(row['id_unit']),
      kodeUnit: (row['kode_unit_snapshot'] ?? '').toString(),
      namaUnit: (row['nama_unit_snapshot'] ?? '').toString(),
      kategori: (row['catatan'] ?? 'Perangkat').toString(),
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

  KontrakSewaDto _assembleContractDto({
    required int idPelanggan,
    required Map<String, dynamic>? req,
    required Map<String, dynamic>? kontrak,
    required List<RentalRequestItemDto> items,
    required Map<String, dynamic>? penawaranRow,
    required Map<String, dynamic>? instalasiRow,
    required List<KontrakAddendumDto> addendums,
    required List<Map<String, dynamic>> docRows,
    required List<KontrakActivityLogDto> logs,
  }) {
    final idRequest = req != null
        ? _toInt(req['id_request'])
        : _toInt(kontrak?['id_request'], fallback: _toInt(kontrak?['id_kontrak']));
    final idKontrak = kontrak != null ? _toInt(kontrak['id_kontrak']) : null;

    final nomorKontrak = (kontrak?['nomor_kontrak'] ??
            req?['nomor_request'] ??
            'REQ/$idRequest')
        .toString();

    final rawTipe = (kontrak?['tipe_transaksi'] ??
            req?['tipe_transaksi'] ??
            'Sewa')
        .toString()
        .toLowerCase();
    final jenisTransaksi =
        (rawTipe.contains('jual') || rawTipe.contains('beli')) ? 'beli' : 'sewa';

    final durasiBulan = max(
      1,
      _toInt(
        kontrak?['durasi_bulan'] ?? req?['durasi_sewa_bulan'],
        fallback: 12,
      ),
    );

    final status = _deriveContractStatus(
      reqStatus: req?['status']?.toString(),
      tahapProses: req?['tahap_proses']?.toString(),
      kontrakStatus: kontrak?['status_kontrak']?.toString(),
      statusLelang: penawaranRow?['status_lelang']?.toString(),
      statusInstalasi: instalasiRow?['status_instalasi']?.toString(),
    );

    final baseMonthly = _toInt(
      kontrak?['angsuran_bulanan_dasar'],
      fallback: _toInt(
        kontrak?['angsuran_bulanan'],
        fallback: _toInt(
          req?['angsuran_bulanan'],
          fallback: _toInt(req?['estimasi_nilai_bulanan']),
        ),
      ),
    );
    final effectiveMonthly = _toInt(
      kontrak?['angsuran_bulanan'],
      fallback: baseMonthly,
    );
    final biayaOtc = _toInt(
      kontrak?['biaya_otc'],
      fallback: _toInt(req?['biaya_otc']),
    );
    final slaActual = _toDouble(
      kontrak?['sla_persen_manual'] ?? kontrak?['sla_persen_aktual'],
      fallback: 100.0,
    );
    final slaTarget = _toDouble(
      kontrak?['sla_target_persen'],
      fallback: 97.0,
    );

    double potonganSlaPersen = 0.0;
    if (baseMonthly > 0 && effectiveMonthly < baseMonthly) {
      potonganSlaPersen =
          ((baseMonthly - effectiveMonthly) / baseMonthly) * 100.0;
    } else if (slaActual < slaTarget) {
      potonganSlaPersen = (100.0 - slaActual).clamp(0.0, 100.0);
    }

    final lokasiSite = (kontrak?['lokasi_site'] ??
            req?['lokasi_site'] ??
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
      final latestDoc = docRows.first;
      uploadedDoc = UploadedDocumentDto(
        fileName: (latestDoc['nama_file_asli'] ?? 'dokumen.pdf').toString(),
        filePath: (latestDoc['path_file'] ?? '').toString(),
        fileSizeBytes: 0,
        uploadedAt: _parseDate(latestDoc['created_at']),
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
              req?['skema_pembayaran'] ??
              'Bulanan')
          .toString(),
      tarifDasarBulanan: baseMonthly,
      potonganSlaPersen: potonganSlaPersen,
      biayaOtc: biayaOtc,
      slaCompliancePersen: slaActual,
      tanggalPengajuan: _parseDate(req?['created_at'] ?? kontrak?['created_at']),
      tanggalMulai: kontrak?['tgl_mulai'] != null
          ? _parseDate(kontrak!['tgl_mulai'])
          : null,
      tanggalSelesai: kontrak?['tgl_selesai'] != null
          ? _parseDate(kontrak!['tgl_selesai'])
          : null,
      dokumenKontrakPath: kontrak?['file_kontrak']?.toString(),
      uploadedDocument: uploadedDoc,
      catatanTeknis: (req?['catatan_pelanggan'] ?? kontrak?['catatan'] ?? '')
          .toString(),
      items: items,
      penawaran: penawaranDto,
      addendums: addendums,
      activityLogs: logs,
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
        l.contains('kalah')) {
      return ContractStatus.dibatalkan;
    }
    if (k.contains('selesai') || r.contains('selesai')) {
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
        r.contains('setuju') ||
        l.contains('disetujui') ||
        l.contains('menang')) {
      return ContractStatus.kontrak;
    }
    if (r.contains('tawar') ||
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

    if (inv == 'lunas' || inv == 'paid' || det == 'terverifikasi') {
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
      return raw.toLowerCase().contains('dp') ? 'DP 50%' : 'Pelunasan';
    }
    final lower = raw.toLowerCase();
    if (lower.contains('3')) return 'Triwulan';
    if (lower.contains('6')) return 'Semesteran';
    if (lower.contains('muka') || lower.contains('lunas')) return 'Lunas di Muka';
    return 'Bulanan';
  }

  String _normalizePhone(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    if (trimmed.startsWith('+62') || trimmed.startsWith('0')) return trimmed;
    return '+62 $trimmed';
  }

  String _sanitizeFileName(String raw) {
    return raw.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
  }

  String _mimeTypeForFileName(String name) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.pdf')) return 'application/pdf';
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  int _uuidToIntId(String uuid) => uuid.hashCode.abs() & 0x7FFFFFFF;

  int _toInt(dynamic value, {int fallback = 0}) {
    if (value == null) return fallback;
    if (value is int) return value;
    if (value is num) return value.round();
    final parsedNum = num.tryParse(value.toString().trim());
    return parsedNum?.round() ?? fallback;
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

  String _friendlyAuthMessage(AuthException e) {
    final lower = e.message.toLowerCase();
    final code = (e.code ?? '').toLowerCase();
    if (code == 'over_email_send_rate_limit' ||
        lower.contains('email rate limit exceeded')) {
      return 'Batas kirim email Supabase tercapai (maks. 2 email/jam pada SMTP bawaan). Tunggu 1 jam atau aktifkan Custom SMTP di Dashboard Supabase.';
    }
    if (code == 'email_address_not_authorized' ||
        lower.contains('not authorized')) {
      return 'Email tujuan belum diizinkan pada SMTP bawaan Supabase. Gunakan Custom SMTP di Dashboard Supabase untuk mengirim ke alamat email ini.';
    }
    if (lower.contains('for security purposes, you can only request this after')) {
      return 'Mohon tunggu 60 detik sebelum mengirim ulang kode verifikasi.';
    }
    if (lower.contains('invalid login credentials')) {
      return 'Email atau kata sandi salah. Periksa kembali kredensial Anda.';
    }
    if (lower.contains('email not confirmed')) {
      return 'Email belum dikonfirmasi. Cek kotak masuk atau folder Spam Gmail Anda terlebih dahulu.';
    }
    if (lower.contains('user already registered')) {
      return 'Email tersebut sudah terdaftar. Silakan masuk ke akun Anda.';
    }
    if (lower.contains('token has expired') || lower.contains('invalid')) {
      return 'Kode OTP tidak valid atau sudah kedaluwarsa.';
    }
    if (lower.contains('rate limit') || lower.contains('too many')) {
      return 'Terlalu banyak percobaan. Tunggu sebentar lalu coba lagi.';
    }
    return e.message;
  }

  String _friendlyPostgrestMessage(PostgrestException e) {
    if (e.code == '23505') {
      return 'Data duplikat terdeteksi. Pastikan kode atau email belum dipakai.';
    }
    if (e.code == '42501') {
      return 'Akses ditolak oleh kebijakan keamanan data (RLS).';
    }
    return e.message;
  }
}

