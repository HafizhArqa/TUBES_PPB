import 'package:flutter/foundation.dart';

import '../api/api_models.dart';
import '../api/tera_repository.dart';

/// Global Multi-PT B2B company context (`companyStore`) shared across Modules 2-4.
///
/// Enforces Golden Rules #1 (Multi-PT isolation via [activePelanggan]) and
/// #2 (4 mandatory B2B profile fields: `nama_perusahaan`, `npwp`, `telepon`, `alamat`).
class CompanyStore extends ChangeNotifier {
  CompanyStore({required this._repository});

  final TeraRepository _repository;

  PelangganDto? _activePelanggan;
  List<PelangganDto> _companies = const <PelangganDto>[];
  bool _isSwitching = false;
  bool _hasActiveUnpaidBills = false;
  int _contextVersion = 0;

  PelangganDto? get activePelanggan => _activePelanggan;
  List<PelangganDto> get companies => List<PelangganDto>.unmodifiable(_companies);
  bool get isSwitching => _isSwitching;
  bool get hasActiveUnpaidBills => _hasActiveUnpaidBills;

  /// Increments every time the active company switches or its profile updates,
  /// enabling screens across Modules 2, 3, and 4 to refresh isolated data.
  int get contextVersion => _contextVersion;

  /// Exact list of missing mandatory B2B field keys among:
  /// `nama_perusahaan`, `npwp`, `telepon`, `alamat`.
  List<String> get missingProfileFields {
    final active = _activePelanggan;
    if (active == null) {
      return PelangganDto.requiredB2bFields;
    }
    return active.missingProfileFields;
  }

  /// Human-readable Indonesian labels for each missing mandatory B2B field.
  List<String> get missingProfileLabels {
    return missingProfileFields.map(_labelForField).toList();
  }

  /// True only when all 4 mandatory B2B fields are populated on [activePelanggan].
  bool get isProfileComplete =>
      _activePelanggan != null && _activePelanggan!.isProfileComplete;

  int get completedFieldCount => _activePelanggan?.completedProfileCount ?? 0;

  int get profileCompletionPercent =>
      _activePelanggan?.profileCompletionPercent ?? 0;

  double get profileCompletionProgress => completedFieldCount / 4.0;

  /// Golden Rule #2: Official Mandiri/BCA bank accounts are displayed ONLY
  /// when the active PT has completed all 4 B2B fields AND has active unpaid bills.
  bool get canShowOfficialBankAccounts =>
      isProfileComplete && _hasActiveUnpaidBills;

  /// Loads initial companies from an [AuthSessionDto].
  void hydrateFromSession(AuthSessionDto session) {
    _companies = List<PelangganDto>.from(session.companies);
    if (_companies.isEmpty) {
      _activePelanggan = null;
    } else {
      _activePelanggan = _companies.firstWhere(
        (c) => c.idPelanggan == session.activePelangganId,
        orElse: () => _companies.first,
      );
    }
    _contextVersion++;
    notifyListeners();
  }

  /// Updates whether the active PT currently has unpaid active invoices.
  void setHasActiveUnpaidBills(bool hasUnpaid) {
    if (_hasActiveUnpaidBills == hasUnpaid) return;
    _hasActiveUnpaidBills = hasUnpaid;
    notifyListeners();
  }

  /// Golden Rule #1: Switches the active B2B company entity (`POST /pelanggan/switch-perusahaan`).
  Future<PelangganDto> switchCompany(int idPelanggan) async {
    if (_activePelanggan?.idPelanggan == idPelanggan) {
      return _activePelanggan!;
    }

    _isSwitching = true;
    notifyListeners();

    try {
      final selected = await _repository.switchPerusahaan(idPelanggan);
      _activePelanggan = selected;
      final idx = _companies.indexWhere((c) => c.idPelanggan == idPelanggan);
      if (idx >= 0) {
        _companies[idx] = selected;
      } else {
        _companies = <PelangganDto>[..._companies, selected];
      }
      _contextVersion++;
      return selected;
    } finally {
      _isSwitching = false;
      notifyListeners();
    }
  }

  /// Updates the active company's B2B profile fields (`PATCH /profile`).
  Future<PelangganDto> updateActiveCompanyProfile({
    required String namaPerusahaan,
    required String npwp,
    required String telepon,
    required String alamat,
    String teleponKantor = '',
  }) async {
    final active = _activePelanggan;
    if (active == null) {
      throw const ApiException(
        message: 'Tidak ada perusahaan aktif yang dipilih.',
        statusCode: 400,
      );
    }
    final updated = await _repository.updateCompanyProfile(
      idPelanggan: active.idPelanggan,
      namaPerusahaan: namaPerusahaan,
      npwp: npwp,
      telepon: telepon,
      alamat: alamat,
      teleponKantor: teleponKantor,
    );
    _activePelanggan = updated;
    final idx = _companies.indexWhere(
      (c) => c.idPelanggan == updated.idPelanggan,
    );
    if (idx >= 0) {
      _companies[idx] = updated;
    }
    _contextVersion++;
    notifyListeners();
    return updated;
  }

  /// Registers a new company entity (e.g., from Module 3 checkout flow) and activates it.
  Future<PelangganDto> addCompany({
    required String namaPerusahaan,
    required String npwp,
    required String picNama,
    required String telepon,
    required String alamat,
    String teleponKantor = '',
    bool activateImmediately = true,
  }) async {
    final created = await _repository.createCompanyProfile(
      namaPerusahaan: namaPerusahaan,
      npwp: npwp,
      picNama: picNama,
      telepon: telepon,
      alamat: alamat,
      teleponKantor: teleponKantor,
    );
    _companies = <PelangganDto>[..._companies, created];
    if (activateImmediately) {
      await _repository.switchPerusahaan(created.idPelanggan);
      _activePelanggan = created;
      _hasActiveUnpaidBills = false;
    }
    _contextVersion++;
    notifyListeners();
    return created;
  }

  /// Clears company state on logout so no tenant data leaks across sessions.
  void clear() {
    _activePelanggan = null;
    _companies = const <PelangganDto>[];
    _hasActiveUnpaidBills = false;
    _isSwitching = false;
    _contextVersion++;
    notifyListeners();
  }

  static String _labelForField(String key) {
    return switch (key) {
      'nama_perusahaan' => 'Nama Perusahaan (PT/CV)',
      'npwp' => 'Nomor NPWP',
      'telepon' => 'Nomor WhatsApp / Telepon',
      'alamat' => 'Alamat Kantor & Site',
      _ => key,
    };
  }
}
