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

  static SlaPriority fromName(String? value) {
    return SlaPriority.values.firstWhere(
      (e) => e.name == value,
      orElse: () => SlaPriority.normal,
    );
  }

  static SlaPriority fromApi(String? value) {
    final normalized = (value ?? '').trim().toLowerCase();
    return switch (normalized) {
      'kritis' => SlaPriority.kritis,
      'tinggi' => SlaPriority.tinggi,
      'rendah' => SlaPriority.rendah,
      _ => SlaPriority.normal,
    };
  }
}

enum SlaTicketStatus {
  terbuka,
  prosesTeknisi,
  menungguKonfirmasi,
  selesai;

  String get label => switch (this) {
        SlaTicketStatus.terbuka => 'Terbuka',
        SlaTicketStatus.prosesTeknisi => 'Proses Teknisi',
        SlaTicketStatus.menungguKonfirmasi => 'Menunggu Konfirmasi',
        SlaTicketStatus.selesai => 'Selesai',
      };

  static SlaTicketStatus fromName(String? value) {
    return SlaTicketStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => SlaTicketStatus.terbuka,
    );
  }

  static SlaTicketStatus fromApi(String? value, {int? ratingKlien}) {
    final normalized = (value ?? '').trim().toLowerCase();
    if (normalized == 'ditutup' ||
        (normalized == 'selesai' && ratingKlien != null)) {
      return SlaTicketStatus.selesai;
    }
    if (normalized == 'selesai') {
      return SlaTicketStatus.menungguKonfirmasi;
    }
    if (normalized == 'direspon' ||
        normalized == 'dalam penanganan' ||
        normalized == 'penggantian unit') {
      return SlaTicketStatus.prosesTeknisi;
    }
    return SlaTicketStatus.terbuka;
  }
}

class SlaPolicyRule {
  final SlaPriority prioritas;
  final String label;
  final int targetResponJam;
  final String? targetResponLabel;
  final int? targetSelesaiJam;
  final double targetUptimePersen;
  final double potonganPenaltiPersen;
  final bool autoTukarUnit;
  final String deskripsi;

  const SlaPolicyRule({
    required this.prioritas,
    required this.label,
    required this.targetResponJam,
    this.targetResponLabel,
    this.targetSelesaiJam,
    this.targetUptimePersen = 99.5,
    required this.potonganPenaltiPersen,
    this.autoTukarUnit = false,
    required this.deskripsi,
  });

  String get responSummary =>
      targetResponLabel ?? 'Max $targetResponJam Jam';

  String get selesaiSummary =>
      targetSelesaiJam != null ? '${targetSelesaiJam}j Selesai' : 'Target SLA';

  factory SlaPolicyRule.fromJson(Map<String, dynamic> json) {
    return SlaPolicyRule(
      prioritas: SlaPriority.fromName(json['prioritas'] as String?),
      label: json['label'] as String,
      targetResponJam: (json['targetResponJam'] as num).toInt(),
      potonganPenaltiPersen: (json['potonganPenaltiPersen'] as num).toDouble(),
      deskripsi: json['deskripsi'] as String,
    );
  }

  factory SlaPolicyRule.fromApiJson(Map<String, dynamic> json) {
    final priority = SlaPriority.fromApi(json['prioritas'] as String?);
    final responMenit = ((json['target_respon_menit'] as num?) ?? 60).toInt();
    final selesaiJam = ((json['target_selesai_jam'] as num?) ?? 24).toInt();
    final defaultPenalty = switch (priority) {
      SlaPriority.kritis => 10.0,
      SlaPriority.tinggi => 5.0,
      SlaPriority.normal => 3.0,
      SlaPriority.rendah => 2.0,
    };

    return SlaPolicyRule(
      prioritas: priority,
      label: '${priority.label} (${_priorityCode(priority)})',
      targetResponJam: responMenit >= 60 ? (responMenit / 60).ceil() : 1,
      targetResponLabel:
          (json['target_respon_label'] as String?) ?? '$responMenit Menit',
      targetSelesaiJam: selesaiJam,
      targetUptimePersen:
          ((json['target_uptime_persen'] as num?) ?? 99.5).toDouble(),
      potonganPenaltiPersen: defaultPenalty,
      autoTukarUnit: json['auto_tukar_unit'] == true,
      deskripsi:
          (json['label_layanan'] ?? json['deskripsi'] ?? '').toString(),
    );
  }

  static String _priorityCode(SlaPriority p) => switch (p) {
        SlaPriority.kritis => 'P1',
        SlaPriority.tinggi => 'P2',
        SlaPriority.normal => 'P3',
        SlaPriority.rendah => 'P4',
      };

  Map<String, dynamic> toJson() {
    return {
      'prioritas': prioritas.name,
      'label': label,
      'targetResponJam': targetResponJam,
      'potonganPenaltiPersen': potonganPenaltiPersen,
      'deskripsi': deskripsi,
    };
  }
}

class SlaTicketModel {
  final String idTicket;
  final String nomorTiket;
  final String idRequest;
  final String? idKontrak;
  final String nomorKontrak;
  final String idPelanggan;
  final String kategori;
  final SlaPriority prioritas;
  final int maxResponJam;
  final String unitKode;
  final String unitNama;
  final String lokasiSite;
  final int jumlahUnit;
  final String ringkasan;
  final String kronologi;
  final bool klaimTukarUnit24Jam;
  final SlaTicketStatus status;
  final int? rating;
  final String? catatanRating;
  final String? sisaWaktuLabel;
  final DateTime createdAt;

  const SlaTicketModel({
    required this.idTicket,
    required this.nomorTiket,
    required this.idRequest,
    this.idKontrak,
    required this.nomorKontrak,
    required this.idPelanggan,
    required this.kategori,
    required this.prioritas,
    required this.maxResponJam,
    required this.unitKode,
    required this.unitNama,
    required this.lokasiSite,
    required this.jumlahUnit,
    required this.ringkasan,
    required this.kronologi,
    required this.klaimTukarUnit24Jam,
    required this.status,
    this.rating,
    this.catatanRating,
    this.sisaWaktuLabel,
    required this.createdAt,
  });

  factory SlaTicketModel.fromJson(Map<String, dynamic> json) {
    return SlaTicketModel(
      idTicket: json['idTicket'] as String,
      nomorTiket: json['nomorTiket'] as String,
      idRequest: json['idRequest'] as String,
      idKontrak: json['idKontrak'] as String?,
      nomorKontrak: json['nomorKontrak'] as String,
      idPelanggan: json['idPelanggan'] as String,
      kategori: json['kategori'] as String,
      prioritas: SlaPriority.fromName(json['prioritas'] as String?),
      maxResponJam: (json['maxResponJam'] as num).toInt(),
      unitKode: json['unitKode'] as String,
      unitNama: json['unitNama'] as String,
      lokasiSite: json['lokasiSite'] as String,
      jumlahUnit: (json['jumlahUnit'] as num).toInt(),
      ringkasan: json['ringkasan'] as String,
      kronologi: json['kronologi'] as String,
      klaimTukarUnit24Jam: json['klaimTukarUnit24Jam'] as bool,
      status: SlaTicketStatus.fromName(json['status'] as String?),
      rating: (json['rating'] as num?)?.toInt(),
      catatanRating: json['catatanRating'] as String?,
      sisaWaktuLabel: json['sisaWaktuLabel'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  factory SlaTicketModel.fromApiJson(
    Map<String, dynamic> json, {
    required String activePelangganId,
  }) {
    final policy = json['policy'] as Map<String, dynamic>?;
    final targetSelesaiJam = ((policy?['target_selesai_jam'] as num?) ?? 24)
        .toInt();
    final rating = (json['rating_klien'] as num?)?.toInt();
    final idKontrakStr = json['id_kontrak']?.toString();

    return SlaTicketModel(
      idTicket: (json['id_sla'] ?? '').toString(),
      nomorTiket: (json['nomor_tiket'] ?? '-').toString(),
      idRequest: idKontrakStr ?? '',
      idKontrak: idKontrakStr,
      nomorKontrak: (json['nomor_kontrak'] ?? '-').toString(),
      idPelanggan: activePelangganId,
      kategori: (json['kategori_gangguan'] ?? '-').toString(),
      prioritas: SlaPriority.fromApi(json['prioritas'] as String?),
      maxResponJam: targetSelesaiJam,
      unitKode: json['id_unit'] != null ? 'UNIT-${json['id_unit']}' : 'UNIT',
      unitNama: (json['nama_unit'] ?? 'Perangkat Site').toString(),
      lokasiSite: (json['lokasi_site'] ?? '-').toString(),
      jumlahUnit: ((json['jumlah_unit_terdampak'] as num?) ?? 1).toInt(),
      ringkasan: (json['judul'] ?? '-').toString(),
      kronologi: (json['deskripsi'] ?? '').toString(),
      klaimTukarUnit24Jam: json['klaim_garansi_tukar_unit'] == true,
      status: SlaTicketStatus.fromApi(
        json['status'] as String?,
        ratingKlien: rating,
      ),
      rating: rating,
      catatanRating: json['ulasan_klien'] as String?,
      sisaWaktuLabel: json['sisa_waktu_label'] as String?,
      createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'idTicket': idTicket,
      'nomorTiket': nomorTiket,
      'idRequest': idRequest,
      'idKontrak': idKontrak,
      'nomorKontrak': nomorKontrak,
      'idPelanggan': idPelanggan,
      'kategori': kategori,
      'prioritas': prioritas.name,
      'maxResponJam': maxResponJam,
      'unitKode': unitKode,
      'unitNama': unitNama,
      'lokasiSite': lokasiSite,
      'jumlahUnit': jumlahUnit,
      'ringkasan': ringkasan,
      'kronologi': kronologi,
      'klaimTukarUnit24Jam': klaimTukarUnit24Jam,
      'status': status.name,
      'rating': rating,
      'catatanRating': catatanRating,
      'sisaWaktuLabel': sisaWaktuLabel,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  SlaTicketModel copyWith({
    String? idTicket,
    String? nomorTiket,
    String? idRequest,
    String? idKontrak,
    String? nomorKontrak,
    String? idPelanggan,
    String? kategori,
    SlaPriority? prioritas,
    int? maxResponJam,
    String? unitKode,
    String? unitNama,
    String? lokasiSite,
    int? jumlahUnit,
    String? ringkasan,
    String? kronologi,
    bool? klaimTukarUnit24Jam,
    SlaTicketStatus? status,
    int? rating,
    String? catatanRating,
    String? sisaWaktuLabel,
    DateTime? createdAt,
  }) {
    return SlaTicketModel(
      idTicket: idTicket ?? this.idTicket,
      nomorTiket: nomorTiket ?? this.nomorTiket,
      idRequest: idRequest ?? this.idRequest,
      idKontrak: idKontrak ?? this.idKontrak,
      nomorKontrak: nomorKontrak ?? this.nomorKontrak,
      idPelanggan: idPelanggan ?? this.idPelanggan,
      kategori: kategori ?? this.kategori,
      prioritas: prioritas ?? this.prioritas,
      maxResponJam: maxResponJam ?? this.maxResponJam,
      unitKode: unitKode ?? this.unitKode,
      unitNama: unitNama ?? this.unitNama,
      lokasiSite: lokasiSite ?? this.lokasiSite,
      jumlahUnit: jumlahUnit ?? this.jumlahUnit,
      ringkasan: ringkasan ?? this.ringkasan,
      kronologi: kronologi ?? this.kronologi,
      klaimTukarUnit24Jam: klaimTukarUnit24Jam ?? this.klaimTukarUnit24Jam,
      status: status ?? this.status,
      rating: rating ?? this.rating,
      catatanRating: catatanRating ?? this.catatanRating,
      sisaWaktuLabel: sisaWaktuLabel ?? this.sisaWaktuLabel,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
