class PaymentProofModel {
  final String idInvoice;
  final DateTime tanggalTransfer;
  final int nominal;
  final String namaPengirim;
  final String bankPengirim;
  final String kodeTransfer;
  final String filePath;
  final String fileName;
  final String? statusVerifikasi;

  const PaymentProofModel({
    required this.idInvoice,
    required this.tanggalTransfer,
    required this.nominal,
    required this.namaPengirim,
    required this.bankPengirim,
    required this.kodeTransfer,
    required this.filePath,
    required this.fileName,
    this.statusVerifikasi,
  });

  factory PaymentProofModel.fromJson(Map<String, dynamic> json) {
    return PaymentProofModel(
      idInvoice: json['idInvoice'] as String,
      tanggalTransfer: DateTime.parse(json['tanggalTransfer'] as String),
      nominal: (json['nominal'] as num).toInt(),
      namaPengirim: json['namaPengirim'] as String,
      bankPengirim: json['bankPengirim'] as String,
      kodeTransfer: json['kodeTransfer'] as String,
      filePath: json['filePath'] as String,
      fileName: json['fileName'] as String,
      statusVerifikasi: json['statusVerifikasi'] as String?,
    );
  }

  factory PaymentProofModel.fromApiJson(Map<String, dynamic> json) {
    final url = (json['bukti_transfer_url'] ?? '').toString();
    final rawDate = (json['tanggal_transfer'] ?? '').toString();
    return PaymentProofModel(
      idInvoice: (json['id_pembayaran'] ?? '').toString(),
      tanggalTransfer: DateTime.tryParse(rawDate) ?? DateTime.now(),
      nominal: ((json['nominal'] as num?) ?? 0).round(),
      namaPengirim: (json['nama_pengirim'] ?? '').toString(),
      bankPengirim: (json['bank_pengirim'] ?? '').toString(),
      kodeTransfer: (json['kode_transfer'] ?? '').toString(),
      filePath: url,
      fileName: url.isNotEmpty ? url.split('/').last : 'bukti_transfer',
      statusVerifikasi: json['status_verifikasi'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'idInvoice': idInvoice,
      'tanggalTransfer': tanggalTransfer.toIso8601String(),
      'nominal': nominal,
      'namaPengirim': namaPengirim,
      'bankPengirim': bankPengirim,
      'kodeTransfer': kodeTransfer,
      'filePath': filePath,
      'fileName': fileName,
      'statusVerifikasi': statusVerifikasi,
    };
  }

  PaymentProofModel copyWith({
    String? idInvoice,
    DateTime? tanggalTransfer,
    int? nominal,
    String? namaPengirim,
    String? bankPengirim,
    String? kodeTransfer,
    String? filePath,
    String? fileName,
    String? statusVerifikasi,
  }) {
    return PaymentProofModel(
      idInvoice: idInvoice ?? this.idInvoice,
      tanggalTransfer: tanggalTransfer ?? this.tanggalTransfer,
      nominal: nominal ?? this.nominal,
      namaPengirim: namaPengirim ?? this.namaPengirim,
      bankPengirim: bankPengirim ?? this.bankPengirim,
      kodeTransfer: kodeTransfer ?? this.kodeTransfer,
      filePath: filePath ?? this.filePath,
      fileName: fileName ?? this.fileName,
      statusVerifikasi: statusVerifikasi ?? this.statusVerifikasi,
    );
  }
}
