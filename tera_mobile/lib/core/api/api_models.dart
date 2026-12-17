/// Structured API error representation supporting Laravel 422 validation maps.
class ApiException implements Exception {
  const ApiException({
    required this.message,
    this.statusCode,
    this.fieldErrors = const <String, List<String>>{},
  });

  final String message;
  final int? statusCode;
  final Map<String, List<String>> fieldErrors;

  bool get isUnauthorized => statusCode == 401;
  bool get isValidationError => statusCode == 422;
  bool get isRateLimited => statusCode == 429;

  String? firstErrorFor(String field) {
    final errors = fieldErrors[field];
    if (errors == null || errors.isEmpty) return null;
    return errors.first;
  }

  @override
  String toString() => 'ApiException($statusCode): $message';
}

/// Lifecycle status for `rental_request` / `kontrak_sewa`.
enum ContractStatus {
  pengajuan,
  penawaran,
  kontrak,
  instalasi,
  aktif,
  selesai,
  dibatalkan;

  String get label => switch (this) {
    ContractStatus.pengajuan => 'Pengajuan',
    ContractStatus.penawaran => 'Penawaran',
    ContractStatus.kontrak => 'Kontrak',
    ContractStatus.instalasi => 'Instalasi',
    ContractStatus.aktif => 'Aktif',
    ContractStatus.selesai => 'Selesai',
    ContractStatus.dibatalkan => 'Dibatalkan',
  };

  int get stepIndex => switch (this) {
    ContractStatus.pengajuan => 1,
    ContractStatus.penawaran => 2,
    ContractStatus.kontrak => 3,
    ContractStatus.instalasi => 4,
    ContractStatus.aktif => 5,
    ContractStatus.selesai => 5,
    ContractStatus.dibatalkan => 1,
  };

  static ContractStatus fromString(String raw) {
    return switch (raw.toLowerCase().trim()) {
      'pengajuan' => ContractStatus.pengajuan,
      'penawaran' => ContractStatus.penawaran,
      'kontrak' => ContractStatus.kontrak,
      'instalasi' => ContractStatus.instalasi,
      'aktif' => ContractStatus.aktif,
      'selesai' => ContractStatus.selesai,
      'dibatalkan' => ContractStatus.dibatalkan,
      _ => ContractStatus.pengajuan,
    };
  }
}

/// Payment status for `pembayaran_invoice`.
enum InvoiceStatus {
  belumLunas,
  verifikasi,
  lunas;

  String get apiValue => switch (this) {
    InvoiceStatus.belumLunas => 'belum_lunas',
    InvoiceStatus.verifikasi => 'verifikasi',
    InvoiceStatus.lunas => 'lunas',
  };

  String get label => switch (this) {
    InvoiceStatus.belumLunas => 'Belum Lunas',
    InvoiceStatus.verifikasi => 'Verifikasi',
    InvoiceStatus.lunas => 'Lunas',
  };

  static InvoiceStatus fromString(String raw) {
    return switch (raw.toLowerCase().trim()) {
      'belum_lunas' || 'unpaid' => InvoiceStatus.belumLunas,
      'verifikasi' || 'verify' => InvoiceStatus.verifikasi,
      'lunas' || 'paid' => InvoiceStatus.lunas,
      _ => InvoiceStatus.belumLunas,
    };
  }
}

/// Priority levels for `sla_policies` and `sla_tickets`.
enum SlaPriority {
  kritis,
  tinggi,
  normal,
  rendah;

  String get label => switch (this) {
    SlaPriority.kritis => 'Kritis',
    SlaPriority.tinggi => 'Tinggi',
    SlaPriority.normal => 'Normal',
    SlaPriority.rendah => 'Rendah',
  };

  static SlaPriority fromString(String raw) {
    return switch (raw.toLowerCase().trim()) {
      'kritis' => SlaPriority.kritis,
      'tinggi' => SlaPriority.tinggi,
      'normal' => SlaPriority.normal,
      'rendah' => SlaPriority.rendah,
      _ => SlaPriority.normal,
    };
  }
}

/// Status lifecycle for `sla_tickets`.
enum SlaTicketStatus {
  terbuka,
  diproses,
  menungguKonfirmasi,
  selesai;

  String get apiValue => switch (this) {
    SlaTicketStatus.terbuka => 'terbuka',
    SlaTicketStatus.diproses => 'diproses',
    SlaTicketStatus.menungguKonfirmasi => 'menunggu_konfirmasi',
    SlaTicketStatus.selesai => 'selesai',
  };

  String get label => switch (this) {
    SlaTicketStatus.terbuka => 'Terbuka',
    SlaTicketStatus.diproses => 'Diproses',
    SlaTicketStatus.menungguKonfirmasi => 'Menunggu Konfirmasi',
    SlaTicketStatus.selesai => 'Selesai',
  };

  static SlaTicketStatus fromString(String raw) {
    return switch (raw.toLowerCase().trim()) {
      'terbuka' => SlaTicketStatus.terbuka,
      'diproses' => SlaTicketStatus.diproses,
      'menunggu_konfirmasi' => SlaTicketStatus.menungguKonfirmasi,
      'selesai' => SlaTicketStatus.selesai,
      _ => SlaTicketStatus.terbuka,
    };
  }
}

/// Category for notification bell items.
enum NotificationType {
  penawaran,
  tagihan,
  sla,
  info;

  static NotificationType fromString(String raw) {
    return switch (raw.toLowerCase().trim()) {
      'penawaran' => NotificationType.penawaran,
      'tagihan' => NotificationType.tagihan,
      'sla' => NotificationType.sla,
      _ => NotificationType.info,
    };
  }
}

/// DTO mapping table `users`.
class UserDto {
  const UserDto({
    required this.idUser,
    required this.nama,
    required this.username,
    required this.email,
    required this.role,
    this.telepon = '',
    this.isEmailVerified = true,
  });

  final int idUser;
  final String nama;
  final String username;
  final String email;
  final String role;
  final String telepon;
  final bool isEmailVerified;

  /// Two-letter avatar initials, e.g. `Jack Karabiner` -> `JK`.
  String get initials {
    final parts = nama
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'TR';
    if (parts.length == 1) {
      return parts.first
          .substring(0, parts.first.length >= 2 ? 2 : 1)
          .toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  factory UserDto.fromJson(Map<String, dynamic> json) {
    return UserDto(
      idUser: (json['id_user'] as num?)?.toInt() ?? 0,
      nama: (json['nama'] as String?) ?? '',
      username: (json['username'] as String?) ?? '',
      email: (json['email'] as String?) ?? '',
      role: (json['role'] as String?) ?? 'pelanggan',
      telepon: (json['telepon'] as String?) ?? '',
      isEmailVerified: (json['is_email_verified'] as bool?) ?? true,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id_user': idUser,
    'nama': nama,
    'username': username,
    'email': email,
    'role': role,
    'telepon': telepon,
    'is_email_verified': isEmailVerified,
  };

  UserDto copyWith({
    int? idUser,
    String? nama,
    String? username,
    String? email,
    String? role,
    String? telepon,
    bool? isEmailVerified,
  }) {
    return UserDto(
      idUser: idUser ?? this.idUser,
      nama: nama ?? this.nama,
      username: username ?? this.username,
      email: email ?? this.email,
      role: role ?? this.role,
      telepon: telepon ?? this.telepon,
      isEmailVerified: isEmailVerified ?? this.isEmailVerified,
    );
  }
}

/// DTO mapping table `pelanggan` (Multi-PT B2B entity).
class PelangganDto {
  const PelangganDto({
    required this.idPelanggan,
    required this.idUser,
    required this.namaPerusahaan,
    required this.npwp,
    required this.picNama,
    required this.telepon,
    required this.alamat,
    this.teleponKantor = '',
    this.isNpwpValid = false,
  });

  final int idPelanggan;
  final int idUser;
  final String namaPerusahaan;
  final String npwp;
  final String picNama;
  final String telepon;
  final String alamat;
  final String teleponKantor;
  final bool isNpwpValid;

  /// Golden Rule #2: 4 mandatory B2B profile fields.
  static const List<String> requiredB2bFields = <String>[
    'nama_perusahaan',
    'npwp',
    'telepon',
    'alamat',
  ];

  /// Returns exact missing field keys among the 4 mandatory B2B fields.
  List<String> get missingProfileFields {
    final missing = <String>[];
    if (namaPerusahaan.trim().isEmpty) missing.add('nama_perusahaan');
    if (npwp.trim().isEmpty) missing.add('npwp');
    if (telepon.trim().isEmpty) missing.add('telepon');
    if (alamat.trim().isEmpty) missing.add('alamat');
    return missing;
  }

  int get completedProfileCount => 4 - missingProfileFields.length;

  bool get isProfileComplete => missingProfileFields.isEmpty;

  int get profileCompletionPercent => ((completedProfileCount / 4) * 100).round();

  factory PelangganDto.fromJson(Map<String, dynamic> json) {
    return PelangganDto(
      idPelanggan: (json['id_pelanggan'] as num?)?.toInt() ?? 0,
      idUser: (json['id_user'] as num?)?.toInt() ?? 0,
      namaPerusahaan: (json['nama_perusahaan'] as String?) ?? '',
      npwp: (json['npwp'] as String?) ?? '',
      picNama: (json['pic_nama'] as String?) ?? '',
      telepon: (json['telepon'] as String?) ?? '',
      alamat: (json['alamat'] as String?) ?? '',
      teleponKantor: (json['telepon_kantor'] as String?) ?? '',
      isNpwpValid: (json['is_npwp_valid'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id_pelanggan': idPelanggan,
    'id_user': idUser,
    'nama_perusahaan': namaPerusahaan,
    'npwp': npwp,
    'pic_nama': picNama,
    'telepon': telepon,
    'alamat': alamat,
    'telepon_kantor': teleponKantor,
    'is_npwp_valid': isNpwpValid,
  };

  PelangganDto copyWith({
    int? idPelanggan,
    int? idUser,
    String? namaPerusahaan,
    String? npwp,
    String? picNama,
    String? telepon,
    String? alamat,
    String? teleponKantor,
    bool? isNpwpValid,
  }) {
    return PelangganDto(
      idPelanggan: idPelanggan ?? this.idPelanggan,
      idUser: idUser ?? this.idUser,
      namaPerusahaan: namaPerusahaan ?? this.namaPerusahaan,
      npwp: npwp ?? this.npwp,
      picNama: picNama ?? this.picNama,
      telepon: telepon ?? this.telepon,
      alamat: alamat ?? this.alamat,
      teleponKantor: teleponKantor ?? this.teleponKantor,
      isNpwpValid: isNpwpValid ?? this.isNpwpValid,
    );
  }
}

/// DTO mapping table `unit` (radio communication hardware catalog).
class UnitDto {
  const UnitDto({
    required this.idUnit,
    required this.kodeUnit,
    required this.namaUnit,
    required this.kategori,
    required this.merk,
    required this.hargaSewaBulanan,
    required this.hargaBeli,
    required this.stokTersedia,
    this.frekuensi = '',
    this.spesifikasi = '',
    this.deskripsi = '',
    this.imageUrl,
    this.isTerkalibrasi = true,
  });

  final int idUnit;
  final String kodeUnit;
  final String namaUnit;
  final String kategori;
  final String merk;
  final int hargaSewaBulanan;
  final int hargaBeli;
  final int stokTersedia;
  final String frekuensi;
  final String spesifikasi;
  final String deskripsi;
  final String? imageUrl;
  final bool isTerkalibrasi;

  bool get isAvailable => stokTersedia > 0;

  factory UnitDto.fromJson(Map<String, dynamic> json) {
    return UnitDto(
      idUnit: (json['id_unit'] as num?)?.toInt() ?? 0,
      kodeUnit: (json['kode_unit'] as String?) ?? '',
      namaUnit: (json['nama_unit'] as String?) ?? '',
      kategori: (json['kategori'] as String?) ?? '',
      merk: (json['merk'] as String?) ?? '',
      hargaSewaBulanan: (json['harga_sewa_bulanan'] as num?)?.toInt() ?? 0,
      hargaBeli: (json['harga_beli'] as num?)?.toInt() ?? 0,
      stokTersedia: (json['stok_tersedia'] as num?)?.toInt() ?? 0,
      frekuensi: (json['frekuensi'] as String?) ?? '',
      spesifikasi: (json['spesifikasi'] as String?) ?? '',
      deskripsi: (json['deskripsi'] as String?) ?? '',
      imageUrl: json['image_url'] as String?,
      isTerkalibrasi: (json['is_terkalibrasi'] as bool?) ?? true,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id_unit': idUnit,
    'kode_unit': kodeUnit,
    'nama_unit': namaUnit,
    'kategori': kategori,
    'merk': merk,
    'harga_sewa_bulanan': hargaSewaBulanan,
    'harga_beli': hargaBeli,
    'stok_tersedia': stokTersedia,
    'frekuensi': frekuensi,
    'spesifikasi': spesifikasi,
    'deskripsi': deskripsi,
    'image_url': imageUrl,
    'is_terkalibrasi': isTerkalibrasi,
  };
}

/// DTO representing an item in the rental cart.
class CartItemDto {
  const CartItemDto({
    required this.unit,
    required this.qty,
  });

  final UnitDto unit;
  final int qty;

  int get subtotalBulanan => unit.hargaSewaBulanan * qty;
  int get subtotalBeli => unit.hargaBeli * qty;

  CartItemDto copyWith({UnitDto? unit, int? qty}) {
    return CartItemDto(unit: unit ?? this.unit, qty: qty ?? this.qty);
  }
}

/// DTO mapping table `rental_request_items`.
class RentalRequestItemDto {
  const RentalRequestItemDto({
    required this.idItem,
    required this.idRequest,
    required this.idUnit,
    required this.kodeUnit,
    required this.namaUnit,
    required this.kategori,
    required this.qty,
    required this.hargaSatuanBulanan,
  });

  final int idItem;
  final int idRequest;
  final int idUnit;
  final String kodeUnit;
  final String namaUnit;
  final String kategori;
  final int qty;
  final int hargaSatuanBulanan;

  int get subtotalBulanan => hargaSatuanBulanan * qty;

  factory RentalRequestItemDto.fromJson(Map<String, dynamic> json) {
    return RentalRequestItemDto(
      idItem: (json['id_item'] as num?)?.toInt() ?? 0,
      idRequest: (json['id_request'] as num?)?.toInt() ?? 0,
      idUnit: (json['id_unit'] as num?)?.toInt() ?? 0,
      kodeUnit: (json['kode_unit'] as String?) ?? '',
      namaUnit: (json['nama_unit'] as String?) ?? '',
      kategori: (json['kategori'] as String?) ?? '',
      qty: (json['qty'] as num?)?.toInt() ?? 1,
      hargaSatuanBulanan:
          (json['harga_satuan_bulanan'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id_item': idItem,
    'id_request': idRequest,
    'id_unit': idUnit,
    'kode_unit': kodeUnit,
    'nama_unit': namaUnit,
    'kategori': kategori,
    'qty': qty,
    'harga_satuan_bulanan': hargaSatuanBulanan,
  };
}

/// DTO mapping table `proyek_penawaran`.
class ProyekPenawaranDto {
  const ProyekPenawaranDto({
    required this.idPenawaran,
    required this.idRequest,
    required this.nomorPenawaran,
    required this.statusPenawaran,
    required this.tarifDasarBulanan,
    required this.diskonVolumePersen,
    required this.biayaOtc,
    required this.updatedAt,
    this.dokumenPdfPath,
    this.catatanAdmin = '',
  });

  final int idPenawaran;
  final int idRequest;
  final String nomorPenawaran;
  final String statusPenawaran;
  final int tarifDasarBulanan;
  final double diskonVolumePersen;
  final int biayaOtc;
  final DateTime updatedAt;
  final String? dokumenPdfPath;
  final String catatanAdmin;

  factory ProyekPenawaranDto.fromJson(Map<String, dynamic> json) {
    return ProyekPenawaranDto(
      idPenawaran: (json['id_penawaran'] as num?)?.toInt() ?? 0,
      idRequest: (json['id_request'] as num?)?.toInt() ?? 0,
      nomorPenawaran: (json['nomor_penawaran'] as String?) ?? '',
      statusPenawaran: (json['status_penawaran'] as String?) ?? 'menunggu',
      tarifDasarBulanan: (json['tarif_dasar_bulanan'] as num?)?.toInt() ?? 0,
      diskonVolumePersen:
          (json['diskon_volume_persen'] as num?)?.toDouble() ?? 0,
      biayaOtc: (json['biaya_otc'] as num?)?.toInt() ?? 0,
      updatedAt:
          DateTime.tryParse((json['updated_at'] as String?) ?? '') ??
          DateTime.now(),
      dokumenPdfPath: json['dokumen_pdf_path'] as String?,
      catatanAdmin: (json['catatan_admin'] as String?) ?? '',
    );
  }
}

/// DTO mapping table `kontrak_addendum`.
class KontrakAddendumDto {
  const KontrakAddendumDto({
    required this.idAddendum,
    required this.idKontrak,
    required this.nomorAddendum,
    required this.judul,
    required this.deskripsi,
    required this.status,
    required this.selisihBiayaBulanan,
    required this.createdAt,
    this.dokumenPdfPath,
  });

  final int idAddendum;
  final int idKontrak;
  final String nomorAddendum;
  final String judul;
  final String deskripsi;
  final String status;
  final int selisihBiayaBulanan;
  final DateTime createdAt;
  final String? dokumenPdfPath;

  factory KontrakAddendumDto.fromJson(Map<String, dynamic> json) {
    return KontrakAddendumDto(
      idAddendum: (json['id_addendum'] as num?)?.toInt() ?? 0,
      idKontrak: (json['id_kontrak'] as num?)?.toInt() ?? 0,
      nomorAddendum: (json['nomor_addendum'] as String?) ?? '',
      judul: (json['judul'] as String?) ?? '',
      deskripsi: (json['deskripsi'] as String?) ?? '',
      status: (json['status'] as String?) ?? 'disetujui',
      selisihBiayaBulanan:
          (json['selisih_biaya_bulanan'] as num?)?.toInt() ?? 0,
      createdAt:
          DateTime.tryParse((json['created_at'] as String?) ?? '') ??
          DateTime.now(),
      dokumenPdfPath: json['dokumen_pdf_path'] as String?,
    );
  }
}

/// Activity timeline log entry inside Contract Detail (Screen 13).
class KontrakActivityLogDto {
  const KontrakActivityLogDto({
    required this.idLog,
    required this.judul,
    required this.deskripsi,
    required this.tanggal,
    this.isCompleted = true,
  });

  final int idLog;
  final String judul;
  final String deskripsi;
  final DateTime tanggal;
  final bool isCompleted;
}

/// Uploaded supporting/contract document metadata in mock/API state.
class UploadedDocumentDto {
  const UploadedDocumentDto({
    required this.fileName,
    required this.filePath,
    required this.fileSizeBytes,
    required this.uploadedAt,
    this.status = 'Terunggah',
  });

  final String fileName;
  final String filePath;
  final int fileSizeBytes;
  final DateTime uploadedAt;
  final String status;
}

/// Customer evaluation rating for PT Utama Telekomindo performance.
class CompanyRatingDto {
  const CompanyRatingDto({
    required this.idPelanggan,
    required this.rating,
    required this.updatedAt,
    this.ulasan = '',
  });

  final int idPelanggan;
  final int rating;
  final DateTime updatedAt;
  final String ulasan;
}

/// DTO mapping joined `rental_request` + `kontrak_sewa` (5-step lifecycle).
class KontrakSewaDto {
  const KontrakSewaDto({
    required this.idRequest,
    required this.idPelanggan,
    required this.nomorKontrak,
    required this.judulProyek,
    required this.jenisTransaksi,
    required this.status,
    required this.lokasiSite,
    required this.durasiBulan,
    required this.skemaBayar,
    required this.tarifDasarBulanan,
    required this.potonganSlaPersen,
    required this.biayaOtc,
    required this.slaCompliancePersen,
    required this.tanggalPengajuan,
    required this.items,
    this.idKontrak,
    this.tanggalMulai,
    this.tanggalSelesai,
    this.dokumenKontrakPath,
    this.uploadedDocument,
    this.catatanTeknis = '',
    this.penawaran,
    this.addendums = const <KontrakAddendumDto>[],
    this.activityLogs = const <KontrakActivityLogDto>[],
  });

  final int idRequest;
  final int? idKontrak;
  final int idPelanggan;
  final String nomorKontrak;
  final String judulProyek;
  final String jenisTransaksi; // 'sewa' | 'beli'
  final ContractStatus status;
  final String lokasiSite;
  final int durasiBulan;
  final String skemaBayar;
  final int tarifDasarBulanan;
  final double potonganSlaPersen;
  final int biayaOtc;
  final double slaCompliancePersen;
  final DateTime tanggalPengajuan;
  final DateTime? tanggalMulai;
  final DateTime? tanggalSelesai;
  final String? dokumenKontrakPath;
  final UploadedDocumentDto? uploadedDocument;
  final String catatanTeknis;
  final List<RentalRequestItemDto> items;
  final ProyekPenawaranDto? penawaran;
  final List<KontrakAddendumDto> addendums;
  final List<KontrakActivityLogDto> activityLogs;

  /// Step 1..5: Masuk -> Tawar -> Kontrak -> Instalasi -> Aktif.
  int get currentStep => status.stepIndex;

  /// Golden Rule #4: SLA claim button is ONLY active for contracts with `aktif` status.
  bool get canClaimSla => status == ContractStatus.aktif;

  /// Golden Rule #3: SLA penalty deduction impacts effective monthly rate.
  int get potonganSlaNominalBulanan =>
      ((tarifDasarBulanan * potonganSlaPersen) / 100).round();

  int get sewaEfektifBulanan => tarifDasarBulanan - potonganSlaNominalBulanan;

  int get totalNilaiKontrakDasar => (tarifDasarBulanan * durasiBulan) + biayaOtc;

  int get totalNilaiKontrakEfektif =>
      (sewaEfektifBulanan * durasiBulan) + biayaOtc;

  int get totalUnitQty => items.fold<int>(0, (sum, item) => sum + item.qty);

  String get ringkasanPerangkat {
    if (items.isEmpty) return judulProyek;
    final first = items.first;
    if (items.length == 1) {
      return '${first.qty}x ${first.namaUnit}';
    }
    return '${first.qty}x ${first.namaUnit} +${items.length - 1} model lainnya';
  }

  KontrakSewaDto copyWith({
    int? idKontrak,
    ContractStatus? status,
    int? durasiBulan,
    double? potonganSlaPersen,
    double? slaCompliancePersen,
    UploadedDocumentDto? uploadedDocument,
    bool clearUploadedDocument = false,
    List<KontrakAddendumDto>? addendums,
    List<KontrakActivityLogDto>? activityLogs,
  }) {
    return KontrakSewaDto(
      idRequest: idRequest,
      idKontrak: idKontrak ?? this.idKontrak,
      idPelanggan: idPelanggan,
      nomorKontrak: nomorKontrak,
      judulProyek: judulProyek,
      jenisTransaksi: jenisTransaksi,
      status: status ?? this.status,
      lokasiSite: lokasiSite,
      durasiBulan: durasiBulan ?? this.durasiBulan,
      skemaBayar: skemaBayar,
      tarifDasarBulanan: tarifDasarBulanan,
      potonganSlaPersen: potonganSlaPersen ?? this.potonganSlaPersen,
      biayaOtc: biayaOtc,
      slaCompliancePersen: slaCompliancePersen ?? this.slaCompliancePersen,
      tanggalPengajuan: tanggalPengajuan,
      tanggalMulai: tanggalMulai,
      tanggalSelesai: tanggalSelesai,
      dokumenKontrakPath: dokumenKontrakPath,
      uploadedDocument: clearUploadedDocument
          ? null
          : (uploadedDocument ?? this.uploadedDocument),
      catatanTeknis: catatanTeknis,
      items: items,
      penawaran: penawaran,
      addendums: addendums ?? this.addendums,
      activityLogs: activityLogs ?? this.activityLogs,
    );
  }
}

/// DTO mapping table `pembayaran_detail` (TRF transfer evidence).
class PembayaranDetailDto {
  const PembayaranDetailDto({
    required this.idDetail,
    required this.idInvoice,
    required this.kodeTransfer,
    required this.tanggalTransfer,
    required this.nominalTransfer,
    required this.namaPengirim,
    required this.bankPengirim,
    this.buktiTransferPath,
    this.catatanVerifikasi = '',
  });

  final int idDetail;
  final int idInvoice;
  final String kodeTransfer; // TRF-YYYYMMDD-XXXX
  final DateTime tanggalTransfer;
  final int nominalTransfer;
  final String namaPengirim;
  final String bankPengirim;
  final String? buktiTransferPath;
  final String catatanVerifikasi;

  factory PembayaranDetailDto.fromJson(Map<String, dynamic> json) {
    return PembayaranDetailDto(
      idDetail: (json['id_detail'] as num?)?.toInt() ?? 0,
      idInvoice: (json['id_invoice'] as num?)?.toInt() ?? 0,
      kodeTransfer: (json['kode_transfer'] as String?) ?? '',
      tanggalTransfer:
          DateTime.tryParse((json['tanggal_transfer'] as String?) ?? '') ??
          DateTime.now(),
      nominalTransfer: (json['nominal_transfer'] as num?)?.toInt() ?? 0,
      namaPengirim: (json['nama_pengirim'] as String?) ?? '',
      bankPengirim: (json['bank_pengirim'] as String?) ?? '',
      buktiTransferPath: json['bukti_transfer_path'] as String?,
      catatanVerifikasi: (json['catatan_verifikasi'] as String?) ?? '',
    );
  }
}

/// DTO mapping table `pembayaran_invoice`.
class PembayaranInvoiceDto {
  const PembayaranInvoiceDto({
    required this.idInvoice,
    required this.idKontrak,
    required this.idRequest,
    required this.idPelanggan,
    required this.nomorInvoice,
    required this.nomorKontrak,
    required this.terminKe,
    required this.periodeLabel,
    required this.jatuhTempo,
    required this.nominalTagihan,
    required this.potonganSlaNominal,
    required this.potonganSlaPersen,
    required this.status,
    this.detailPembayaran,
  });

  final int idInvoice;
  final int idKontrak;
  final int idRequest;
  final int idPelanggan;
  final String nomorInvoice;
  final String nomorKontrak;
  final int terminKe;
  final String periodeLabel;
  final DateTime jatuhTempo;
  final int nominalTagihan;
  final int potonganSlaNominal;
  final double potonganSlaPersen;
  final InvoiceStatus status;
  final PembayaranDetailDto? detailPembayaran;

  int get totalKewajiban => nominalTagihan - potonganSlaNominal;

  bool get hasSlaDeduction => potonganSlaNominal > 0;

  PembayaranInvoiceDto copyWith({
    InvoiceStatus? status,
    PembayaranDetailDto? detailPembayaran,
    int? potonganSlaNominal,
    double? potonganSlaPersen,
  }) {
    return PembayaranInvoiceDto(
      idInvoice: idInvoice,
      idKontrak: idKontrak,
      idRequest: idRequest,
      idPelanggan: idPelanggan,
      nomorInvoice: nomorInvoice,
      nomorKontrak: nomorKontrak,
      terminKe: terminKe,
      periodeLabel: periodeLabel,
      jatuhTempo: jatuhTempo,
      nominalTagihan: nominalTagihan,
      potonganSlaNominal: potonganSlaNominal ?? this.potonganSlaNominal,
      potonganSlaPersen: potonganSlaPersen ?? this.potonganSlaPersen,
      status: status ?? this.status,
      detailPembayaran: detailPembayaran ?? this.detailPembayaran,
    );
  }
}

/// DTO mapping table `sla_policies`.
class SlaPolicyDto {
  const SlaPolicyDto({
    required this.idPolicy,
    required this.prioritas,
    required this.judul,
    required this.deskripsi,
    required this.targetResponJam,
    required this.targetSelesaiJam,
    required this.penaltiPersen,
    this.targetResponLabel,
    this.targetSelesaiLabel,
  });

  final int idPolicy;
  final SlaPriority prioritas;
  final String judul;
  final String deskripsi;
  final int targetResponJam;
  final int targetSelesaiJam;
  final double penaltiPersen;
  final String? targetResponLabel;
  final String? targetSelesaiLabel;

  String get responLabel => targetResponLabel ?? '≤ $targetResponJam Jam';
  String get selesaiLabel => targetSelesaiLabel ?? '≤ ${targetSelesaiJam}j';
}

/// DTO mapping table `sla_tickets`.
class SlaTicketDto {
  const SlaTicketDto({
    required this.idTicket,
    required this.kodeTicket,
    required this.idKontrak,
    required this.idRequest,
    required this.idPelanggan,
    required this.nomorKontrak,
    required this.idPolicy,
    required this.prioritas,
    required this.kategoriGangguan,
    required this.kodeUnit,
    required this.namaUnit,
    required this.jumlahUnit,
    required this.lokasiSite,
    required this.ringkasanKendala,
    required this.kronologi,
    required this.klaimTukarUnit,
    required this.status,
    required this.isMelanggarSla,
    required this.penaltiPersen,
    required this.createdAt,
    this.buktiLampiranNama,
    this.buktiLampiranPath,
    this.progressNote = '',
    this.rating,
    this.ulasanPelanggan,
    this.resolvedAt,
  });

  final int idTicket;
  final String kodeTicket;
  final int idKontrak;
  final int idRequest;
  final int idPelanggan;
  final String nomorKontrak;
  final int idPolicy;
  final SlaPriority prioritas;
  final String kategoriGangguan;
  final String kodeUnit;
  final String namaUnit;
  final int jumlahUnit;
  final String lokasiSite;
  final String ringkasanKendala;
  final String kronologi;
  final bool klaimTukarUnit;
  final SlaTicketStatus status;
  final bool isMelanggarSla;
  final double penaltiPersen;
  final DateTime createdAt;
  final String? buktiLampiranNama;
  final String? buktiLampiranPath;
  final String progressNote;
  final int? rating;
  final String? ulasanPelanggan;
  final DateTime? resolvedAt;

  SlaTicketDto copyWith({
    SlaTicketStatus? status,
    int? rating,
    String? ulasanPelanggan,
    DateTime? resolvedAt,
    String? progressNote,
  }) {
    return SlaTicketDto(
      idTicket: idTicket,
      kodeTicket: kodeTicket,
      idKontrak: idKontrak,
      idRequest: idRequest,
      idPelanggan: idPelanggan,
      nomorKontrak: nomorKontrak,
      idPolicy: idPolicy,
      prioritas: prioritas,
      kategoriGangguan: kategoriGangguan,
      kodeUnit: kodeUnit,
      namaUnit: namaUnit,
      jumlahUnit: jumlahUnit,
      lokasiSite: lokasiSite,
      ringkasanKendala: ringkasanKendala,
      kronologi: kronologi,
      klaimTukarUnit: klaimTukarUnit,
      status: status ?? this.status,
      isMelanggarSla: isMelanggarSla,
      penaltiPersen: penaltiPersen,
      createdAt: createdAt,
      buktiLampiranNama: buktiLampiranNama,
      buktiLampiranPath: buktiLampiranPath,
      progressNote: progressNote ?? this.progressNote,
      rating: rating ?? this.rating,
      ulasanPelanggan: ulasanPelanggan ?? this.ulasanPelanggan,
      resolvedAt: resolvedAt ?? this.resolvedAt,
    );
  }
}

/// DTO for `NotificationBellBottomSheet` entries.
class NotificationItemDto {
  const NotificationItemDto({
    required this.id,
    required this.idPelanggan,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.targetRoute,
    required this.ctaLabel,
    this.isRead = false,
    this.invoiceId,
    this.contractId,
  });

  final int id;
  final int idPelanggan;
  final NotificationType type;
  final String title;
  final String body;
  final DateTime createdAt;
  final String targetRoute;
  final String ctaLabel;
  final bool isRead;
  final int? invoiceId;
  final int? contractId;

  NotificationItemDto copyWith({bool? isRead}) {
    return NotificationItemDto(
      id: id,
      idPelanggan: idPelanggan,
      type: type,
      title: title,
      body: body,
      createdAt: createdAt,
      targetRoute: targetRoute,
      ctaLabel: ctaLabel,
      isRead: isRead ?? this.isRead,
      invoiceId: invoiceId,
      contractId: contractId,
    );
  }
}

/// Official PT Utama Telekomindo bank account entry.
class BankAccountDto {
  const BankAccountDto({
    required this.bankCode,
    required this.bankName,
    required this.accountNumber,
    required this.accountHolder,
  });

  final String bankCode;
  final String bankName;
  final String accountNumber;
  final String accountHolder;
}

/// Aggregated dashboard metrics strictly isolated per `id_pelanggan`.
class DashboardSummaryDto {
  const DashboardSummaryDto({
    required this.idPelanggan,
    required this.unitAktifDisewa,
    required this.kontrakBerjalan,
    required this.totalAjuan,
    required this.sisaTagihan,
    required this.tagihanAktifCount,
    required this.katalogSiapSewaUnits,
    required this.katalogSiapSewaModels,
    required this.featuredUnits,
    required this.recentContracts,
    required this.cartCount,
    required this.unpaidInvoiceCount,
    required this.unreadNotifCount,
  });

  final int idPelanggan;
  final int unitAktifDisewa;
  final int kontrakBerjalan;
  final int totalAjuan;
  final int sisaTagihan;
  final int tagihanAktifCount;
  final int katalogSiapSewaUnits;
  final int katalogSiapSewaModels;
  final List<UnitDto> featuredUnits;
  final List<KontrakSewaDto> recentContracts;
  final int cartCount;
  final int unpaidInvoiceCount;
  final int unreadNotifCount;
}

/// Authenticated user session payload returned by login/register OTP verification.
class AuthSessionDto {
  const AuthSessionDto({
    required this.token,
    required this.user,
    required this.companies,
    required this.activePelangganId,
  });

  final String token;
  final UserDto user;
  final List<PelangganDto> companies;
  final int activePelangganId;
}
