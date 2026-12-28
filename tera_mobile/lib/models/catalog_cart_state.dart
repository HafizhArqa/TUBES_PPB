import 'package:flutter/material.dart';
import '../core/api/api_models.dart' as api;
import '../utils/currency_formatter.dart';
import 'cart_models.dart';
import 'unit_model.dart';

/// State mandiri khusus Modul 3 (Katalog Unit, Keranjang Sewa & Pengajuan B2B).
/// Data PIC, Perusahaan Mitra, dan Katalog disinkronkan dari Supabase saat login.
class CatalogCartState extends ChangeNotifier {
  static final CatalogCartState instance = CatalogCartState._internal();
  CatalogCartState._internal();

  // PIC & notifikasi sinkron dengan data akun aktif
  String picName = 'Jack Karabiner';
  String picWhatsapp = '+62 812-9876-5432';
  int unreadNotificationCount = 3;
  int? activeRemotePelangganId;
  bool isSyncedWithBackend = false;

  String get initials {
    final parts = picName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return 'JK';
    if (parts.length == 1) return parts[0].substring(0, 1).toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  // Perusahaan mitra terdaftar otomatis dari akun/profil B2B (tidak dipilih manual di keranjang)
  CompanyEntity registeredCompany = CompanyEntity(
    idPelanggan: 'PLG-001',
    namaPerusahaan: 'PT Karya Nusantara Mandiri',
    npwp: '01.234.567.8-901.000',
    telepon: '(021) 5299-4400',
    alamat:
        'Gedung Cyber 2 Tower Lt. 14, Jl. H.R. Rasuna Said, Jakarta Selatan 12950',
  );

  CompanyEntity get activeCompany => registeredCompany;
  String get companyName => registeredCompany.namaPerusahaan;
  List<String> get missingProfileFields =>
      registeredCompany.missingProfileFields;
  bool get isProfileComplete => registeredCompany.isProfileComplete;

  // Katalog perangkat TERA (default lokal untuk offline/test, diganti data Supabase saat live)
  List<UnitModel> catalogUnits = List<UnitModel>.from(defaultCatalogUnits);

  // Keranjang awal (5x CP1660 + 2x RD988S = Rp 5.950.000/bln -> Rp 71.400.000 / 12 bln)
  final List<CartItem> cartItems = [
    CartItem(unit: defaultCatalogUnits[0], quantity: 5),
    CartItem(unit: defaultCatalogUnits[2], quantity: 2),
  ];

  // Riwayat pengajuan terkirim di sesi ini
  final List<RentalRequestRecord> submittedRequests = [];
  int _rfqSequence = 5;

  /// Jumlah model berbeda di keranjang (untuk badge keranjang).
  int get cartCount => cartItems.length;

  /// Total unit fisik keseluruhan di keranjang.
  int get totalCartUnits =>
      cartItems.fold(0, (sum, item) => sum + item.quantity);

  int get cartMonthlySubtotal =>
      cartItems.fold(0, (sum, item) => sum + item.monthlySubtotal);

  int get cartBuySubtotal =>
      cartItems.fold(0, (sum, item) => sum + item.buySubtotal);

  int quantityInCart(String unitId) {
    final idx = cartItems.indexWhere((item) => item.unit.id == unitId);
    return idx == -1 ? 0 : cartItems[idx].quantity;
  }

  bool addUnitToCart(UnitModel unit, {int quantity = 1}) {
    if (quantity <= 0 || unit.stock <= 0) return false;
    final idx = cartItems.indexWhere((item) => item.unit.id == unit.id);
    if (idx != -1) {
      final currentQty = cartItems[idx].quantity;
      if (currentQty >= unit.stock) return false;
      cartItems[idx].quantity = (currentQty + quantity).clamp(1, unit.stock);
    } else {
      cartItems.add(
        CartItem(unit: unit, quantity: quantity.clamp(1, unit.stock)),
      );
    }
    notifyListeners();
    return true;
  }

  bool updateCartQuantity(String unitId, int newQuantity) {
    final idx = cartItems.indexWhere((item) => item.unit.id == unitId);
    if (idx == -1) return false;
    final item = cartItems[idx];
    if (newQuantity <= 0) {
      cartItems.removeAt(idx);
      notifyListeners();
      return true;
    }
    if (newQuantity > item.unit.stock) return false;
    item.quantity = newQuantity;
    notifyListeners();
    return true;
  }

  void removeFromCart(String unitId) {
    final before = cartItems.length;
    cartItems.removeWhere((item) => item.unit.id == unitId);
    if (cartItems.length != before) {
      notifyListeners();
    }
  }

  void clearCart() {
    if (cartItems.isEmpty) return;
    cartItems.clear();
    notifyListeners();
  }

  String buildWhatsappPreview({
    required TransactionScheme scheme,
    required int durationMonths,
    required String paymentPlan,
    required String siteLocation,
    required String technicalNotes,
  }) {
    final lines = <String>[
      'Halo Admin PT Utama Telekomindo (TERA),',
      'Saya ingin mengajukan permohonan *${scheme.title}*',
      '',
      '*Data Perusahaan:*',
      '• Perusahaan: ${registeredCompany.namaPerusahaan}',
      '• NPWP: ${registeredCompany.npwp.isEmpty ? "-" : registeredCompany.npwp}',
      '• PIC: $picName ($picWhatsapp)',
      '',
      '*Daftar Perangkat (${cartItems.length} Model / $totalCartUnits Unit):*',
    ];

    for (var i = 0; i < cartItems.length; i++) {
      final item = cartItems[i];
      final priceText = scheme == TransactionScheme.kontrakSewa
          ? '${TeraFormatter.rupiah(item.monthlySubtotal)}/bln'
          : TeraFormatter.rupiah(item.buySubtotal);
      lines.add(
        '${i + 1}. ${item.unit.name} (${item.unit.sku}) × ${item.quantity} unit — $priceText',
      );
    }

    final estTotal = scheme == TransactionScheme.kontrakSewa
        ? cartMonthlySubtotal * durationMonths
        : cartBuySubtotal;

    lines.addAll([
      '',
      '*Detail Skema & Site:*',
      '• Skema: ${scheme.title}',
      if (scheme == TransactionScheme.kontrakSewa)
        '• Durasi Sewa: $durationMonths Bulan',
      '• Skema Bayar: $paymentPlan',
      '• Lokasi Site: ${siteLocation.trim().isEmpty ? "-" : siteLocation.trim()}',
      if (technicalNotes.trim().isNotEmpty)
        '• Catatan Teknis: ${technicalNotes.trim()}',
      '• Estimasi Total: ${TeraFormatter.rupiah(estTotal)} (OTC ditentukan Admin)',
      '',
      'Mohon dibantu untuk pembuatan penawaran resmi. Terima kasih.',
    ]);

    return lines.join('\n');
  }

  RentalRequestRecord submitRentalRequest({
    required TransactionScheme scheme,
    required int durationMonths,
    required String paymentPlan,
    required String siteLocation,
    required String technicalNotes,
  }) {
    final now = DateTime.now();
    final code = TeraFormatter.generateRfqCode(now, _rfqSequence++);
    final snapshotItems = cartItems
        .map((e) => CartItem(unit: e.unit, quantity: e.quantity))
        .toList(growable: false);

    final estimatedMonthly = scheme == TransactionScheme.kontrakSewa
        ? cartMonthlySubtotal
        : 0;
    final estimatedTotal = scheme == TransactionScheme.kontrakSewa
        ? cartMonthlySubtotal * durationMonths
        : cartBuySubtotal;

    final waMessage = buildWhatsappPreview(
      scheme: scheme,
      durationMonths: durationMonths,
      paymentPlan: paymentPlan,
      siteLocation: siteLocation,
      technicalNotes: technicalNotes,
    );

    final record = RentalRequestRecord(
      requestCode: code,
      createdAt: now,
      company: CompanyEntity(
        idPelanggan: registeredCompany.idPelanggan,
        namaPerusahaan: registeredCompany.namaPerusahaan,
        npwp: registeredCompany.npwp,
        telepon: registeredCompany.telepon,
        alamat: registeredCompany.alamat,
      ),
      scheme: scheme,
      durationMonths: durationMonths,
      paymentPlan: paymentPlan,
      siteLocation: siteLocation.trim(),
      technicalNotes: technicalNotes.trim(),
      items: snapshotItems,
      estimatedMonthly: estimatedMonthly,
      estimatedTotal: estimatedTotal,
      whatsappMessage: waMessage,
    );

    submittedRequests.insert(0, record);
    cartItems.clear();
    notifyListeners();
    return record;
  }

  /// Sinkronisasi data perusahaan, PIC, dan katalog dari backend Supabase.
  void syncFromBackend({
    required api.AuthSessionDto session,
    api.PelangganDto? activeCompany,
    List<api.UnitDto>? units,
    int? unreadNotifCount,
    bool resetCartOnCompanyChange = false,
  }) {
    final company = activeCompany ??
        session.companies
            .where((c) => c.idPelanggan == session.activePelangganId)
            .firstOrNull;

    final switchedCompany = activeRemotePelangganId != null &&
        company != null &&
        activeRemotePelangganId != company.idPelanggan;

    picName = session.user.nama.isNotEmpty ? session.user.nama : 'Mitra TERA';
    picWhatsapp = session.user.telepon.isNotEmpty
        ? session.user.telepon
        : (company?.telepon ?? '');
    if (unreadNotifCount != null) {
      unreadNotificationCount = unreadNotifCount;
    }

    if (company != null) {
      activeRemotePelangganId = company.idPelanggan;
      registeredCompany = CompanyEntity(
        idPelanggan: 'PLG-${company.idPelanggan}',
        namaPerusahaan: company.namaPerusahaan,
        npwp: company.npwp,
        telepon: company.telepon.isNotEmpty
            ? company.telepon
            : company.teleponKantor,
        alamat: company.alamat,
      );
    }

    if (units != null && units.isNotEmpty) {
      final total = units.length;
      final mapped = <UnitModel>[
        for (var i = 0; i < total; i++)
          UnitModel.fromDto(units[i], releaseOrder: total - i),
      ];
      catalogUnits = mapped;

      // On first sync from live Supabase, clear initial demo cart items so live cart starts clean
      // (or on company switch so Multi-PT isolation stays strict).
      if (!isSyncedWithBackend || switchedCompany || resetCartOnCompanyChange) {
        cartItems.clear();
      } else {
        // Refresh existing cart items with latest stock & prices from Supabase.
        final byId = <String, UnitModel>{for (final u in mapped) u.id: u};
        cartItems.removeWhere((c) => !byId.containsKey(c.unit.id));
        for (var i = 0; i < cartItems.length; i++) {
          final latest = byId[cartItems[i].unit.id]!;
          final clampedQty = cartItems[i].quantity.clamp(1, latest.stock > 0 ? latest.stock : 1);
          cartItems[i] = CartItem(unit: latest, quantity: clampedQty);
        }
      }
    }

    isSyncedWithBackend = true;
    notifyListeners();
  }

  /// Konversi item keranjang saat ini ke list DTO untuk dikirim ke `SupabaseTeraRepository`.
  List<api.CartItemDto> toCartItemDtos() {
    return cartItems.map((item) {
      return api.CartItemDto(
        unit: api.UnitDto(
          idUnit: item.unit.remoteId ?? 0,
          kodeUnit: item.unit.sku,
          namaUnit: item.unit.name,
          kategori: item.unit.displayCategory,
          merk: item.unit.brand,
          hargaSewaBulanan: item.unit.monthlyPrice,
          hargaBeli: item.unit.buyPrice,
          stokTersedia: item.unit.stock,
          imageUrl: item.unit.imageUrl,
        ),
        qty: item.quantity,
      );
    }).toList();
  }

  /// Records a submitted remote request locally and empties the cart.
  RentalRequestRecord recordRemoteSubmission({
    required String requestCode,
    required TransactionScheme scheme,
    required int durationMonths,
    required String paymentPlan,
    required String siteLocation,
    required String technicalNotes,
  }) {
    final now = DateTime.now();
    final snapshotItems = cartItems
        .map((e) => CartItem(unit: e.unit, quantity: e.quantity))
        .toList(growable: false);
    final estimatedMonthly =
        scheme == TransactionScheme.kontrakSewa ? cartMonthlySubtotal : 0;
    final estimatedTotal = scheme == TransactionScheme.kontrakSewa
        ? cartMonthlySubtotal * durationMonths
        : cartBuySubtotal;
    final waMessage = buildWhatsappPreview(
      scheme: scheme,
      durationMonths: durationMonths,
      paymentPlan: paymentPlan,
      siteLocation: siteLocation,
      technicalNotes: technicalNotes,
    );
    final record = RentalRequestRecord(
      requestCode: requestCode,
      createdAt: now,
      company: CompanyEntity(
        idPelanggan: registeredCompany.idPelanggan,
        namaPerusahaan: registeredCompany.namaPerusahaan,
        npwp: registeredCompany.npwp,
        telepon: registeredCompany.telepon,
        alamat: registeredCompany.alamat,
      ),
      scheme: scheme,
      durationMonths: durationMonths,
      paymentPlan: paymentPlan,
      siteLocation: siteLocation.trim(),
      technicalNotes: technicalNotes.trim(),
      items: snapshotItems,
      estimatedMonthly: estimatedMonthly,
      estimatedTotal: estimatedTotal,
      whatsappMessage: waMessage,
    );
    submittedRequests.insert(0, record);
    cartItems.clear();
    notifyListeners();
    return record;
  }

  /// Sinkronisasi ulang data perusahaan (berguna saat integrasi atau pengujian).
  void updateRegisteredCompany({
    required String namaPerusahaan,
    required String npwp,
    required String telepon,
    required String alamat,
  }) {
    registeredCompany
      ..namaPerusahaan = namaPerusahaan
      ..npwp = npwp
      ..telepon = telepon
      ..alamat = alamat;
    notifyListeners();
  }

  void resetDefaults() {
    isSyncedWithBackend = false;
    activeRemotePelangganId = null;
    picName = 'Jack Karabiner';
    picWhatsapp = '+62 812-9876-5432';
    unreadNotificationCount = 3;
    catalogUnits = List<UnitModel>.from(defaultCatalogUnits);
    registeredCompany = CompanyEntity(
      idPelanggan: 'PLG-001',
      namaPerusahaan: 'PT Karya Nusantara Mandiri',
      npwp: '01.234.567.8-901.000',
      telepon: '(021) 5299-4400',
      alamat:
          'Gedung Cyber 2 Tower Lt. 14, Jl. H.R. Rasuna Said, Jakarta Selatan 12950',
    );
    cartItems
      ..clear()
      ..addAll([
        CartItem(unit: defaultCatalogUnits[0], quantity: 5),
        CartItem(unit: defaultCatalogUnits[2], quantity: 2),
      ]);
    submittedRequests.clear();
    notifyListeners();
  }
}
