import 'package:flutter/foundation.dart';

import '../models/contract_model.dart';
import '../models/invoice_model.dart';
import '../models/payment_proof_model.dart';
import '../models/sla_ticket_model.dart';

class MockBillingRepository extends ChangeNotifier {
  MockBillingRepository._internal();

  static final MockBillingRepository instance =
      MockBillingRepository._internal();

  factory MockBillingRepository() => instance;

  static const String defaultPelangganId = 'PT-001';

  final List<SlaPolicyRule> _slaPolicies = const [
    SlaPolicyRule(
      prioritas: SlaPriority.kritis,
      label: 'Kritis (P1)',
      targetResponJam: 4,
      potonganPenaltiPersen: 5.0,
      deskripsi:
          'Gangguan total operasional atau perangkat utama tidak berfungsi. '
          'Berlaku hak klaim tukar unit cadangan maksimal 24 jam.',
    ),
    SlaPolicyRule(
      prioritas: SlaPriority.tinggi,
      label: 'Tinggi (P2)',
      targetResponJam: 8,
      potonganPenaltiPersen: 3.0,
      deskripsi:
          'Degradasi kualitas sinyal signifikan atau kerusakan sebagian unit '
          'yang mengganggu komunikasi tim lapangan.',
    ),
    SlaPolicyRule(
      prioritas: SlaPriority.normal,
      label: 'Normal (P3)',
      targetResponJam: 24,
      potonganPenaltiPersen: 1.5,
      deskripsi:
          'Kendala minor pada unit, baterai cepat habis, atau permintaan '
          'penyesuaian frekuensi dan konfigurasi kanal.',
    ),
    SlaPolicyRule(
      prioritas: SlaPriority.rendah,
      label: 'Rendah (P4)',
      targetResponJam: 48,
      potonganPenaltiPersen: 0.5,
      deskripsi:
          'Permintaan inspeksi rutin, konsultasi teknis, atau penggantian '
          'aksesori standar non-kritis.',
    ),
  ];

  final List<ContractModel> _contracts = [
    ContractModel(
      idRequest: 'REQ-202611-0001',
      nomorKontrak: 'TERA/KONT/202611/0001',
      idPelanggan: 'PT-001',
      namaPerusahaan: 'PT Karya Nusantara Mandiri',
      lokasiSite: 'Site Jakarta — Kawasan Industri Pulogadung',
      tanggalMulai: DateTime(2026, 9, 1),
      durasiBulan: 12,
      status: ContractStatus.aktif,
      currentStep: 5,
      slaCompliance: 95.0,
      networkUptime: 99.1,
      slaPenaltyPercent: 5.0,
      tarifDasarBulanan: 2250000,
      sewaEfektifBulanan: 2137500,
      otc: 1500000,
      totalKontrak: 28500000,
      items: const [
        ContractItemModel(
          kodeUnit: 'HT-MOT-CP1660',
          namaUnit: 'Radio HT Motorola CP1660',
          qty: 5,
          hargaSatuanBulanan: 450000,
          spesifikasi: 'UHF/VHF 99 Channel, 5W, Baterai Li-Ion 1600mAh',
        ),
      ],
      dokumenPdfName: 'SPK-TERA-202611-0001.pdf',
      dokumenPdfSize: '1.4 MB',
      dokumenPdfUrl:
          'https://cdn.tera-rental.id/contracts/SPK-TERA-202611-0001.pdf',
      addendums: [
        ContractAddendumModel(
          nomorAddendum: 'ADD-202611-01',
          judul: 'Penyesuaian Kanal Frekuensi Site Jakarta',
          deskripsi:
              'Penambahan 2 kanal khusus operasional gudang dan pembaruan '
              'jadwal preventive maintenance bulanan tanpa perubahan tarif.',
          tanggal: DateTime(2026, 11, 5),
          status: 'Disetujui',
          dokumenPdfName: 'ADD-202611-01.pdf',
        ),
      ],
      logs: [
        ContractActivityLogModel(
          idLog: 'LOG-001-3',
          judul: 'Layanan Aktif & Monitoring SLA Berjalan',
          deskripsi:
              'Seluruh 5 unit Radio HT Motorola CP1660 beroperasi di Site '
              'Jakarta dengan SLA Compliance 95.0% dan Network Uptime 99.1%.',
          timestamp: DateTime(2026, 11, 10, 14, 30),
          aktor: 'Sistem Monitoring TERA',
        ),
        ContractActivityLogModel(
          idLog: 'LOG-001-2',
          judul: 'Instalasi & Serah Terima Perangkat Selesai',
          deskripsi:
              'Tim teknisi menyerahkan 5 unit HT lengkap dengan charger dan '
              'uji jangkauan sinyal area Pulogadung dinyatakan lulus.',
          timestamp: DateTime(2026, 9, 3, 10, 15),
          aktor: 'Tim Teknisi Lapangan TERA',
        ),
        ContractActivityLogModel(
          idLog: 'LOG-001-1',
          judul: 'Kontrak SPK Ditandatangani',
          deskripsi:
              'Dokumen SPK-TERA-202611-0001.pdf resmi berlaku untuk durasi '
              'sewa 12 bulan dengan biaya OTC Rp 1.500.000.',
          timestamp: DateTime(2026, 9, 1, 9, 0),
          aktor: 'PT Karya Nusantara Mandiri',
        ),
      ],
    ),
    ContractModel(
      idRequest: 'REQ-202611-8804',
      nomorKontrak: 'TERA/REQ/202611/8804',
      idPelanggan: 'PT-001',
      namaPerusahaan: 'PT Karya Nusantara Mandiri',
      lokasiSite: 'Site Bekasi — Kawasan MM2100 Cikarang',
      tanggalMulai: DateTime(2026, 12, 1),
      durasiBulan: 24,
      status: ContractStatus.pengajuan,
      currentStep: 2,
      slaCompliance: 100.0,
      networkUptime: 100.0,
      slaPenaltyPercent: 0.0,
      tarifDasarBulanan: 3700000,
      sewaEfektifBulanan: 3700000,
      otc: 2500000,
      totalKontrak: 91300000,
      items: const [
        ContractItemModel(
          kodeUnit: 'RPT-HYT-RD988S',
          namaUnit: 'Repeater Hytera RD988S UHF',
          qty: 2,
          hargaSatuanBulanan: 1850000,
          spesifikasi: 'DMR Tier II/III, Output 50W, Dual Mode Analog-Digital',
        ),
      ],
      dokumenPdfName: 'SPH-TERA-202611-8804.pdf',
      dokumenPdfSize: '860 KB',
      dokumenPdfUrl:
          'https://cdn.tera-rental.id/offers/SPH-TERA-202611-8804.pdf',
      addendums: const [],
      logs: [
        ContractActivityLogModel(
          idLog: 'LOG-8804-2',
          judul: 'Penawaran Harga (SPH) Diterbitkan',
          deskripsi:
              'Surat penawaran sewa 2x Repeater Hytera RD988S UHF durasi 24 '
              'bulan menunggu persetujuan pelanggan.',
          timestamp: DateTime(2026, 11, 22, 11, 20),
          aktor: 'Tim Sales B2B TERA',
        ),
        ContractActivityLogModel(
          idLog: 'LOG-8804-1',
          judul: 'Pengajuan Sewa Baru Diterima',
          deskripsi:
              'Permintaan perangkat repeater untuk Site Bekasi berhasil '
              'dicatat dan masuk tahap review teknis.',
          timestamp: DateTime(2026, 11, 20, 15, 45),
          aktor: 'PT Karya Nusantara Mandiri',
        ),
      ],
    ),
    ContractModel(
      idRequest: 'REQ-202606-0009',
      nomorKontrak: 'TERA/KONT/202606/0009',
      idPelanggan: 'PT-001',
      namaPerusahaan: 'PT Karya Nusantara Mandiri',
      lokasiSite: 'Site Surabaya — Pelabuhan Tanjung Perak',
      tanggalMulai: DateTime(2026, 5, 1),
      durasiBulan: 6,
      status: ContractStatus.selesai,
      currentStep: 5,
      slaCompliance: 100.0,
      networkUptime: 99.9,
      slaPenaltyPercent: 0.0,
      tarifDasarBulanan: 4800000,
      sewaEfektifBulanan: 4800000,
      otc: 2000000,
      totalKontrak: 30800000,
      items: const [
        ContractItemModel(
          kodeUnit: 'BSR-MOT-SLR5300',
          namaUnit: 'Base Station Repeater SLR 5300',
          qty: 2,
          hargaSatuanBulanan: 2400000,
          spesifikasi: 'MOTOTRBO UHF 50W Continuous Duty, Rackmount 1U',
        ),
      ],
      dokumenPdfName: 'SPK-TERA-202606-0009.pdf',
      dokumenPdfSize: '1.8 MB',
      dokumenPdfUrl:
          'https://cdn.tera-rental.id/contracts/SPK-TERA-202606-0009.pdf',
      addendums: const [],
      logs: [
        ContractActivityLogModel(
          idLog: 'LOG-0009-3',
          judul: 'Kontrak Selesai & Pengembalian Perangkat',
          deskripsi:
              'Masa sewa 6 bulan berakhir dengan catatan SLA 100% dan seluruh '
              'perangkat diterima kembali dalam kondisi baik.',
          timestamp: DateTime(2026, 11, 1, 16, 0),
          aktor: 'Tim Operasional TERA',
        ),
        ContractActivityLogModel(
          idLog: 'LOG-0009-2',
          judul: 'Instalasi Base Station Site Surabaya Selesai',
          deskripsi:
              'Pemasangan 2x Base Station Repeater SLR 5300 dan integrasi '
              'antena tower berhasil diverifikasi.',
          timestamp: DateTime(2026, 5, 3, 13, 10),
          aktor: 'Tim Teknisi Regional Jatim',
        ),
        ContractActivityLogModel(
          idLog: 'LOG-0009-1',
          judul: 'Kontrak SPK Ditandatangani',
          deskripsi:
              'Kontrak sewa perangkat komunikasi maritim Site Surabaya aktif '
              'untuk periode Mei–Oktober 2026.',
          timestamp: DateTime(2026, 5, 1, 9, 30),
          aktor: 'PT Karya Nusantara Mandiri',
        ),
      ],
    ),
  ];

  final List<InvoiceModel> _invoices = [
    InvoiceModel(
      idInvoice: 'INV-202611-0014',
      nomorInvoice: 'INV/202611/0014',
      idRequest: 'REQ-202611-0001',
      nomorKontrak: 'TERA/KONT/202611/0001',
      idPelanggan: 'PT-001',
      terminKe: 3,
      periodeLabel: 'November 2026',
      jatuhTempo: DateTime(2026, 11, 30),
      nominalDasar: 2250000,
      potonganSla: 112500,
      nominalTagihan: 2137500,
      status: InvoiceStatus.unpaid,
    ),
    InvoiceModel(
      idInvoice: 'INV-202610-0011',
      nomorInvoice: 'INV/202610/0011',
      idRequest: 'REQ-202611-0001',
      nomorKontrak: 'TERA/KONT/202611/0001',
      idPelanggan: 'PT-001',
      terminKe: 2,
      periodeLabel: 'Oktober 2026',
      jatuhTempo: DateTime(2026, 10, 31),
      nominalDasar: 2250000,
      potonganSla: 0,
      nominalTagihan: 2250000,
      status: InvoiceStatus.verify,
    ),
    InvoiceModel(
      idInvoice: 'INV-202609-0008',
      nomorInvoice: 'INV/202609/0008',
      idRequest: 'REQ-202611-0001',
      nomorKontrak: 'TERA/KONT/202611/0001',
      idPelanggan: 'PT-001',
      terminKe: 1,
      periodeLabel: 'September 2026',
      jatuhTempo: DateTime(2026, 9, 30),
      nominalDasar: 2250000,
      potonganSla: 0,
      nominalTagihan: 2250000,
      status: InvoiceStatus.paid,
    ),
  ];

  final Map<String, PaymentProofModel> _paymentProofs = {
    'INV-202610-0011': PaymentProofModel(
      idInvoice: 'INV-202610-0011',
      tanggalTransfer: DateTime(2026, 10, 29, 14, 10),
      nominal: 2250000,
      namaPengirim: 'PT Karya Nusantara Mandiri',
      bankPengirim: 'Bank Mandiri',
      kodeTransfer: 'TRF-20261029-4821',
      filePath: '/storage/emulated/0/Download/bukti_trf_okt_2026.pdf',
      fileName: 'bukti_trf_okt_2026.pdf',
    ),
    'INV-202609-0008': PaymentProofModel(
      idInvoice: 'INV-202609-0008',
      tanggalTransfer: DateTime(2026, 9, 28, 10, 25),
      nominal: 2250000,
      namaPengirim: 'PT Karya Nusantara Mandiri',
      bankPengirim: 'BCA',
      kodeTransfer: 'TRF-20260928-7319',
      filePath: '/storage/emulated/0/Download/bukti_trf_sep_2026.jpg',
      fileName: 'bukti_trf_sep_2026.jpg',
    ),
  };

  final List<SlaTicketModel> _slaTickets = [
    SlaTicketModel(
      idTicket: 'TKT-202611-004',
      nomorTiket: 'SLA-202611-004',
      idRequest: 'REQ-202611-0001',
      nomorKontrak: 'TERA/KONT/202611/0001',
      idPelanggan: 'PT-001',
      kategori: 'Kerusakan Perangkat',
      prioritas: SlaPriority.kritis,
      maxResponJam: 4,
      unitKode: 'HT-MOT-CP1660',
      unitNama: 'Radio HT Motorola CP1660',
      lokasiSite: 'Site Jakarta — Kawasan Industri Pulogadung',
      jumlahUnit: 2,
      ringkasan: '2 unit HT tidak dapat memancarkan sinyal TX di kanal utama',
      kronologi:
          'Sejak shift pagi pukul 07:30 WIB, 2 unit HT hanya menerima audio '
          '(RX) namun tombol PTT tidak memancarkan suara ke pos keamanan.',
      klaimTukarUnit24Jam: true,
      status: SlaTicketStatus.prosesTeknisi,
      rating: null,
      catatanRating: null,
      createdAt: DateTime(2026, 11, 26, 8, 15),
    ),
    SlaTicketModel(
      idTicket: 'TKT-202611-002',
      nomorTiket: 'SLA-202611-002',
      idRequest: 'REQ-202611-0001',
      nomorKontrak: 'TERA/KONT/202611/0001',
      idPelanggan: 'PT-001',
      kategori: 'Gangguan Sinyal & Audio',
      prioritas: SlaPriority.tinggi,
      maxResponJam: 8,
      unitKode: 'HT-MOT-CP1660',
      unitNama: 'Radio HT Motorola CP1660',
      lokasiSite: 'Site Jakarta — Kawasan Industri Pulogadung',
      jumlahUnit: 1,
      ringkasan: 'Audio noise tinggi dan baterai cepat drop pada unit #04',
      kronologi:
          'Teknisi TERA telah mengganti modul antena dan baterai cadangan '
          'pada 24 Nov 2026. Menunggu konfirmasi uji lapangan dari pelanggan.',
      klaimTukarUnit24Jam: false,
      status: SlaTicketStatus.menungguKonfirmasi,
      rating: null,
      catatanRating: null,
      createdAt: DateTime(2026, 11, 23, 13, 40),
    ),
  ];

  List<SlaPolicyRule> get slaPolicies => List.unmodifiable(_slaPolicies);

  List<ContractModel> get contracts => List.unmodifiable(_contracts);

  List<InvoiceModel> get invoices => List.unmodifiable(_invoices);

  List<SlaTicketModel> get slaTickets => List.unmodifiable(_slaTickets);

  Map<String, PaymentProofModel> get paymentProofs =>
      Map.unmodifiable(_paymentProofs);

  int get unpaidInvoiceCount =>
      _invoices.where((inv) => inv.status == InvoiceStatus.unpaid).length;

  int getUnpaidInvoiceCountByPelanggan(String idPelanggan) {
    return _invoices
        .where(
          (inv) =>
              inv.idPelanggan == idPelanggan &&
              inv.status == InvoiceStatus.unpaid,
        )
        .length;
  }

  List<ContractModel> getContractsByPelanggan(String idPelanggan) {
    return _contracts.where((c) => c.idPelanggan == idPelanggan).toList();
  }

  List<InvoiceModel> getInvoicesByPelanggan(String idPelanggan) {
    return _invoices.where((i) => i.idPelanggan == idPelanggan).toList();
  }

  List<SlaTicketModel> getSlaTicketsByPelanggan(String idPelanggan) {
    return _slaTickets.where((t) => t.idPelanggan == idPelanggan).toList();
  }

  ContractModel? getContractById(String idRequest) {
    for (final contract in _contracts) {
      if (contract.idRequest == idRequest) return contract;
    }
    return null;
  }

  PaymentProofModel? getPaymentProof(String idInvoice) {
    return _paymentProofs[idInvoice];
  }

  List<InvoiceModel> getInvoicesByContract(String idRequest) {
    return _invoices.where((i) => i.idRequest == idRequest).toList();
  }

  List<SlaTicketModel> getSlaTicketsByContract(String idRequest) {
    return _slaTickets.where((t) => t.idRequest == idRequest).toList();
  }

  SlaPolicyRule getPolicyByPriority(SlaPriority prioritas) {
    return _slaPolicies.firstWhere(
      (rule) => rule.prioritas == prioritas,
      orElse: () => _slaPolicies[2],
    );
  }

  void submitPaymentProof(PaymentProofModel proof) {
    _paymentProofs[proof.idInvoice] = proof;

    final invIndex = _invoices.indexWhere(
      (inv) => inv.idInvoice == proof.idInvoice,
    );
    if (invIndex != -1) {
      final updatedInvoice = _invoices[invIndex].copyWith(
        status: InvoiceStatus.verify,
      );
      _invoices[invIndex] = updatedInvoice;

      _appendContractLog(
        idRequest: updatedInvoice.idRequest,
        judul: 'Bukti Pembayaran ${updatedInvoice.nomorInvoice} Diunggah',
        deskripsi:
            'Transfer via ${proof.bankPengirim} (${proof.kodeTransfer}) '
            'sedang menunggu verifikasi tim finance.',
        aktor: proof.namaPengirim,
      );
    }

    notifyListeners();
  }

  SlaTicketModel submitSlaTicket(SlaTicketModel ticket) {
    final now = DateTime.now();
    final seq = (_slaTickets.length + 5).toString().padLeft(3, '0');
    final ym = '${now.year}${now.month.toString().padLeft(2, '0')}';

    final normalized = ticket.copyWith(
      idTicket: ticket.idTicket.isEmpty ? 'TKT-$ym-$seq' : ticket.idTicket,
      nomorTiket: ticket.nomorTiket.isEmpty
          ? 'SLA-$ym-$seq'
          : ticket.nomorTiket,
      status: SlaTicketStatus.terbuka,
      createdAt: ticket.createdAt,
    );

    _slaTickets.insert(0, normalized);

    _appendContractLog(
      idRequest: normalized.idRequest,
      judul: 'Tiket SLA ${normalized.nomorTiket} Dibuat',
      deskripsi:
          '${normalized.kategori} (${normalized.prioritas.label}) — '
          '${normalized.ringkasan}',
      aktor: 'Pelanggan (${normalized.idPelanggan})',
    );

    notifyListeners();
    return normalized;
  }

  void confirmAndRateSla({
    required String idTicket,
    required int rating,
    String? catatanRating,
  }) {
    final index = _slaTickets.indexWhere((t) => t.idTicket == idTicket);
    if (index == -1) return;

    final safeRating = rating.clamp(1, 5);
    final updated = _slaTickets[index].copyWith(
      status: SlaTicketStatus.selesai,
      rating: safeRating,
      catatanRating: catatanRating?.trim().isEmpty == true
          ? null
          : catatanRating?.trim(),
    );
    _slaTickets[index] = updated;

    _appendContractLog(
      idRequest: updated.idRequest,
      judul: 'Tiket SLA ${updated.nomorTiket} Dikonfirmasi Selesai',
      deskripsi:
          'Pelanggan memberikan rating $safeRating/5 bintang'
          '${updated.catatanRating != null ? ': "${updated.catatanRating}"' : '.'}',
      aktor: 'Pelanggan (${updated.idPelanggan})',
    );

    notifyListeners();
  }

  void approveOffer(String idRequest) {
    final index = _contracts.indexWhere((c) => c.idRequest == idRequest);
    if (index == -1) return;

    final current = _contracts[index];
    final nextStep = current.currentStep < 3 ? 3 : current.currentStep;

    _contracts[index] = current.copyWith(
      currentStep: nextStep,
      logs: [
        ContractActivityLogModel(
          idLog: 'LOG-${DateTime.now().millisecondsSinceEpoch}',
          judul: 'Penawaran Harga Disetujui Pelanggan',
          deskripsi:
              'Penawaran ${current.nomorKontrak} disetujui dan berlanjut ke '
              'tahap penerbitan dokumen Kontrak (SPK).',
          timestamp: DateTime.now(),
          aktor: current.namaPerusahaan,
        ),
        ...current.logs,
      ],
    );

    notifyListeners();
  }

  void requestExtendContract({
    required String idRequest,
    required int tambahanBulan,
    String? catatan,
  }) {
    final index = _contracts.indexWhere((c) => c.idRequest == idRequest);
    if (index == -1 || tambahanBulan <= 0) return;

    final current = _contracts[index];
    final now = DateTime.now();
    final ym = '${now.year}${now.month.toString().padLeft(2, '0')}';
    final nextNum = (current.addendums.length + 1).toString().padLeft(2, '0');
    final addendumCode = 'ADD-EXT-$ym-$nextNum';

    final newAddendum = ContractAddendumModel(
      nomorAddendum: addendumCode,
      judul: 'Perpanjangan Kontrak +$tambahanBulan Bulan',
      deskripsi:
          catatan?.trim().isNotEmpty == true
              ? catatan!.trim()
              : 'Pengajuan perpanjangan durasi sewa selama $tambahanBulan bulan '
                  'dengan konfigurasi perangkat yang sama.',
      tanggal: now,
      status: 'Diajukan',
    );

    _contracts[index] = current.copyWith(
      durasiBulan: current.durasiBulan + tambahanBulan,
      totalKontrak:
          current.totalKontrak + (current.tarifDasarBulanan * tambahanBulan),
      addendums: [newAddendum, ...current.addendums],
      logs: [
        ContractActivityLogModel(
          idLog: 'LOG-${now.millisecondsSinceEpoch}',
          judul: 'Pengajuan Perpanjangan Kontrak ($addendumCode)',
          deskripsi:
              'Durasi sewa diajukan bertambah $tambahanBulan bulan menjadi '
              'total ${current.durasiBulan + tambahanBulan} bulan.',
          timestamp: now,
          aktor: current.namaPerusahaan,
        ),
        ...current.logs,
      ],
    );

    notifyListeners();
  }

  void requestAddendum({
    required String idRequest,
    required String judul,
    required String deskripsi,
  }) {
    final index = _contracts.indexWhere((c) => c.idRequest == idRequest);
    if (index == -1) return;

    final current = _contracts[index];
    final now = DateTime.now();
    final ym = '${now.year}${now.month.toString().padLeft(2, '0')}';
    final nextNum = (current.addendums.length + 1).toString().padLeft(2, '0');
    final addendumCode = 'ADD-$ym-$nextNum';

    final newAddendum = ContractAddendumModel(
      nomorAddendum: addendumCode,
      judul: judul.trim(),
      deskripsi: deskripsi.trim(),
      tanggal: now,
      status: 'Diajukan',
    );

    _contracts[index] = current.copyWith(
      addendums: [newAddendum, ...current.addendums],
      logs: [
        ContractActivityLogModel(
          idLog: 'LOG-${now.millisecondsSinceEpoch}',
          judul: 'Pengajuan Addendum $addendumCode',
          deskripsi: '${judul.trim()} — ${deskripsi.trim()}',
          timestamp: now,
          aktor: current.namaPerusahaan,
        ),
        ...current.logs,
      ],
    );

    notifyListeners();
  }

  void _appendContractLog({
    required String idRequest,
    required String judul,
    required String deskripsi,
    required String aktor,
  }) {
    final index = _contracts.indexWhere((c) => c.idRequest == idRequest);
    if (index == -1) return;

    final current = _contracts[index];
    _contracts[index] = current.copyWith(
      logs: [
        ContractActivityLogModel(
          idLog: 'LOG-${DateTime.now().millisecondsSinceEpoch}',
          judul: judul,
          deskripsi: deskripsi,
          timestamp: DateTime.now(),
          aktor: aktor,
        ),
        ...current.logs,
      ],
    );
  }
}
