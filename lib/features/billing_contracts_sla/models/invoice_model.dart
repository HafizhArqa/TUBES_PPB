import 'payment_proof_model.dart';

enum InvoiceStatus {
  unpaid,
  verify,
  paid;

  String get label => switch (this) {
        InvoiceStatus.unpaid => 'Belum Lunas',
        InvoiceStatus.verify => 'Verifikasi',
        InvoiceStatus.paid => 'Lunas',
      };

  static InvoiceStatus fromName(String? value) {
    return InvoiceStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => InvoiceStatus.unpaid,
    );
  }

  static InvoiceStatus fromApi({
    required String? statusBayar,
    required bool hasPendingVerification,
  }) {
    final normalized = (statusBayar ?? '').trim().toLowerCase();
    if (normalized == 'lunas' || normalized == 'paid') {
      return InvoiceStatus.paid;
    }
    if (hasPendingVerification || normalized.contains('verifikasi')) {
      return InvoiceStatus.verify;
    }
    return InvoiceStatus.unpaid;
  }
}

class InvoiceModel {
  final String idInvoice;
  final String nomorInvoice;
  final String idRequest;
  final String nomorKontrak;
  final String idPelanggan;
  final int terminKe;
  final String periodeLabel;
  final DateTime jatuhTempo;
  final int nominalDasar;
  final int potonganSla;
  final double potonganSlaPersen;
  final int nominalTagihan;
  final int sudahDibayar;
  final int? sisaTagihan;
  final InvoiceStatus status;
  final PaymentProofModel? latestProof;

  const InvoiceModel({
    required this.idInvoice,
    required this.nomorInvoice,
    required this.idRequest,
    required this.nomorKontrak,
    required this.idPelanggan,
    required this.terminKe,
    required this.periodeLabel,
    required this.jatuhTempo,
    required this.nominalDasar,
    required this.potonganSla,
    this.potonganSlaPersen = 0,
    required this.nominalTagihan,
    this.sudahDibayar = 0,
    this.sisaTagihan,
    required this.status,
    this.latestProof,
  });

  int get effectiveSisaTagihan =>
      sisaTagihan ?? (status == InvoiceStatus.paid ? 0 : nominalTagihan);

  factory InvoiceModel.fromJson(Map<String, dynamic> json) {
    return InvoiceModel(
      idInvoice: json['idInvoice'] as String,
      nomorInvoice: json['nomorInvoice'] as String,
      idRequest: json['idRequest'] as String,
      nomorKontrak: json['nomorKontrak'] as String,
      idPelanggan: json['idPelanggan'] as String,
      terminKe: (json['terminKe'] as num).toInt(),
      periodeLabel: json['periodeLabel'] as String,
      jatuhTempo: DateTime.parse(json['jatuhTempo'] as String),
      nominalDasar: (json['nominalDasar'] as num).toInt(),
      potonganSla: (json['potonganSla'] as num).toInt(),
      potonganSlaPersen: ((json['potonganSlaPersen'] as num?) ?? 0).toDouble(),
      nominalTagihan: (json['nominalTagihan'] as num).toInt(),
      sudahDibayar: ((json['sudahDibayar'] as num?) ?? 0).toInt(),
      sisaTagihan: (json['sisaTagihan'] as num?)?.toInt(),
      status: InvoiceStatus.fromName(json['status'] as String?),
    );
  }

  factory InvoiceModel.fromApiJson(
    Map<String, dynamic> json, {
    required String activePelangganId,
  }) {
    final rawDetails =
        (json['detail_pembayaran'] as List<dynamic>?) ?? const [];
    final latestProof = rawDetails.whereType<Map<String, dynamic>>().isNotEmpty
        ? PaymentProofModel.fromApiJson(
            rawDetails.whereType<Map<String, dynamic>>().first,
          )
        : null;

    final periode = (json['periode_tagihan'] ?? json['tipe'] ?? '-').toString();
    final terminMatch = RegExp(r'\d+').firstMatch(periode);
    final terminKe = terminMatch != null
        ? (int.tryParse(terminMatch.group(0)!) ?? 1)
        : 1;

    final status = InvoiceStatus.fromApi(
      statusBayar: json['status_bayar'] as String?,
      hasPendingVerification: json['has_pending_verification'] == true,
    );

    final totalTagihan = ((json['total_tagihan'] as num?) ?? 0).round();
    final rawDue = (json['tgl_jatuh_tempo'] ?? '').toString();

    return InvoiceModel(
      idInvoice: (json['id_pembayaran'] ?? '').toString(),
      nomorInvoice: (json['nomor_invoice'] ?? '-').toString(),
      idRequest: (json['id_request'] ?? json['id_kontrak'] ?? '').toString(),
      nomorKontrak:
          (json['nomor_kontrak'] ?? json['nomor_request'] ?? '-').toString(),
      idPelanggan: activePelangganId,
      terminKe: terminKe,
      periodeLabel: periode,
      jatuhTempo: DateTime.tryParse(rawDue) ?? DateTime.now(),
      nominalDasar: ((json['nominal_dasar'] as num?) ?? totalTagihan).round(),
      potonganSla: ((json['potongan_sla_nominal'] as num?) ?? 0).round(),
      potonganSlaPersen:
          ((json['potongan_sla_persen'] as num?) ?? 0).toDouble(),
      nominalTagihan: totalTagihan,
      sudahDibayar: ((json['sudah_dibayar'] as num?) ?? 0).round(),
      sisaTagihan: (json['sisa_tagihan'] as num?)?.round(),
      status: status,
      latestProof: latestProof,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'idInvoice': idInvoice,
      'nomorInvoice': nomorInvoice,
      'idRequest': idRequest,
      'nomorKontrak': nomorKontrak,
      'idPelanggan': idPelanggan,
      'terminKe': terminKe,
      'periodeLabel': periodeLabel,
      'jatuhTempo': jatuhTempo.toIso8601String(),
      'nominalDasar': nominalDasar,
      'potonganSla': potonganSla,
      'potonganSlaPersen': potonganSlaPersen,
      'nominalTagihan': nominalTagihan,
      'sudahDibayar': sudahDibayar,
      'sisaTagihan': sisaTagihan,
      'status': status.name,
    };
  }

  InvoiceModel copyWith({
    String? idInvoice,
    String? nomorInvoice,
    String? idRequest,
    String? nomorKontrak,
    String? idPelanggan,
    int? terminKe,
    String? periodeLabel,
    DateTime? jatuhTempo,
    int? nominalDasar,
    int? potonganSla,
    double? potonganSlaPersen,
    int? nominalTagihan,
    int? sudahDibayar,
    int? sisaTagihan,
    InvoiceStatus? status,
    PaymentProofModel? latestProof,
  }) {
    return InvoiceModel(
      idInvoice: idInvoice ?? this.idInvoice,
      nomorInvoice: nomorInvoice ?? this.nomorInvoice,
      idRequest: idRequest ?? this.idRequest,
      nomorKontrak: nomorKontrak ?? this.nomorKontrak,
      idPelanggan: idPelanggan ?? this.idPelanggan,
      terminKe: terminKe ?? this.terminKe,
      periodeLabel: periodeLabel ?? this.periodeLabel,
      jatuhTempo: jatuhTempo ?? this.jatuhTempo,
      nominalDasar: nominalDasar ?? this.nominalDasar,
      potonganSla: potonganSla ?? this.potonganSla,
      potonganSlaPersen: potonganSlaPersen ?? this.potonganSlaPersen,
      nominalTagihan: nominalTagihan ?? this.nominalTagihan,
      sudahDibayar: sudahDibayar ?? this.sudahDibayar,
      sisaTagihan: sisaTagihan ?? this.sisaTagihan,
      status: status ?? this.status,
      latestProof: latestProof ?? this.latestProof,
    );
  }
}
