import 'unit_model.dart';

/// Skema pengajuan transaksi B2B pada Keranjang Sewa.
enum TransactionScheme {
  kontrakSewa('Kontrak Sewa', '6–60 Bln + SLA Full'),
  beliLepas('Beli Lepas', 'Milik Penuh Aset');

  final String title;
  final String subtitle;
  const TransactionScheme(this.title, this.subtitle);
}

/// Entitas perusahaan klien sesuai tabel `PELANGGAN` (mendukung multi-PT B2B).
class CompanyEntity {
  final String idPelanggan;
  String namaPerusahaan;
  String npwp;
  String telepon;
  String alamat;

  CompanyEntity({
    required this.idPelanggan,
    required this.namaPerusahaan,
    required this.npwp,
    required this.telepon,
    required this.alamat,
  });

  /// 4 field wajib B2B sesuai aturan bisnis Portal Klien TERA.
  List<String> get missingProfileFields {
    final missing = <String>[];
    if (namaPerusahaan.trim().isEmpty) missing.add('Nama Perusahaan');
    if (npwp.trim().isEmpty) missing.add('NPWP Perusahaan');
    if (telepon.trim().isEmpty) missing.add('Telepon / WhatsApp');
    if (alamat.trim().isEmpty) missing.add('Alamat Kantor');
    return missing;
  }

  bool get isProfileComplete => missingProfileFields.isEmpty;

  String get dropdownLabel => isProfileComplete
      ? '$namaPerusahaan (NPWP ✓)'
      : '$namaPerusahaan (Belum Lengkap)';
}

/// Item perangkat di dalam Keranjang Sewa (`RENTAL_REQUEST_ITEMS`).
class CartItem {
  final UnitModel unit;
  int quantity;

  CartItem({
    required this.unit,
    required this.quantity,
  });

  int get monthlySubtotal => unit.monthlyPrice * quantity;
  int get buySubtotal => unit.buyPrice * quantity;
}

/// Snapshot pengajuan yang telah berhasil dikirim (`RENTAL_REQUEST`).
class RentalRequestRecord {
  final String requestCode;
  final DateTime createdAt;
  final CompanyEntity company;
  final TransactionScheme scheme;
  final int durationMonths;
  final String paymentPlan;
  final String siteLocation;
  final String technicalNotes;
  final List<CartItem> items;
  final int estimatedMonthly;
  final int estimatedTotal;
  final String whatsappMessage;

  const RentalRequestRecord({
    required this.requestCode,
    required this.createdAt,
    required this.company,
    required this.scheme,
    required this.durationMonths,
    required this.paymentPlan,
    required this.siteLocation,
    required this.technicalNotes,
    required this.items,
    required this.estimatedMonthly,
    required this.estimatedTotal,
    required this.whatsappMessage,
  });

  int get totalUnits => items.fold(0, (sum, item) => sum + item.quantity);
}

