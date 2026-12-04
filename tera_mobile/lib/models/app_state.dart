import 'package:flutter/material.dart';
import '../utils/currency_formatter.dart';
import 'cart_models.dart';
import 'unit_model.dart';

enum NotificationType { offer, invoice, sla }

class NotificationItem {
  final String id;
  final NotificationType type;
  final String badgeTitle;
  final String title;
  final String summary;
  final String timeAgo;
  final String docCode;
  final String actionLabel;
  bool isRead;

  // Detail fields for NotificationDetailScreen
  final Map<String, String> details;
  final String note;

  NotificationItem({
    required this.id,
    required this.type,
    required this.badgeTitle,
    required this.title,
    required this.summary,
    required this.timeAgo,
    required this.docCode,
    required this.actionLabel,
    required this.details,
    required this.note,
    this.isRead = false,
  });

  // Computed getter agar aman saat Hot Reload (tidak pernah null)
  String get dateGroup {
    final t = timeAgo.toLowerCase();
    if (t.contains('m lalu') ||
        t.contains('j lalu') ||
        t.contains('hari ini') ||
        t.contains('baru saja')) {
      return 'HARI INI';
    }
    if (t.contains('kemarin')) {
      return 'KEMARIN';
    }
    return 'MINGGU INI';
  }
}

class AppState extends ChangeNotifier {
  // Singleton instance agar state sinkron antara Beranda, Notifikasi, dan Profil
  static final AppState instance = AppState._internal();
  AppState._internal();

  // --- Data PIC ---
  String picName = 'Jack Karabiner';
  String username = 'jack.karabiner';
  String picEmail = 'jack.karabiner@karyanusantara.co.id';
  String picWhatsapp = '+62 812-9876-5432';

  // --- Data Perusahaan (Multi-PT sesuai kontrak companyStore) ---
  final List<CompanyEntity> companies = [
    CompanyEntity(
      idPelanggan: 'PLG-001',
      namaPerusahaan: 'PT Karya Nusantara Mandiri',
      npwp: '01.234.567.8-901.000',
      telepon: '(021) 5299-4400',
      alamat:
          'Gedung Cyber 2 Tower Lt. 14, Jl. H.R. Rasuna Said Blok X-5 Kav. 13, Jakarta Selatan 12950',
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

  // Getter kompatibel dengan seluruh layar Modul 2 (Home, Profil, Dialog)
  String get companyName => activeCompany.namaPerusahaan;
  String get companyNpwp => activeCompany.npwp;
  String get companyAddress => activeCompany.alamat;
  String get companyPhone => activeCompany.telepon;
  List<String> get missingProfileFields => activeCompany.missingProfileFields;
  bool get isProfileComplete => activeCompany.isProfileComplete;

  // --- Katalog Unit, Wishlist, Keranjang & Pengajuan (Modul 3) ---
  final List<UnitModel> catalogUnits = List<UnitModel>.unmodifiable(
    defaultCatalogUnits,
  );

  final Set<String> wishlistUnitIds = {'unit-01', 'unit-03'};

  final List<CartItem> cartItems = [
    CartItem(unit: defaultCatalogUnits[0], quantity: 5), // CP1660 UHF x5
    CartItem(unit: defaultCatalogUnits[2], quantity: 2), // RD988S UHF x2
  ];

  final List<RentalRequestRecord> submittedRequests = [];

  int _rfqSequence = 5;

  /// Jumlah model berbeda di keranjang (sinkron dengan badge Bottom Nav).
  int get cartCount => cartItems.length;

  /// Total keseluruhan unit fisik di keranjang.
  int get totalCartUnits =>
      cartItems.fold(0, (sum, item) => sum + item.quantity);

  int get cartMonthlySubtotal =>
      cartItems.fold(0, (sum, item) => sum + item.monthlySubtotal);

  int get cartBuySubtotal =>
      cartItems.fold(0, (sum, item) => sum + item.buySubtotal);

  int get wishlistCount => wishlistUnitIds.length;

  // --- Data Notifikasi ---
  final List<NotificationItem> notifications = [
    NotificationItem(
      id: 'notif-1',
      type: NotificationType.offer,
      badgeTitle: 'Penawaran Diperbarui',
      title: 'Penawaran Sewa TERA/KONT/202611/0002',
      summary:
          'Admin memperbarui penawaran TERA/KONT/202611/0002 dengan diskon sewa volume 10%.',
      timeAgo: '10m lalu',
      docCode: 'TERA/KONT/202611/0002',
      actionLabel: 'Lihat Detail',
      isRead: false,
      details: {
        'No. Penawaran': 'TERA/KONT/202611/0002',
        'Perangkat': '5x Radio HT Motorola CP1660 (UHF)',
        'Lokasi Site': 'Site Jakarta Selatan',
        'Durasi Sewa': '12 Bulan',
        'Diskon Volume': '10% (Korporasi)',
        'Total Penawaran': 'Rp 27.000.000',
      },
      note:
          'Harga sudah termasuk layanan perawatan berkala dan garansi unit pengganti 1x24 jam (SLA 99.6%).',
    ),
    NotificationItem(
      id: 'notif-2',
      type: NotificationType.invoice,
      badgeTitle: 'Tagihan Terdekat • H-3',
      title: 'Jatuh Tempo Invoice INV/202611/0014',
      summary: 'INV/202611/0014 jatuh tempo 30 Nov • Rp 2.137.500.',
      timeAgo: '2j lalu',
      docCode: 'INV/202611/0014',
      actionLabel: 'Bayar Sekarang',
      isRead: false,
      details: {
        'No. Invoice': 'INV/202611/0014',
        'Kontrak Terkait': 'TERA/KONT/202611/0002',
        'Periode Tagihan': 'November 2026 (Angsuran ke-4)',
        'Jatuh Tempo': '30 November 2026 (H-3)',
        'Subtotal + PPN 11%': 'Rp 2.137.500',
        'Status': 'Menunggu Pembayaran',
      },
      note:
          'Silakan lakukan konfirmasi pembayaran sebelum tanggal jatuh tempo agar layanan perangkat tetap aktif tanpa kendala.',
    ),
    NotificationItem(
      id: 'notif-3',
      type: NotificationType.sla,
      badgeTitle: 'Progres SLA-202611-004',
      title: 'Pengiriman Unit Pengganti ke Site Jakarta',
      summary:
          'Unit pengganti dikirim ke Site Jakarta via kurir instan untuk tiket SLA-202611-004.',
      timeAgo: 'Kemarin',
      docCode: 'SLA-202611-004',
      actionLabel: 'Pantau SLA',
      isRead: false,
      details: {
        'No. Tiket SLA': 'SLA-202611-004',
        'Unit Pengganti': '1x Radio HT Motorola CP1660 (Cadangan)',
        'Tujuan': 'Site Jakarta • Gedung Cyber 2 Lt. 14',
        'Metode Kirim': 'Kurir Instan TERA Express',
        'PIC Penerima': 'Jack Karabiner',
        'Estimasi Tiba': 'Hari ini, 14.30 WIB',
      },
      note:
          'Teknisi kami telah melakukan kalibrasi frekuensi UHF sesuai channel eksisting perusahaan Anda sebelum pengiriman.',
    ),
    NotificationItem(
      id: 'notif-4',
      type: NotificationType.offer,
      badgeTitle: 'Pengajuan RFQ Diterima',
      title: 'Pengajuan Repeater TERA/RFQ/202611/0004',
      summary:
          'Pengajuan sewa 2x Repeater Hytera RD988S UHF untuk Site Bekasi sedang menunggu review Anda.',
      timeAgo: '3 hari lalu',
      docCode: 'TERA/RFQ/202611/0004',
      actionLabel: 'Lihat Detail',
      isRead: true,
      details: {
        'No. Pengajuan': 'TERA/RFQ/202611/0004',
        'Perangkat': '2x Repeater Hytera RD988S 50W Tier II',
        'Lokasi Site': 'Site Bekasi',
        'Durasi Sewa': '24 Bulan',
        'Total Penawaran': 'Rp 44.400.000',
      },
      note:
          'Silakan tinjau rincian penawaran repeater dan konfirmasi agar jadwal instalasi teknisi dapat segera diatur.',
    ),
    NotificationItem(
      id: 'notif-5',
      type: NotificationType.invoice,
      badgeTitle: 'Pembayaran Terverifikasi',
      title: 'Pelunasan Invoice INV/202610/0009',
      summary:
          'Pembayaran tagihan periode Oktober 2026 sebesar Rp 2.137.500 telah diverifikasi oleh tim finance.',
      timeAgo: '5 hari lalu',
      docCode: 'INV/202610/0009',
      actionLabel: 'Lihat Detail',
      isRead: true,
      details: {
        'No. Invoice': 'INV/202610/0009',
        'Kontrak Terkait': 'TERA/KONT/202611/0002',
        'Periode Tagihan': 'Oktober 2026 (Angsuran ke-3)',
        'Subtotal + PPN 11%': 'Rp 2.137.500',
        'Status': 'Lunas & Terverifikasi',
      },
      note:
          'Terima kasih atas pembayaran tepat waktu. Faktur pajak elektronik dapat diminta melalui Pusat Bantuan.',
    ),
  ];

  int get unreadNotificationCount =>
      notifications.where((n) => !n.isRead).length;

  String get initials {
    final parts = picName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return 'JK';
    if (parts.length == 1) return parts[0].substring(0, 1).toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  void updatePicInfo({
    required String name,
    required String newUsername,
    required String email,
    required String whatsapp,
  }) {
    picName = name;
    username = newUsername;
    picEmail = email;
    picWhatsapp = whatsapp;
    notifyListeners();
  }

  void updateCompanyInfo({
    required String name,
    required String npwp,
    required String address,
    required String phone,
  }) {
    activeCompany.namaPerusahaan = name;
    activeCompany.npwp = npwp;
    activeCompany.alamat = address;
    activeCompany.telepon = phone;
    notifyListeners();
  }

  void switchCompany(String idPelanggan) {
    final idx = companies.indexWhere((c) => c.idPelanggan == idPelanggan);
    if (idx != -1 && idx != _activeCompanyIndex) {
      _activeCompanyIndex = idx;
      notifyListeners();
    }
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

  void markNotificationAsRead(String id) {
    final index = notifications.indexWhere((n) => n.id == id);
    if (index != -1 && !notifications[index].isRead) {
      notifications[index].isRead = true;
      notifyListeners();
    }
  }

  void markAllNotificationsAsRead() {
    for (final item in notifications) {
      item.isRead = true;
    }
    notifyListeners();
  }

  /// Kompatibel dengan aksi "Tambah Sewa" dari Beranda (Modul 2).
  void addToCart() {
    addUnitToCart(catalogUnits.first, quantity: 1);
  }

  int quantityInCart(String unitId) {
    final idx = cartItems.indexWhere((item) => item.unit.id == unitId);
    return idx == -1 ? 0 : cartItems[idx].quantity;
  }

  /// Menambahkan unit ke keranjang dengan validasi stok tersedia.
  /// Mengembalikan `true` jika berhasil ditambah, `false` jika melebihi stok.
  bool addUnitToCart(UnitModel unit, {int quantity = 1}) {
    if (quantity <= 0 || unit.stock <= 0) return false;
    final idx = cartItems.indexWhere((item) => item.unit.id == unit.id);
    if (idx != -1) {
      final currentQty = cartItems[idx].quantity;
      if (currentQty >= unit.stock) return false;
      final nextQty = (currentQty + quantity).clamp(1, unit.stock);
      cartItems[idx].quantity = nextQty;
    } else {
      final safeQty = quantity.clamp(1, unit.stock);
      cartItems.add(CartItem(unit: unit, quantity: safeQty));
    }
    notifyListeners();
    return true;
  }

  /// Mengubah jumlah unit pada keranjang. Jika <= 0 item dihapus.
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

  bool isWishlisted(String unitId) => wishlistUnitIds.contains(unitId);

  bool toggleWishlist(String unitId) {
    final added = wishlistUnitIds.add(unitId);
    if (!added) {
      wishlistUnitIds.remove(unitId);
    }
    notifyListeners();
    return added;
  }

  /// Menyusun preview pesan WhatsApp resmi untuk dikirim ke Admin PT Utama Telekomindo.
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

  /// Mengirim pengajuan sewa / beli lepas (`POST /pelanggan/permintaan`).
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

    final firstSummary = snapshotItems
        .map((e) => '${e.quantity}x ${e.unit.name}')
        .join(', ');

    notifications.insert(
      0,
      NotificationItem(
        id: 'notif-rfq-$_rfqSequence',
        type: NotificationType.offer,
        badgeTitle: 'Pengajuan Baru Terkirim',
        title: 'Pengajuan ${scheme.title} $code',
        summary:
            'Pengajuan ${record.totalUnits} unit untuk ${record.siteLocation} telah masuk ke tahap verifikasi Admin.',
        timeAgo: 'Baru saja',
        docCode: code,
        actionLabel: 'Pantau Kontrak',
        isRead: false,
        details: {
          'No. Pengajuan': code,
          'Perusahaan': record.company.namaPerusahaan,
          'Skema': scheme.title,
          'Perangkat': firstSummary,
          'Lokasi Site': record.siteLocation,
          if (scheme == TransactionScheme.kontrakSewa)
            'Durasi Sewa': '$durationMonths Bulan',
          'Skema Bayar': paymentPlan,
          'Estimasi Total': TeraFormatter.rupiah(estimatedTotal),
        },
        note:
            'Tim sales PT Utama Telekomindo akan meninjau kebutuhan frekuensi & biaya pemasangan awal (OTC) sebelum menerbitkan dokumen penawaran resmi.',
      ),
    );

    cartItems.clear();
    notifyListeners();
    return record;
  }

  /// Reset data default keranjang & wishlist (berguna untuk pengujian).
  void resetCatalogCartDefaults() {
    _activeCompanyIndex = 0;
    wishlistUnitIds
      ..clear()
      ..addAll({'unit-01', 'unit-03'});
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
