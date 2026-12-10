import 'package:flutter/material.dart';
import '../utils/currency_formatter.dart';
import 'cart_models.dart';
import 'unit_model.dart';

/// State mandiri khusus Modul 3 (Katalog Unit, Keranjang Sewa & Pengajuan B2B).
class CatalogCartState extends ChangeNotifier {
  static final CatalogCartState instance = CatalogCartState._internal();
  CatalogCartState._internal();

  // PIC aktif (sinkron dengan data klien B2B)
  final String picName = 'Jack Karabiner';
  final String picWhatsapp = '+62 812-9876-5432';

  String get initials {
    final parts = picName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return 'JK';
    if (parts.length == 1) return parts[0].substring(0, 1).toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  // Daftar entitas perusahaan B2B (multi-PT)
  final List<CompanyEntity> companies = [
    CompanyEntity(
      idPelanggan: 'PLG-001',
      namaPerusahaan: 'PT Karya Nusantara Mandiri',
      npwp: '01.234.567.8-901.000',
      telepon: '(021) 5299-4400',
      alamat:
          'Gedung Cyber 2 Tower Lt. 14, Jl. H.R. Rasuna Said, Jakarta Selatan 12950',
    ),
    CompanyEntity(
      idPelanggan: 'PLG-002',
      namaPerusahaan: 'CV Nusantara Proyek Mandiri',
      npwp: '',
      telepon: '+62 812-9876-5432',
      alamat: '',
    ),
  ];

  int _activeCompanyIndex = 0;

  CompanyEntity get activeCompany => companies[_activeCompanyIndex];
  String get companyName => activeCompany.namaPerusahaan;
  List<String> get missingProfileFields => activeCompany.missingProfileFields;
  bool get isProfileComplete => activeCompany.isProfileComplete;

  // Katalog 12 model perangkat TERA
  final List<UnitModel> catalogUnits = List<UnitModel>.unmodifiable(
    defaultCatalogUnits,
  );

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

  void switchCompany(String idPelanggan) {
    final idx = companies.indexWhere((c) => c.idPelanggan == idPelanggan);
    if (idx != -1 && idx != _activeCompanyIndex) {
      _activeCompanyIndex = idx;
      notifyListeners();
    }
  }

  void updateActiveCompany({
    required String namaPerusahaan,
    required String npwp,
    required String telepon,
    required String alamat,
  }) {
    activeCompany
      ..namaPerusahaan = namaPerusahaan
      ..npwp = npwp
      ..telepon = telepon
      ..alamat = alamat;
    notifyListeners();
  }

  CompanyEntity addCompany({
    required String namaPerusahaan,
    required String npwp,
    required String telepon,
    required String alamat,
    bool setActive = true,
  }) {
    final entity = CompanyEntity(
      idPelanggan: 'PLG-${(companies.length + 1).toString().padLeft(3, '0')}',
      namaPerusahaan: namaPerusahaan,
      npwp: npwp,
      telepon: telepon,
      alamat: alamat,
    );
    companies.add(entity);
    if (setActive) {
      _activeCompanyIndex = companies.length - 1;
    }
    notifyListeners();
    return entity;
  }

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
      '• Perusahaan: ${activeCompany.namaPerusahaan}',
      '• NPWP: ${activeCompany.npwp.isEmpty ? "-" : activeCompany.npwp}',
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
        idPelanggan: activeCompany.idPelanggan,
        namaPerusahaan: activeCompany.namaPerusahaan,
        npwp: activeCompany.npwp,
        telepon: activeCompany.telepon,
        alamat: activeCompany.alamat,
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

  void resetDefaults() {
    _activeCompanyIndex = 0;
    companies[1]
      ..namaPerusahaan = 'CV Nusantara Proyek Mandiri'
      ..npwp = ''
      ..telepon = '+62 812-9876-5432'
      ..alamat = '';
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
