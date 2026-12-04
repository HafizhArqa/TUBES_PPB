import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import '../../../core/network/tera_api_client.dart';
import '../models/billing_api_models.dart';
import '../models/contract_model.dart';
import '../models/invoice_model.dart';
import '../models/payment_proof_model.dart';
import '../models/sla_ticket_model.dart';
import '../utils/billing_formatters.dart';
import 'mock_billing_repository.dart';

class BillingRepository extends ChangeNotifier {
  BillingRepository({
    TeraApiClient? apiClient,
    MockBillingRepository? mockRepository,
    bool? useMockData,
  })  : _apiClient = apiClient ?? TeraApiClient(),
        _mock = mockRepository ?? MockBillingRepository.instance,
        _useMockData = useMockData ??
            const bool.fromEnvironment('TERA_USE_MOCK', defaultValue: true);

  static final BillingRepository instance = BillingRepository();

  static const List<OfficialBankAccount> _defaultBankAccounts = [
    OfficialBankAccount(
      bank: 'Bank Mandiri',
      nomorRekening: '123-00-0987654-1',
      nomorRekeningRaw: '1230009876541',
      atasNama: 'PT Utama Telekomindo',
    ),
    OfficialBankAccount(
      bank: 'Bank BCA',
      nomorRekening: '789-0123-456',
      nomorRekeningRaw: '7890123456',
      atasNama: 'PT Utama Telekomindo',
    ),
  ];

  static const List<SlaCategoryOption> defaultSlaCategories = [
    SlaCategoryOption(
      kategori: 'Repeater / Base Station Down',
      prioritasDefault: SlaPriority.kritis,
    ),
    SlaCategoryOption(
      kategori: 'Perangkat Rusak / Mati Total',
      prioritasDefault: SlaPriority.tinggi,
    ),
    SlaCategoryOption(
      kategori: 'Permintaan Tukar Unit 1x24 Jam',
      prioritasDefault: SlaPriority.tinggi,
    ),
    SlaCategoryOption(
      kategori: 'Gangguan Sinyal / Frekuensi',
      prioritasDefault: SlaPriority.normal,
    ),
    SlaCategoryOption(
      kategori: 'Kerusakan Baterai / Antena / Kabel',
      prioritasDefault: SlaPriority.normal,
    ),
    SlaCategoryOption(
      kategori: 'Maintenance Berkala / Kalibrasi',
      prioritasDefault: SlaPriority.rendah,
    ),
  ];

  final TeraApiClient _apiClient;
  final MockBillingRepository _mock;
  final DateFormat _isoDateFormat = DateFormat('yyyy-MM-dd');

  bool _useMockData;
  int _revision = 0;

  bool get useMockData => _useMockData;
  int get revision => _revision;
  TeraApiClient get apiClient => _apiClient;

  set useMockData(bool value) {
    if (_useMockData == value) return;
    _useMockData = value;
    _bumpRevision();
  }

  void configureApi({
    String? baseUrl,
    String? authToken,
    String? activePelangganId,
    bool? useMockData,
  }) {
    _apiClient.configure(
      baseUrl: baseUrl,
      authToken: authToken,
      activePelangganId: activePelangganId,
    );
    if (useMockData != null) {
      _useMockData = useMockData;
    }
    _bumpRevision();
  }

  void _bumpRevision() {
    _revision++;
    notifyListeners();
  }

  PaymentProofModel? getCachedPaymentProof(String idInvoice) {
    return _mock.getPaymentProof(idInvoice);
  }

  SlaPolicyRule getPolicyByPriority(
    SlaPriority prioritas, {
    List<SlaPolicyRule>? availablePolicies,
  }) {
    final source =
        (availablePolicies != null && availablePolicies.isNotEmpty)
            ? availablePolicies
            : _mock.slaPolicies;
    return source.firstWhere(
      (rule) => rule.prioritas == prioritas,
      orElse: () => _mock.getPolicyByPriority(prioritas),
    );
  }

  Future<InstallmentsPayload> fetchInstallments({
    required String activePelangganId,
    String status = 'all',
    String search = '',
    bool fallbackProfileComplete = true,
  }) async {
    if (_useMockData) {
      await Future<void>.delayed(const Duration(milliseconds: 180));
      return _buildMockInstallments(
        activePelangganId: activePelangganId,
        status: status,
        search: search,
        isProfileComplete: fallbackProfileComplete,
      );
    }

    final response = await _apiClient.get(
      '/angsuran',
      queryParameters: {'status': status, 'search': search},
      pelangganId: activePelangganId,
    );
    final data = (response.data as Map<String, dynamic>?) ?? const {};
    return InstallmentsPayload.fromApiJson(
      data,
      activePelangganId: activePelangganId,
    );
  }

  Future<String> submitPaymentConfirmation({
    required InvoiceModel invoice,
    required DateTime tanggalTransfer,
    required int nominal,
    required String namaPengirim,
    required String bankPengirim,
    required String kodeTransfer,
    required String fileName,
    String? filePath,
    Uint8List? fileBytes,
  }) async {
    if (_useMockData) {
      await Future<void>.delayed(const Duration(milliseconds: 220));
      _mock.submitPaymentProof(
        PaymentProofModel(
          idInvoice: invoice.idInvoice,
          tanggalTransfer: tanggalTransfer,
          nominal: nominal,
          namaPengirim: namaPengirim,
          bankPengirim: bankPengirim,
          kodeTransfer: kodeTransfer,
          filePath: filePath ?? fileName,
          fileName: fileName,
        ),
      );
      _bumpRevision();
      return 'Konfirmasi ${invoice.nomorInvoice} berhasil dikirim.';
    }

    final response = await _apiClient.postMultipart(
      '/angsuran/${invoice.idInvoice}/bayar',
      fields: {
        'tanggal_transfer': _isoDateFormat.format(tanggalTransfer),
        'nominal': nominal.toString(),
        'nama_pengirim': namaPengirim,
        'bank_pengirim': bankPengirim,
        'kode_transfer': kodeTransfer,
      },
      fileField: 'bukti_transfer',
      filePath: filePath,
      fileBytes: fileBytes,
      fileName: fileName,
      pelangganId: invoice.idPelanggan,
    );
    _bumpRevision();
    return response.message;
  }

  Future<HistoryPayload> fetchHistory({
    required String activePelangganId,
    String status = 'all',
    String search = '',
  }) async {
    if (_useMockData) {
      await Future<void>.delayed(const Duration(milliseconds: 180));
      return _buildMockHistory(
        activePelangganId: activePelangganId,
        status: status,
        search: search,
      );
    }

    final response = await _apiClient.get(
      '/riwayat',
      queryParameters: {'status': status, 'search': search},
      pelangganId: activePelangganId,
    );
    final data = (response.data as Map<String, dynamic>?) ?? const {};
    return HistoryPayload.fromApiJson(
      data,
      activePelangganId: activePelangganId,
    );
  }

  Future<SlaOverviewPayload> fetchSlaOverview({
    required String activePelangganId,
    String status = 'all',
    String search = '',
  }) async {
    if (_useMockData) {
      await Future<void>.delayed(const Duration(milliseconds: 120));
      final contracts = _mock.getContractsByPelanggan(activePelangganId);
      final tickets = _mock.getSlaTicketsByPelanggan(activePelangganId);
      final avgSla = contracts.isEmpty
          ? 100.0
          : contracts.fold<double>(0, (s, c) => s + c.slaCompliance) /
              contracts.length;
      return SlaOverviewPayload(
        policies: _mock.slaPolicies,
        tickets: tickets,
        kategoriList: defaultSlaCategories,
        compliancePersen: avgSla,
      );
    }

    final response = await _apiClient.get(
      '/sla',
      queryParameters: {'status': status, 'search': search},
      pelangganId: activePelangganId,
    );
    final data = (response.data as Map<String, dynamic>?) ?? const {};
    return SlaOverviewPayload.fromApiJson(
      data,
      activePelangganId: activePelangganId,
    );
  }

  Future<SlaTicketModel> submitSlaTicket({
    required ContractModel contract,
    required String activePelangganId,
    required String kategoriGangguan,
    required SlaPriority prioritas,
    required int maxResponJam,
    required String judul,
    required String deskripsi,
    required String lokasiSite,
    required int jumlahUnitTerdampak,
    required bool klaimGaransiTukarUnit,
    int? idUnit,
    String unitKode = 'UNIT',
    String unitNama = 'Perangkat Site',
  }) async {
    if (_useMockData) {
      await Future<void>.delayed(const Duration(milliseconds: 220));
      final created = _mock.submitSlaTicket(
        SlaTicketModel(
          idTicket: '',
          nomorTiket: '',
          idRequest: contract.idRequest,
          idKontrak: contract.idKontrak,
          nomorKontrak: contract.nomorKontrak,
          idPelanggan: activePelangganId,
          kategori: kategoriGangguan,
          prioritas: prioritas,
          maxResponJam: maxResponJam,
          unitKode: unitKode,
          unitNama: unitNama,
          lokasiSite: lokasiSite,
          jumlahUnit: jumlahUnitTerdampak,
          ringkasan: judul,
          kronologi: deskripsi,
          klaimTukarUnit24Jam: klaimGaransiTukarUnit,
          status: SlaTicketStatus.terbuka,
          createdAt: DateTime.now(),
        ),
      );
      _bumpRevision();
      return created;
    }

    final rawKontrakId = contract.idKontrak ?? contract.idRequest;
    final parsedKontrakId = int.tryParse(rawKontrakId);
    if (parsedKontrakId == null) {
      throw const TeraApiException('ID kontrak aktif tidak valid.');
    }

    final payload = <String, dynamic>{
      'id_kontrak': parsedKontrakId,
      'id_unit': ?idUnit,
      'kategori_gangguan': kategoriGangguan,
      'judul': judul,
      'deskripsi': deskripsi,
      'lokasi_site': lokasiSite,
      'jumlah_unit_terdampak': jumlahUnitTerdampak,
      'klaim_garansi_tukar_unit': klaimGaransiTukarUnit,
    };

    final response = await _apiClient.postJson(
      '/sla',
      body: payload,
      pelangganId: activePelangganId,
    );
    final data = (response.data as Map<String, dynamic>?) ?? const {};
    _bumpRevision();
    return SlaTicketModel.fromApiJson(
      data,
      activePelangganId: activePelangganId,
    );
  }

  Future<SlaTicketModel> confirmSlaTicket({
    required SlaTicketModel ticket,
    required int rating,
    String? ulasan,
  }) async {
    if (_useMockData) {
      await Future<void>.delayed(const Duration(milliseconds: 180));
      _mock.confirmAndRateSla(
        idTicket: ticket.idTicket,
        rating: rating,
        catatanRating: ulasan,
      );
      _bumpRevision();
      return ticket.copyWith(
        status: SlaTicketStatus.selesai,
        rating: rating,
        catatanRating: ulasan?.trim().isEmpty == true ? null : ulasan?.trim(),
      );
    }

    final response = await _apiClient.postJson(
      '/sla/${ticket.idTicket}/konfirmasi',
      body: {
        'rating': rating,
        if (ulasan != null && ulasan.trim().isNotEmpty) 'ulasan': ulasan.trim(),
      },
      pelangganId: ticket.idPelanggan,
    );
    final data = (response.data as Map<String, dynamic>?) ?? const {};
    _bumpRevision();
    return SlaTicketModel.fromApiJson(
      data,
      activePelangganId: ticket.idPelanggan,
    );
  }

  Future<ContractDetailPayload> fetchContractDetail({
    required String idRequest,
    String activePelangganId = MockBillingRepository.defaultPelangganId,
  }) async {
    if (_useMockData) {
      await Future<void>.delayed(const Duration(milliseconds: 180));
      final contract = _mock.getContractById(idRequest);
      if (contract == null) {
        throw const TeraApiException('Kontrak tidak ditemukan.', statusCode: 404);
      }
      return ContractDetailPayload(
        contract: contract,
        invoices: _mock.getInvoicesByContract(contract.idRequest),
        tickets: _mock.getSlaTicketsByContract(contract.idRequest),
        canSubmitSla: contract.status == ContractStatus.aktif,
      );
    }

    final response = await _apiClient.get(
      '/permintaan/$idRequest',
      pelangganId: activePelangganId,
    );
    final data = (response.data as Map<String, dynamic>?) ?? const {};
    return ContractDetailPayload.fromApiJson(
      data,
      activePelangganId: activePelangganId,
    );
  }

  Future<String> approveOffer({
    required ContractModel contract,
    String? catatan,
  }) async {
    if (_useMockData) {
      await Future<void>.delayed(const Duration(milliseconds: 180));
      _mock.approveOffer(contract.idRequest);
      _bumpRevision();
      return 'Penawaran ${contract.nomorKontrak} disetujui.';
    }

    final response = await _apiClient.postJson(
      '/permintaan/${contract.idRequest}/setujui-penawaran',
      body: {
        if (catatan != null && catatan.trim().isNotEmpty)
          'catatan': catatan.trim(),
      },
      pelangganId: contract.idPelanggan,
    );
    _bumpRevision();
    return response.message;
  }

  Future<String> requestExtendContract({
    required ContractModel contract,
    required int durasiTambahan,
    String? catatan,
  }) async {
    if (_useMockData) {
      await Future<void>.delayed(const Duration(milliseconds: 180));
      _mock.requestExtendContract(
        idRequest: contract.idRequest,
        tambahanBulan: durasiTambahan,
        catatan: catatan,
      );
      _bumpRevision();
      return 'Perpanjangan +$durasiTambahan bulan berhasil diajukan.';
    }

    final response = await _apiClient.postJson(
      '/permintaan/${contract.idRequest}/perpanjang',
      body: {
        'durasi_tambahan': durasiTambahan,
        if (catatan != null && catatan.trim().isNotEmpty)
          'catatan_perpanjangan': catatan.trim(),
      },
      pelangganId: contract.idPelanggan,
    );
    _bumpRevision();
    return response.message;
  }

  Future<String> requestAddendum({
    required ContractModel contract,
    required String judulAddendum,
    required DateTime tanggalEfektif,
    required String catatan,
    int? durasiBulan,
    int? totalUnit,
    int? idUnit,
    String? filePath,
    Uint8List? fileBytes,
    String? fileName,
  }) async {
    if (_useMockData) {
      await Future<void>.delayed(const Duration(milliseconds: 180));
      _mock.requestAddendum(
        idRequest: contract.idRequest,
        judul: judulAddendum,
        deskripsi: catatan,
      );
      _bumpRevision();
      return 'Addendum "$judulAddendum" berhasil diajukan.';
    }

    final fields = <String, String>{
      'judul_addendum': judulAddendum.trim(),
      'tanggal_efektif': _isoDateFormat.format(tanggalEfektif),
      if (durasiBulan != null) 'durasi_bulan': durasiBulan.toString(),
      if (totalUnit != null) 'total_unit': totalUnit.toString(),
      if (idUnit != null) 'id_unit': idUnit.toString(),
      if (catatan.trim().isNotEmpty) 'catatan': catatan.trim(),
    };

    final hasFile =
        (fileBytes != null && fileBytes.isNotEmpty) ||
        (filePath != null && filePath.trim().isNotEmpty);

    final response = hasFile
        ? await _apiClient.postMultipart(
            '/permintaan/${contract.idRequest}/ajukan-addendum',
            fields: fields,
            fileField: 'file_dokumen',
            filePath: filePath,
            fileBytes: fileBytes,
            fileName: fileName,
            pelangganId: contract.idPelanggan,
          )
        : await _apiClient.postJson(
            '/permintaan/${contract.idRequest}/ajukan-addendum',
            body: {
              'judul_addendum': judulAddendum.trim(),
              'tanggal_efektif': _isoDateFormat.format(tanggalEfektif),
              'durasi_bulan': ?durasiBulan,
              'total_unit': ?totalUnit,
              'id_unit': ?idUnit,
              if (catatan.trim().isNotEmpty) 'catatan': catatan.trim(),
            },
            pelangganId: contract.idPelanggan,
          );

    _bumpRevision();
    return response.message;
  }

  InstallmentsPayload _buildMockInstallments({
    required String activePelangganId,
    required String status,
    required String search,
    required bool isProfileComplete,
  }) {
    final all = _mock.getInvoicesByPelanggan(activePelangganId);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final totalTagihan = all.fold<int>(0, (s, i) => s + i.nominalTagihan);
    final sudahDibayar = all
        .where((i) => i.status == InvoiceStatus.paid)
        .fold<int>(0, (s, i) => s + i.nominalTagihan);
    final unpaid = all.where((i) => i.status == InvoiceStatus.unpaid).toList();
    final sisaTagihan = unpaid.fold<int>(0, (s, i) => s + i.nominalTagihan);
    final jatuhTempoH7 = unpaid
        .where(
          (i) =>
              DateTime(i.jatuhTempo.year, i.jatuhTempo.month, i.jatuhTempo.day)
                  .difference(today)
                  .inDays <=
              7,
        )
        .length;

    final query = search.trim().toLowerCase();
    final filtered = all
        .where((inv) {
          if (status == 'unpaid' && inv.status != InvoiceStatus.unpaid) {
            return false;
          }
          if (status == 'verify' && inv.status != InvoiceStatus.verify) {
            return false;
          }
          if (status == 'paid' && inv.status != InvoiceStatus.paid) {
            return false;
          }
          if (query.isEmpty) return true;
          return inv.nomorInvoice.toLowerCase().contains(query) ||
              inv.nomorKontrak.toLowerCase().contains(query) ||
              inv.periodeLabel.toLowerCase().contains(query);
        })
        .map(
          (inv) => inv.copyWith(
            latestProof: _mock.getPaymentProof(inv.idInvoice),
          ),
        )
        .toList();

    return InstallmentsPayload(
      kpi: InstallmentsKpi(
        totalTagihan: totalTagihan,
        sudahDibayar: sudahDibayar,
        sisaTagihan: sisaTagihan,
        jatuhTempoH7: jatuhTempoH7,
      ),
      profilB2b: B2bProfileStatus(
        lengkap: isProfileComplete,
        missingFields: isProfileComplete
            ? const []
            : const ['nama_perusahaan', 'npwp', 'telepon', 'alamat'],
      ),
      rekeningResmi: isProfileComplete ? _defaultBankAccounts : const [],
      rekomendasiKodeTransfer: generateTrfCode(),
      invoices: filtered,
    );
  }

  HistoryPayload _buildMockHistory({
    required String activePelangganId,
    required String status,
    required String search,
  }) {
    final all = _mock.getContractsByPelanggan(activePelangganId);
    final active = all.where((c) => c.status == ContractStatus.aktif).toList();

    final nilaiKontrak = all.fold<int>(0, (s, c) => s + c.totalKontrak);
    final unitAktif = active.fold<int>(
      0,
      (s, c) => s + c.items.fold<int>(0, (sum, item) => sum + item.qty),
    );
    final rataTenor = all.isEmpty
        ? 0.0
        : all.fold<int>(0, (s, c) => s + c.durasiBulan) / all.length;

    final query = search.trim().toLowerCase();
    final filtered = all.where((c) {
      if (status != 'all' && c.status.name != status) return false;
      if (query.isEmpty) return true;
      return c.nomorKontrak.toLowerCase().contains(query) ||
          c.lokasiSite.toLowerCase().contains(query) ||
          c.namaPerusahaan.toLowerCase().contains(query);
    }).toList();

    return HistoryPayload(
      kpi: HistoryKpi(
        totalTransaksi: all.length,
        nilaiKontrak: nilaiKontrak,
        unitAktif: unitAktif,
        rataRataTenor: rataTenor,
      ),
      contracts: filtered,
    );
  }
}
