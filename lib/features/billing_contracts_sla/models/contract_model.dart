enum ContractStatus {
  aktif,
  pengajuan,
  selesai,
  dibatalkan;

  String get label => switch (this) {
        ContractStatus.aktif => 'Aktif',
        ContractStatus.pengajuan => 'Pengajuan',
        ContractStatus.selesai => 'Selesai',
        ContractStatus.dibatalkan => 'Dibatalkan',
      };

  static ContractStatus fromName(String? value) {
    return ContractStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => ContractStatus.pengajuan,
    );
  }

  static ContractStatus fromApi(String? status, {String? statusKontrak}) {
    final normalized = (status ?? statusKontrak ?? '').trim().toLowerCase();
    if (normalized == 'aktif' ||
        normalized == 'instalasi' ||
        normalized == 'menang') {
      return ContractStatus.aktif;
    }
    if (normalized == 'selesai' || normalized == 'berakhir') {
      return ContractStatus.selesai;
    }
    if (normalized == 'dibatalkan' || normalized == 'kalah') {
      return ContractStatus.dibatalkan;
    }
    return ContractStatus.pengajuan;
  }
}

class ContractItemModel {
  final int? idUnit;
  final String kodeUnit;
  final String namaUnit;
  final int qty;
  final int hargaSatuanBulanan;
  final String? spesifikasi;

  const ContractItemModel({
    this.idUnit,
    required this.kodeUnit,
    required this.namaUnit,
    required this.qty,
    required this.hargaSatuanBulanan,
    this.spesifikasi,
  });

  int get subtotalBulanan => qty * hargaSatuanBulanan;

  factory ContractItemModel.fromJson(Map<String, dynamic> json) {
    return ContractItemModel(
      idUnit: (json['idUnit'] as num?)?.toInt(),
      kodeUnit: json['kodeUnit'] as String,
      namaUnit: json['namaUnit'] as String,
      qty: (json['qty'] as num).toInt(),
      hargaSatuanBulanan: (json['hargaSatuanBulanan'] as num).toInt(),
      spesifikasi: json['spesifikasi'] as String?,
    );
  }

  factory ContractItemModel.fromApiJson(Map<String, dynamic> json) {
    return ContractItemModel(
      idUnit: (json['id_unit'] as num?)?.toInt(),
      kodeUnit: (json['kode_unit'] ?? '-').toString(),
      namaUnit: (json['nama_unit'] ?? 'Perangkat').toString(),
      qty: ((json['jumlah'] as num?) ?? 1).toInt(),
      hargaSatuanBulanan:
          ((json['harga_sewa_satuan'] as num?) ?? 0).round(),
      spesifikasi: (json['merk'] ?? json['kategori'])?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'idUnit': idUnit,
      'kodeUnit': kodeUnit,
      'namaUnit': namaUnit,
      'qty': qty,
      'hargaSatuanBulanan': hargaSatuanBulanan,
      'spesifikasi': spesifikasi,
    };
  }
}

class ContractDocumentModel {
  final int idDokumen;
  final String jenisDokumen;
  final String namaFile;
  final String ukuranFormatted;
  final String fileUrl;

  const ContractDocumentModel({
    required this.idDokumen,
    required this.jenisDokumen,
    required this.namaFile,
    required this.ukuranFormatted,
    required this.fileUrl,
  });

  factory ContractDocumentModel.fromApiJson(Map<String, dynamic> json) {
    return ContractDocumentModel(
      idDokumen: ((json['id_dokumen'] as num?) ?? 0).toInt(),
      jenisDokumen: (json['jenis_dokumen'] ?? 'Dokumen').toString(),
      namaFile: (json['nama_file'] ?? 'dokumen.pdf').toString(),
      ukuranFormatted: (json['ukuran_formatted'] ?? '—').toString(),
      fileUrl: (json['file_url'] ?? '').toString(),
    );
  }
}

class ContractAddendumModel {
  final String nomorAddendum;
  final String judul;
  final String deskripsi;
  final DateTime tanggal;
  final String status;
  final String? dokumenPdfName;
  final String? fileUrl;

  const ContractAddendumModel({
    required this.nomorAddendum,
    required this.judul,
    required this.deskripsi,
    required this.tanggal,
    required this.status,
    this.dokumenPdfName,
    this.fileUrl,
  });

  factory ContractAddendumModel.fromJson(Map<String, dynamic> json) {
    return ContractAddendumModel(
      nomorAddendum: json['nomorAddendum'] as String,
      judul: json['judul'] as String,
      deskripsi: json['deskripsi'] as String,
      tanggal: DateTime.parse(json['tanggal'] as String),
      status: json['status'] as String,
      dokumenPdfName: json['dokumenPdfName'] as String?,
      fileUrl: json['fileUrl'] as String?,
    );
  }

  factory ContractAddendumModel.fromApiJson(Map<String, dynamic> json) {
    final url = json['file_url'] as String?;
    final rawDate =
        (json['tanggal_efektif'] ?? json['created_at'] ?? '').toString();
    final catatan = (json['catatan'] ?? '').toString().trim();
    final unitCount = ((json['total_unit'] as num?) ?? 0).toInt();
    final durasi = ((json['durasi_bulan'] as num?) ?? 0).toInt();

    return ContractAddendumModel(
      nomorAddendum: (json['nomor_addendum'] ?? '-').toString(),
      judul: (json['judul_addendum'] ?? '-').toString(),
      deskripsi: catatan.isNotEmpty
          ? catatan
          : '${unitCount > 0 ? '+$unitCount Unit • ' : ''}$durasi Bulan',
      tanggal: DateTime.tryParse(rawDate) ?? DateTime.now(),
      status: (json['status_addendum'] ?? 'Menunggu Review').toString(),
      dokumenPdfName: url != null && url.isNotEmpty ? 'Dokumen Addendum' : null,
      fileUrl: url,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'nomorAddendum': nomorAddendum,
      'judul': judul,
      'deskripsi': deskripsi,
      'tanggal': tanggal.toIso8601String(),
      'status': status,
      'dokumenPdfName': dokumenPdfName,
      'fileUrl': fileUrl,
    };
  }
}

class ContractActivityLogModel {
  final String idLog;
  final String judul;
  final String deskripsi;
  final DateTime timestamp;
  final String aktor;

  const ContractActivityLogModel({
    required this.idLog,
    required this.judul,
    required this.deskripsi,
    required this.timestamp,
    required this.aktor,
  });

  factory ContractActivityLogModel.fromJson(Map<String, dynamic> json) {
    return ContractActivityLogModel(
      idLog: json['idLog'] as String,
      judul: json['judul'] as String,
      deskripsi: json['deskripsi'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      aktor: json['aktor'] as String,
    );
  }

  factory ContractActivityLogModel.fromApiJson(Map<String, dynamic> json) {
    return ContractActivityLogModel(
      idLog: (json['id_log'] ?? '').toString(),
      judul: (json['aksi'] ?? 'Aktivitas').toString(),
      deskripsi: (json['deskripsi'] ?? '-').toString(),
      timestamp: DateTime.tryParse((json['created_at'] ?? '').toString()) ??
          DateTime.now(),
      aktor: (json['aktor'] ?? 'Sistem TERA').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'idLog': idLog,
      'judul': judul,
      'deskripsi': deskripsi,
      'timestamp': timestamp.toIso8601String(),
      'aktor': aktor,
    };
  }
}

class ContractModel {
  static const List<String> stepLabels = [
    'Masuk',
    'Tawar',
    'Kontrak',
    'Instalasi',
    'Aktif',
  ];

  final String idRequest;
  final String? idKontrak;
  final String nomorKontrak;
  final String idPelanggan;
  final String namaPerusahaan;
  final String lokasiSite;
  final DateTime tanggalMulai;
  final int durasiBulan;
  final ContractStatus status;
  final int currentStep;
  final double slaCompliance;
  final double networkUptime;
  final double slaPenaltyPercent;
  final int tarifDasarBulanan;
  final int sewaEfektifBulanan;
  final int otc;
  final int totalKontrak;
  final List<ContractItemModel> items;
  final String dokumenPdfName;
  final String dokumenPdfSize;
  final String dokumenPdfUrl;
  final List<ContractDocumentModel> documents;
  final List<ContractAddendumModel> addendums;
  final List<ContractActivityLogModel> logs;

  const ContractModel({
    required this.idRequest,
    this.idKontrak,
    required this.nomorKontrak,
    required this.idPelanggan,
    required this.namaPerusahaan,
    required this.lokasiSite,
    required this.tanggalMulai,
    required this.durasiBulan,
    required this.status,
    required this.currentStep,
    required this.slaCompliance,
    required this.networkUptime,
    required this.slaPenaltyPercent,
    required this.tarifDasarBulanan,
    required this.sewaEfektifBulanan,
    required this.otc,
    required this.totalKontrak,
    required this.items,
    required this.dokumenPdfName,
    required this.dokumenPdfSize,
    required this.dokumenPdfUrl,
    this.documents = const [],
    required this.addendums,
    required this.logs,
  });

  String get currentStepLabel {
    final index = (currentStep - 1).clamp(0, stepLabels.length - 1);
    return stepLabels[index];
  }

  DateTime get tanggalBerakhir => DateTime(
        tanggalMulai.year,
        tanggalMulai.month + durasiBulan,
        tanggalMulai.day,
      );

  factory ContractModel.fromJson(Map<String, dynamic> json) {
    return ContractModel(
      idRequest: json['idRequest'] as String,
      idKontrak: json['idKontrak'] as String?,
      nomorKontrak: json['nomorKontrak'] as String,
      idPelanggan: json['idPelanggan'] as String,
      namaPerusahaan: json['namaPerusahaan'] as String,
      lokasiSite: json['lokasiSite'] as String,
      tanggalMulai: DateTime.parse(json['tanggalMulai'] as String),
      durasiBulan: (json['durasiBulan'] as num).toInt(),
      status: ContractStatus.fromName(json['status'] as String?),
      currentStep: (json['currentStep'] as num).toInt(),
      slaCompliance: (json['slaCompliance'] as num).toDouble(),
      networkUptime: (json['networkUptime'] as num).toDouble(),
      slaPenaltyPercent: (json['slaPenaltyPercent'] as num).toDouble(),
      tarifDasarBulanan: (json['tarifDasarBulanan'] as num).toInt(),
      sewaEfektifBulanan: (json['sewaEfektifBulanan'] as num).toInt(),
      otc: (json['otc'] as num).toInt(),
      totalKontrak: (json['totalKontrak'] as num).toInt(),
      items: (json['items'] as List<dynamic>)
          .map((e) => ContractItemModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      dokumenPdfName: json['dokumenPdfName'] as String,
      dokumenPdfSize: json['dokumenPdfSize'] as String,
      dokumenPdfUrl: json['dokumenPdfUrl'] as String,
      addendums: (json['addendums'] as List<dynamic>)
          .map((e) => ContractAddendumModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      logs: (json['logs'] as List<dynamic>)
          .map(
            (e) =>
                ContractActivityLogModel.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
    );
  }

  factory ContractModel.fromRiwayatApiJson(
    Map<String, dynamic> json, {
    required String activePelangganId,
  }) {
    final status = ContractStatus.fromApi(
      json['status'] as String?,
      statusKontrak: json['status_kontrak'] as String?,
    );
    final rawItems = (json['perangkat_ringkas'] as List<dynamic>?) ?? const [];
    final slaCompliance = ((json['sla_compliance'] as num?) ?? 100.0).toDouble();
    final penaltyPersen =
        ((json['potongan_sla_persen'] as num?) ?? 0.0).toDouble();
    final sewaEfektif = ((json['angsuran_bulanan'] as num?) ?? 0).round();
    final tarifDasar = penaltyPersen > 0 && penaltyPersen < 100
        ? (sewaEfektif / (1 - (penaltyPersen / 100))).round()
        : sewaEfektif;

    final step = switch (status) {
      ContractStatus.aktif || ContractStatus.selesai => 5,
      ContractStatus.pengajuan => 2,
      ContractStatus.dibatalkan => 1,
    };

    return ContractModel(
      idRequest: (json['id_request'] ?? '').toString(),
      idKontrak: json['id_kontrak']?.toString(),
      nomorKontrak:
          (json['nomor_kontrak'] ?? json['nomor_request'] ?? '-').toString(),
      idPelanggan: activePelangganId,
      namaPerusahaan: (json['judul_proyek'] ?? 'Kontrak Sewa').toString(),
      lokasiSite: (json['lokasi_site'] ?? '-').toString(),
      tanggalMulai: DateTime.tryParse(
            (json['tgl_mulai'] ?? json['created_at'] ?? '').toString(),
          ) ??
          DateTime.now(),
      durasiBulan: ((json['durasi_sewa_bulan'] as num?) ?? 12).toInt(),
      status: status,
      currentStep: step,
      slaCompliance: slaCompliance,
      networkUptime: 99.5,
      slaPenaltyPercent: penaltyPersen,
      tarifDasarBulanan: tarifDasar,
      sewaEfektifBulanan: sewaEfektif,
      otc: 0,
      totalKontrak: ((json['nilai_kontrak'] as num?) ?? 0).round(),
      items: rawItems
          .whereType<Map<String, dynamic>>()
          .map(ContractItemModel.fromApiJson)
          .toList(),
      dokumenPdfName: 'Dokumen Kontrak.pdf',
      dokumenPdfSize: 'PDF',
      dokumenPdfUrl: '',
      addendums: const [],
      logs: const [],
    );
  }

  factory ContractModel.fromDetailApiJson(
    Map<String, dynamic> json, {
    required String activePelangganId,
  }) {
    final ringkasan = (json['ringkasan'] as Map<String, dynamic>?) ?? const {};
    final progress = (json['progress'] as Map<String, dynamic>?) ?? const {};
    final biaya = (json['rincian_biaya'] as Map<String, dynamic>?) ?? const {};
    final penawaran = json['penawaran'] as Map<String, dynamic>?;
    final sla = (json['performa_sla'] as Map<String, dynamic>?) ?? const {};
    final metrics = (sla['metrics'] as Map<String, dynamic>?) ?? const {};

    final rawPerangkat = (json['perangkat'] as List<dynamic>?) ?? const [];
    final rawDokumen = (json['dokumen'] as List<dynamic>?) ?? const [];
    final rawAddendum = (json['riwayat_addendum'] as List<dynamic>?) ?? const [];
    final rawLogs = (json['log_aktivitas'] as List<dynamic>?) ?? const [];

    final docs = rawDokumen
        .whereType<Map<String, dynamic>>()
        .map(ContractDocumentModel.fromApiJson)
        .toList();

    final offerUrl = (penawaran?['file_penawaran_resmi_url'] ??
            penawaran?['file_penawaran_url'] ??
            '')
        .toString();
    final primaryDoc = docs.isNotEmpty ? docs.first : null;
    final pdfName = primaryDoc?.namaFile ??
        (penawaran?['nomor_penawaran_resmi'] ??
                penawaran?['nomor_penawaran'] ??
                'Dokumen Kontrak.pdf')
            .toString();
    final pdfSize = primaryDoc?.ukuranFormatted ?? 'PDF';
    final pdfUrl =
        primaryDoc != null && primaryDoc.fileUrl.isNotEmpty
            ? primaryDoc.fileUrl
            : offerUrl;

    return ContractModel(
      idRequest: (ringkasan['id_request'] ?? '').toString(),
      idKontrak: ringkasan['id_kontrak']?.toString(),
      nomorKontrak: (ringkasan['nomor_kontrak'] ??
              ringkasan['nomor_request'] ??
              '-')
          .toString(),
      idPelanggan: activePelangganId,
      namaPerusahaan: (ringkasan['nama_perusahaan'] ?? '-').toString(),
      lokasiSite: (ringkasan['lokasi_site'] ?? '-').toString(),
      tanggalMulai: DateTime.tryParse(
            (ringkasan['tgl_mulai'] ?? ringkasan['created_at'] ?? '')
                .toString(),
          ) ??
          DateTime.now(),
      durasiBulan: ((biaya['durasi_bulan'] as num?) ??
              (ringkasan['durasi_sewa_bulan'] as num?) ??
              12)
          .toInt(),
      status: ContractStatus.fromApi(
        ringkasan['status'] as String?,
        statusKontrak: ringkasan['status_kontrak'] as String?,
      ),
      currentStep: ((progress['current_step'] as num?) ?? 1).toInt(),
      slaCompliance: ((sla['sla_compliance'] as num?) ?? 100.0).toDouble(),
      networkUptime: ((metrics['uptime_persen'] as num?) ?? 99.5).toDouble(),
      slaPenaltyPercent:
          ((biaya['potongan_penalti_sla_persen'] as num?) ?? 0.0).toDouble(),
      tarifDasarBulanan:
          ((biaya['tarif_dasar_bulanan'] as num?) ?? 0).round(),
      sewaEfektifBulanan:
          ((biaya['sewa_efektif_per_bulan'] as num?) ?? 0).round(),
      otc: ((biaya['biaya_otc'] as num?) ?? 0).round(),
      totalKontrak: ((biaya['total_kontrak'] as num?) ?? 0).round(),
      items: rawPerangkat
          .whereType<Map<String, dynamic>>()
          .map(ContractItemModel.fromApiJson)
          .toList(),
      dokumenPdfName: pdfName,
      dokumenPdfSize: pdfSize,
      dokumenPdfUrl: pdfUrl,
      documents: docs,
      addendums: rawAddendum
          .whereType<Map<String, dynamic>>()
          .map(ContractAddendumModel.fromApiJson)
          .toList(),
      logs: rawLogs
          .whereType<Map<String, dynamic>>()
          .map(ContractActivityLogModel.fromApiJson)
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'idRequest': idRequest,
      'idKontrak': idKontrak,
      'nomorKontrak': nomorKontrak,
      'idPelanggan': idPelanggan,
      'namaPerusahaan': namaPerusahaan,
      'lokasiSite': lokasiSite,
      'tanggalMulai': tanggalMulai.toIso8601String(),
      'durasiBulan': durasiBulan,
      'status': status.name,
      'currentStep': currentStep,
      'slaCompliance': slaCompliance,
      'networkUptime': networkUptime,
      'slaPenaltyPercent': slaPenaltyPercent,
      'tarifDasarBulanan': tarifDasarBulanan,
      'sewaEfektifBulanan': sewaEfektifBulanan,
      'otc': otc,
      'totalKontrak': totalKontrak,
      'items': items.map((e) => e.toJson()).toList(),
      'dokumenPdfName': dokumenPdfName,
      'dokumenPdfSize': dokumenPdfSize,
      'dokumenPdfUrl': dokumenPdfUrl,
      'addendums': addendums.map((e) => e.toJson()).toList(),
      'logs': logs.map((e) => e.toJson()).toList(),
    };
  }

  ContractModel copyWith({
    String? idRequest,
    String? idKontrak,
    String? nomorKontrak,
    String? idPelanggan,
    String? namaPerusahaan,
    String? lokasiSite,
    DateTime? tanggalMulai,
    int? durasiBulan,
    ContractStatus? status,
    int? currentStep,
    double? slaCompliance,
    double? networkUptime,
    double? slaPenaltyPercent,
    int? tarifDasarBulanan,
    int? sewaEfektifBulanan,
    int? otc,
    int? totalKontrak,
    List<ContractItemModel>? items,
    String? dokumenPdfName,
    String? dokumenPdfSize,
    String? dokumenPdfUrl,
    List<ContractDocumentModel>? documents,
    List<ContractAddendumModel>? addendums,
    List<ContractActivityLogModel>? logs,
  }) {
    return ContractModel(
      idRequest: idRequest ?? this.idRequest,
      idKontrak: idKontrak ?? this.idKontrak,
      nomorKontrak: nomorKontrak ?? this.nomorKontrak,
      idPelanggan: idPelanggan ?? this.idPelanggan,
      namaPerusahaan: namaPerusahaan ?? this.namaPerusahaan,
      lokasiSite: lokasiSite ?? this.lokasiSite,
      tanggalMulai: tanggalMulai ?? this.tanggalMulai,
      durasiBulan: durasiBulan ?? this.durasiBulan,
      status: status ?? this.status,
      currentStep: currentStep ?? this.currentStep,
      slaCompliance: slaCompliance ?? this.slaCompliance,
      networkUptime: networkUptime ?? this.networkUptime,
      slaPenaltyPercent: slaPenaltyPercent ?? this.slaPenaltyPercent,
      tarifDasarBulanan: tarifDasarBulanan ?? this.tarifDasarBulanan,
      sewaEfektifBulanan: sewaEfektifBulanan ?? this.sewaEfektifBulanan,
      otc: otc ?? this.otc,
      totalKontrak: totalKontrak ?? this.totalKontrak,
      items: items ?? this.items,
      dokumenPdfName: dokumenPdfName ?? this.dokumenPdfName,
      dokumenPdfSize: dokumenPdfSize ?? this.dokumenPdfSize,
      dokumenPdfUrl: dokumenPdfUrl ?? this.dokumenPdfUrl,
      documents: documents ?? this.documents,
      addendums: addendums ?? this.addendums,
      logs: logs ?? this.logs,
    );
  }
}
