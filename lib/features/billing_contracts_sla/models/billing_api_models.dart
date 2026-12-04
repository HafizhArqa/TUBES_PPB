import 'contract_model.dart';
import 'invoice_model.dart';
import 'sla_ticket_model.dart';

class OfficialBankAccount {
  final String bank;
  final String nomorRekening;
  final String nomorRekeningRaw;
  final String atasNama;

  const OfficialBankAccount({
    required this.bank,
    required this.nomorRekening,
    required this.nomorRekeningRaw,
    required this.atasNama,
  });

  factory OfficialBankAccount.fromJson(Map<String, dynamic> json) {
    final number = (json['nomor_rekening'] ?? '').toString();
    return OfficialBankAccount(
      bank: (json['bank'] ?? '').toString(),
      nomorRekening: number,
      nomorRekeningRaw:
          (json['nomor_rekening_raw'] ?? number.replaceAll('-', '')).toString(),
      atasNama: (json['atas_nama'] ?? 'PT Utama Telekomindo').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'bank': bank,
        'nomor_rekening': nomorRekening,
        'nomor_rekening_raw': nomorRekeningRaw,
        'atas_nama': atasNama,
      };
}

class B2bProfileStatus {
  final bool lengkap;
  final List<String> missingFields;

  const B2bProfileStatus({
    required this.lengkap,
    this.missingFields = const [],
  });

  factory B2bProfileStatus.fromJson(Map<String, dynamic> json) {
    final rawMissing = json['missing_fields'];
    return B2bProfileStatus(
      lengkap: json['lengkap'] == true,
      missingFields: rawMissing is List
          ? rawMissing.map((e) => e.toString()).toList()
          : const [],
    );
  }
}

class InstallmentsKpi {
  final int totalTagihan;
  final int sudahDibayar;
  final int sisaTagihan;
  final int jatuhTempoH7;

  const InstallmentsKpi({
    required this.totalTagihan,
    required this.sudahDibayar,
    required this.sisaTagihan,
    required this.jatuhTempoH7,
  });

  factory InstallmentsKpi.fromJson(Map<String, dynamic> json) {
    return InstallmentsKpi(
      totalTagihan: ((json['total_tagihan'] as num?) ?? 0).round(),
      sudahDibayar: ((json['sudah_dibayar'] as num?) ?? 0).round(),
      sisaTagihan: ((json['sisa_tagihan'] as num?) ?? 0).round(),
      jatuhTempoH7: ((json['jatuh_tempo_h7'] as num?) ?? 0).toInt(),
    );
  }
}

class InstallmentsPayload {
  final InstallmentsKpi kpi;
  final B2bProfileStatus profilB2b;
  final List<OfficialBankAccount> rekeningResmi;
  final String? rekomendasiKodeTransfer;
  final List<InvoiceModel> invoices;

  const InstallmentsPayload({
    required this.kpi,
    required this.profilB2b,
    required this.rekeningResmi,
    required this.invoices,
    this.rekomendasiKodeTransfer,
  });

  factory InstallmentsPayload.fromApiJson(
    Map<String, dynamic> json, {
    required String activePelangganId,
  }) {
    final kpiMap = (json['kpi'] as Map<String, dynamic>?) ?? const {};
    final profilMap = (json['profil_b2b'] as Map<String, dynamic>?) ?? const {};
    final rawBanks = (json['rekening_resmi'] as List<dynamic>?) ?? const [];
    final rawInvoices = (json['invoices'] as List<dynamic>?) ?? const [];

    return InstallmentsPayload(
      kpi: InstallmentsKpi.fromJson(kpiMap),
      profilB2b: B2bProfileStatus.fromJson(profilMap),
      rekeningResmi: rawBanks
          .whereType<Map<String, dynamic>>()
          .map(OfficialBankAccount.fromJson)
          .toList(),
      rekomendasiKodeTransfer: json['rekomendasi_kode_transfer'] as String?,
      invoices: rawInvoices
          .whereType<Map<String, dynamic>>()
          .map(
            (e) => InvoiceModel.fromApiJson(
              e,
              activePelangganId: activePelangganId,
            ),
          )
          .toList(),
    );
  }
}

class HistoryKpi {
  final int totalTransaksi;
  final int nilaiKontrak;
  final int unitAktif;
  final double rataRataTenor;

  const HistoryKpi({
    required this.totalTransaksi,
    required this.nilaiKontrak,
    required this.unitAktif,
    required this.rataRataTenor,
  });

  factory HistoryKpi.fromJson(Map<String, dynamic> json) {
    return HistoryKpi(
      totalTransaksi: ((json['total_transaksi'] as num?) ?? 0).toInt(),
      nilaiKontrak: ((json['nilai_kontrak'] as num?) ?? 0).round(),
      unitAktif: ((json['unit_aktif'] as num?) ?? 0).toInt(),
      rataRataTenor: ((json['rata_rata_tenor'] as num?) ?? 0).toDouble(),
    );
  }
}

class HistoryPayload {
  final HistoryKpi kpi;
  final List<ContractModel> contracts;

  const HistoryPayload({
    required this.kpi,
    required this.contracts,
  });

  factory HistoryPayload.fromApiJson(
    Map<String, dynamic> json, {
    required String activePelangganId,
  }) {
    final kpiMap = (json['kpi'] as Map<String, dynamic>?) ?? const {};
    final rawContracts = (json['kontrak'] as List<dynamic>?) ?? const [];
    return HistoryPayload(
      kpi: HistoryKpi.fromJson(kpiMap),
      contracts: rawContracts
          .whereType<Map<String, dynamic>>()
          .map(
            (e) => ContractModel.fromRiwayatApiJson(
              e,
              activePelangganId: activePelangganId,
            ),
          )
          .toList(),
    );
  }
}

class SlaCategoryOption {
  final String kategori;
  final SlaPriority prioritasDefault;

  const SlaCategoryOption({
    required this.kategori,
    required this.prioritasDefault,
  });

  factory SlaCategoryOption.fromJson(Map<String, dynamic> json) {
    return SlaCategoryOption(
      kategori: (json['kategori'] ?? '').toString(),
      prioritasDefault:
          SlaPriority.fromApi(json['prioritas_default'] as String?),
    );
  }
}

class SlaOverviewPayload {
  final List<SlaPolicyRule> policies;
  final List<SlaTicketModel> tickets;
  final List<SlaCategoryOption> kategoriList;
  final double compliancePersen;

  const SlaOverviewPayload({
    required this.policies,
    required this.tickets,
    required this.kategoriList,
    required this.compliancePersen,
  });

  factory SlaOverviewPayload.fromApiJson(
    Map<String, dynamic> json, {
    required String activePelangganId,
  }) {
    final rawPolicies = (json['sla_policies'] as List<dynamic>?) ?? const [];
    final rawTickets = (json['tickets'] as List<dynamic>?) ?? const [];
    final rawKategori =
        (json['kategori_gangguan'] as List<dynamic>?) ?? const [];
    final metrics = (json['metrics'] as Map<String, dynamic>?) ?? const {};

    return SlaOverviewPayload(
      policies: rawPolicies
          .whereType<Map<String, dynamic>>()
          .map(SlaPolicyRule.fromApiJson)
          .toList(),
      tickets: rawTickets
          .whereType<Map<String, dynamic>>()
          .map(
            (e) => SlaTicketModel.fromApiJson(
              e,
              activePelangganId: activePelangganId,
            ),
          )
          .toList(),
      kategoriList: rawKategori
          .whereType<Map<String, dynamic>>()
          .map(SlaCategoryOption.fromJson)
          .where((e) => e.kategori.isNotEmpty)
          .toList(),
      compliancePersen:
          ((metrics['compliance_persen'] as num?) ?? 100.0).toDouble(),
    );
  }
}

class ContractDetailPayload {
  final ContractModel contract;
  final List<InvoiceModel> invoices;
  final List<SlaTicketModel> tickets;
  final bool canSubmitSla;
  final String? waOrderUrl;

  const ContractDetailPayload({
    required this.contract,
    required this.invoices,
    required this.tickets,
    required this.canSubmitSla,
    this.waOrderUrl,
  });

  factory ContractDetailPayload.fromApiJson(
    Map<String, dynamic> json, {
    required String activePelangganId,
  }) {
    final contract = ContractModel.fromDetailApiJson(
      json,
      activePelangganId: activePelangganId,
    );
    final rawInvoices = (json['tagihan_proyek'] as List<dynamic>?) ?? const [];
    final performaSla =
        (json['performa_sla'] as Map<String, dynamic>?) ?? const {};
    final rawTickets = (performaSla['tickets'] as List<dynamic>?) ?? const [];
    final ringkasan = (json['ringkasan'] as Map<String, dynamic>?) ?? const {};

    return ContractDetailPayload(
      contract: contract,
      invoices: rawInvoices
          .whereType<Map<String, dynamic>>()
          .map(
            (e) => InvoiceModel.fromApiJson(
              e,
              activePelangganId: activePelangganId,
            ),
          )
          .toList(),
      tickets: rawTickets
          .whereType<Map<String, dynamic>>()
          .map(
            (e) => SlaTicketModel.fromApiJson(
              e,
              activePelangganId: activePelangganId,
            ),
          )
          .toList(),
      canSubmitSla: performaSla['can_submit_ticket'] == true ||
          contract.status == ContractStatus.aktif,
      waOrderUrl: ringkasan['wa_order_url'] as String?,
    );
  }
}
