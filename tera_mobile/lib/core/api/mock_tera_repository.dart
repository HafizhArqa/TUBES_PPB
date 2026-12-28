import 'dart:typed_data';

import 'api_models.dart';
import 'tera_repository.dart';

/// Realistic in-memory Phase 0-1 implementation of [TeraRepository].
///
/// Includes:
/// - Demo user: Jack Karabiner
/// - Primary PT: PT Karya Nusantara Mandiri (B2B 4/4 complete, active invoices & SLA)
/// - Secondary PT: PT Nusantara Logistik Pratama (B2B 2/4 incomplete, isolated data)
/// - Telecom catalog: Motorola CP1660, Hytera RD985S, Icom IC-2300H, etc.
class MockTeraRepository implements TeraRepository {
  MockTeraRepository() {
    _seedInitialData();
  }

  static const String demoToken = 'tera_mock_bearer_token_jack_karabiner_2026';
  static const String demoEmail = 'jack.karabiner@karyanusantara.co.id';
  static const String demoUsername = 'jack.karabiner';
  static const String demoPassword = 'rahasia123456';

  static const List<BankAccountDto> _officialBankAccounts = <BankAccountDto>[
    BankAccountDto(
      bankCode: 'MANDIRI',
      bankName: 'Bank Mandiri',
      accountNumber: '123-00-0987654-1',
      accountHolder: 'PT Utama Telekomindo',
    ),
    BankAccountDto(
      bankCode: 'BCA',
      bankName: 'BCA Giro',
      accountNumber: '789-0123-456',
      accountHolder: 'PT Utama Telekomindo',
    ),
  ];

  late UserDto _user;
  String _currentPassword = 'rahasia123456';
  late int _activePelangganId;
  late List<PelangganDto> _companies;
  late List<UnitDto> _units;
  late Map<int, List<CartItemDto>> _cartsByCompany;
  late List<KontrakSewaDto> _contracts;
  late List<PembayaranInvoiceDto> _invoices;
  late List<SlaPolicyDto> _slaPolicies;
  late List<SlaTicketDto> _slaTickets;
  late List<NotificationItemDto> _notifications;
  final Map<int, CompanyRatingDto> _companyRatings = <int, CompanyRatingDto>{};

  int _nextRequestId = 3001;
  int _nextTicketId = 5005;
  int _nextAddendumId = 9002;
  int _nextPaymentDetailId = 7010;
  int _nextCompanyId = 103;

  void _seedInitialData() {
    final now = DateTime.now();

    _user = const UserDto(
      idUser: 1,
      nama: 'Jack Karabiner',
      username: demoUsername,
      email: demoEmail,
      role: 'pelanggan',
      telepon: '+62 812-9876-5432',
      isEmailVerified: true,
    );
    _currentPassword = demoPassword;

    _activePelangganId = 101;

    _companies = <PelangganDto>[
      const PelangganDto(
        idPelanggan: 101,
        idUser: 1,
        namaPerusahaan: 'PT Karya Nusantara Mandiri',
        npwp: '01.234.567.8-901.000',
        picNama: 'Jack Karabiner',
        telepon: '+62 812-9876-5432',
        teleponKantor: '(021) 5299-4400',
        alamat:
            'Gedung Cyber 2 Tower Lt. 14, Jl. H.R. Rasuna Said Blok X-5 Kav. 13, Jakarta Selatan 12950',
        isNpwpValid: true,
      ),
      const PelangganDto(
        idPelanggan: 102,
        idUser: 1,
        namaPerusahaan: 'PT Nusantara Logistik Pratama',
        npwp: '',
        picNama: 'Jack Karabiner',
        telepon: '+62 812-9876-5432',
        teleponKantor: '(021) 4390-1122',
        alamat: '',
        isNpwpValid: false,
      ),
    ];

    _units = const <UnitDto>[
      UnitDto(
        idUnit: 1,
        kodeUnit: 'HT-MOT-CP1660-U1',
        namaUnit: 'Radio HT Motorola CP1660 (UHF 350-400 MHz)',
        kategori: 'Handy Talky',
        merk: 'MOTOROLA',
        hargaSewaBulanan: 450000,
        hargaBeli: 3650000,
        stokTersedia: 20,
        frekuensi: 'UHF 350â€“400 MHz',
        spesifikasi: '99 Channel, 4W RF Output, Keypad Full, Li-Ion 1750mAh',
        deskripsi:
            'Handy Talky standar industri dengan kejernihan audio tinggi, tahan benturan, dan sudah dikalibrasi frekuensi operasional.',
      ),
      UnitDto(
        idUnit: 2,
        kodeUnit: 'REP-HYT-RD985S-U',
        namaUnit: 'Repeater Hytera RD985S UHF 50W Tier II',
        kategori: 'Repeater',
        merk: 'HYTERA',
        hargaSewaBulanan: 1850000,
        hargaBeli: 28500000,
        stokTersedia: 6,
        frekuensi: 'UHF 400â€“470 MHz',
        spesifikasi: '50W Continuous Duty, DMR Tier II / Analog Mixed Mode',
        deskripsi:
            'Repeater base station 50W untuk cakupan area proyek pertambangan, pelabuhan, dan gedung bertingkat tinggi.',
      ),
      UnitDto(
        idUnit: 3,
        kodeUnit: 'RIG-ICM-IC2300H',
        namaUnit: 'Radio Rig Icom IC-2300H VHF 65W',
        kategori: 'Radio Rig',
        merk: 'ICOM',
        hargaSewaBulanan: 650000,
        hargaBeli: 4200000,
        stokTersedia: 8,
        frekuensi: 'VHF 136â€“174 MHz',
        spesifikasi: '65W RF Power, MIL-STD 810G, 207 Memory Channels',
        deskripsi:
            'Radio rig kendaraan operasional dan pos komando dengan sasis die-cast aluminium untuk operasi non-stop.',
      ),
      UnitDto(
        idUnit: 4,
        kodeUnit: 'HT-MOT-XIRP3688',
        namaUnit: 'HT Motorola XiR P3688 Digital DMR',
        kategori: 'Handy Talky',
        merk: 'MOTOROLA',
        hargaSewaBulanan: 550000,
        hargaBeli: 4450000,
        stokTersedia: 14,
        frekuensi: 'UHF 403â€“470 MHz',
        spesifikasi: 'Analog/Digital DMR, IP54, Baterai Tahan hingga 18,5 Jam',
        deskripsi:
            'Perangkat komunikasi digital dua arah ideal untuk koordinasi gudang logistik, keamanan kawasan, dan konstruksi.',
      ),
      UnitDto(
        idUnit: 5,
        kodeUnit: 'REP-MOT-SLR5300',
        namaUnit: 'Base Station Repeater Motorola SLR 5300',
        kategori: 'Repeater',
        merk: 'MOTOROLA',
        hargaSewaBulanan: 2250000,
        hargaBeli: 36000000,
        stokTersedia: 4,
        frekuensi: 'UHF 400â€“470 MHz',
        spesifikasi: '1U Rack Mount, 50W Continuous, MOTOTRBO Capacity Plus',
        deskripsi:
            'Repeater generasi terbaru hemat daya dengan reliabilitas tinggi untuk jaringan radio korporasi multi-site.',
      ),
      UnitDto(
        idUnit: 6,
        kodeUnit: 'ANT-DMD-F23H',
        namaUnit: 'Antena Omni Diamond F23H 3x5/8Î»',
        kategori: 'Antena',
        merk: 'DIAMOND',
        hargaSewaBulanan: 175000,
        hargaBeli: 1850000,
        stokTersedia: 32,
        frekuensi: 'VHF 144â€“174 MHz',
        spesifikasi: 'Gain 7.8 dBi, Fiberglass Radome, Max Power 200W',
        deskripsi:
            'Antena base station omnidirectional fiberglass tahan cuaca ekstrem untuk memaksimalkan jangkauan repeater.',
      ),
    ];

    _cartsByCompany = <int, List<CartItemDto>>{
      101: <CartItemDto>[
        CartItemDto(unit: _units[0], qty: 5),
        CartItemDto(unit: _units[1], qty: 2),
      ],
      102: <CartItemDto>[],
    };

    _slaPolicies = const <SlaPolicyDto>[
      SlaPolicyDto(
        idPolicy: 1,
        prioritas: SlaPriority.kritis,
        judul: 'Gangguan Repeater / Base Station Down',
        deskripsi:
            'Jaringan repeater utama atau base station site down total sehingga komunikasi operasional terputus.',
        targetResponJam: 1,
        targetSelesaiJam: 6,
        targetResponLabel: '≤ 30 Menit',
        targetSelesaiLabel: '≤ 6j',
        penaltiPersen: 10.0,
      ),
      SlaPolicyDto(
        idPolicy: 2,
        prioritas: SlaPriority.tinggi,
        judul: 'Perangkat Rusak / Tukar Unit 1×24 Jam',
        deskripsi:
            'Perangkat HT/Rig mati total atau rusak berat dan memerlukan pengiriman unit pengganti 1×24 jam.',
        targetResponJam: 1,
        targetSelesaiJam: 12,
        targetResponLabel: '≤ 1 Jam',
        targetSelesaiLabel: '≤ 12j',
        penaltiPersen: 5.0,
      ),
      SlaPolicyDto(
        idPolicy: 3,
        prioritas: SlaPriority.normal,
        judul: 'Gangguan Sinyal, Baterai & Aksesori',
        deskripsi:
            'Gangguan sinyal/frekuensi, degradasi audio, atau kerusakan baterai, antena, dan kabel perangkat.',
        targetResponJam: 2,
        targetSelesaiJam: 24,
        targetResponLabel: '≤ 2 Jam',
        targetSelesaiLabel: '≤ 24j',
        penaltiPersen: 2.0,
      ),
      SlaPolicyDto(
        idPolicy: 4,
        prioritas: SlaPriority.rendah,
        judul: 'Maintenance Berkala & Konsultasi Site',
        deskripsi:
            'Pemeliharaan rutin, kalibrasi kanal frekuensi berkala, dan konsultasi teknis site operasional.',
        targetResponJam: 4,
        targetSelesaiJam: 48,
        targetResponLabel: '≤ 4 Jam',
        targetSelesaiLabel: '≤ 48j',
        penaltiPersen: 1.0,
      ),
    ];

    _contracts = <KontrakSewaDto>[
      KontrakSewaDto(
        idRequest: 1001,
        idKontrak: 501,
        idPelanggan: 101,
        nomorKontrak: 'TERA/KONT/202611/0001',
        judulProyek: 'Sewa Perangkat Radio Operasional Site Jakarta',
        jenisTransaksi: 'sewa',
        status: ContractStatus.aktif,
        lokasiSite: 'Site Jakarta (Warehouse Marunda Hub)',
        durasiBulan: 12,
        skemaBayar: 'Angsuran Bulanan',
        tarifDasarBulanan: 2250000,
        potonganSlaPersen: 5.0,
        biayaOtc: 0,
        slaCompliancePersen: 95.0,
        tanggalPengajuan: now.subtract(const Duration(days: 45)),
        tanggalMulai: now.subtract(const Duration(days: 35)),
        tanggalSelesai: now.add(const Duration(days: 330)),
        dokumenKontrakPath: '/files/kontrak/501/spk_pdf',
        catatanTeknis: 'Kanal UHF 372.500 MHz + baterai cadangan tiap unit.',
        items: const <RentalRequestItemDto>[
          RentalRequestItemDto(
            idItem: 1,
            idRequest: 1001,
            idUnit: 1,
            kodeUnit: 'HT-MOT-CP1660-U1',
            namaUnit: 'Radio HT Motorola CP1660',
            kategori: 'Handy Talky',
            qty: 5,
            hargaSatuanBulanan: 450000,
          ),
        ],
        penawaran: ProyekPenawaranDto(
          idPenawaran: 201,
          idRequest: 1001,
          nomorPenawaran: 'PNW-TERA-202611-0001',
          statusPenawaran: 'disetujui',
          tarifDasarBulanan: 2250000,
          diskonVolumePersen: 0,
          biayaOtc: 0,
          updatedAt: now.subtract(const Duration(days: 40)),
          dokumenPdfPath: '/files/penawaran/201/pdf',
          catatanAdmin: 'SPK telah ditandatangani digital oleh kedua pihak.',
        ),
        addendums: <KontrakAddendumDto>[
          KontrakAddendumDto(
            idAddendum: 9001,
            idKontrak: 501,
            nomorAddendum: 'ADD-202611-01',
            judul: '+2 Unit HT Motorola CP1660',
            deskripsi: 'Penambahan kanal frekuensi keamanan gerbang timur.',
            status: 'Disetujui',
            selisihBiayaBulanan: 900000,
            createdAt: now.subtract(const Duration(days: 12)),
            dokumenPdfPath: '/files/addendum/9001/pdf',
          ),
        ],
        activityLogs: <KontrakActivityLogDto>[
          KontrakActivityLogDto(
            idLog: 1,
            judul: 'Serah Terima & BAST Aktif',
            deskripsi: 'Unit siap operasional di Warehouse Marunda Hub.',
            tanggal: now.subtract(const Duration(days: 35)),
          ),
          KontrakActivityLogDto(
            idLog: 2,
            judul: 'Instalasi & Kalibrasi Frekuensi',
            deskripsi:
                'Teknisi TERA menyelesaikan pemrograman 99 kanal UHF & uji jangkauan.',
            tanggal: now.subtract(const Duration(days: 37)),
          ),
          KontrakActivityLogDto(
            idLog: 3,
            judul: 'Kontrak & DP Diverifikasi',
            deskripsi: 'Dokumen SPK aktif dan DP tahap awal diterima Finance.',
            tanggal: now.subtract(const Duration(days: 39)),
          ),
        ],
      ),
      KontrakSewaDto(
        idRequest: 1002,
        idPelanggan: 101,
        nomorKontrak: 'TERA/REQ/202611/0004',
        judulProyek: 'Pengadaan Repeater Site Bekasi',
        jenisTransaksi: 'sewa',
        status: ContractStatus.penawaran,
        lokasiSite: 'Site Bekasi (Kawasan Industri MM2100)',
        durasiBulan: 24,
        skemaBayar: 'Angsuran Bulanan',
        tarifDasarBulanan: 3700000,
        potonganSlaPersen: 0.0,
        biayaOtc: 2500000,
        slaCompliancePersen: 100.0,
        tanggalPengajuan: now.subtract(const Duration(days: 4)),
        catatanTeknis: 'Termasuk survei elevasi menara dan instalasi kabel feeder.',
        items: const <RentalRequestItemDto>[
          RentalRequestItemDto(
            idItem: 2,
            idRequest: 1002,
            idUnit: 2,
            kodeUnit: 'REP-HYT-RD985S-U',
            namaUnit: 'Repeater Hytera RD985S UHF',
            kategori: 'Repeater',
            qty: 2,
            hargaSatuanBulanan: 1850000,
          ),
        ],
        penawaran: ProyekPenawaranDto(
          idPenawaran: 202,
          idRequest: 1002,
          nomorPenawaran: 'PNW-TERA-202611-0004',
          statusPenawaran: 'menunggu_persetujuan',
          tarifDasarBulanan: 3700000,
          diskonVolumePersen: 5.0,
          biayaOtc: 2500000,
          updatedAt: now.subtract(const Duration(minutes: 10)),
          dokumenPdfPath: '/files/penawaran/202/pdf',
          catatanAdmin:
              'Penawaran telah diperbarui dengan diskon sewa volume 5% untuk tenor 24 bulan.',
        ),
        activityLogs: <KontrakActivityLogDto>[
          KontrakActivityLogDto(
            idLog: 4,
            judul: 'Penawaran Harga Diterbitkan',
            deskripsi: 'Menunggu review & persetujuan PIC pelanggan.',
            tanggal: now.subtract(const Duration(minutes: 10)),
          ),
          KontrakActivityLogDto(
            idLog: 5,
            judul: 'Pengajuan Sewa Masuk',
            deskripsi: 'Permintaan 2x Repeater Hytera RD985S diterima sistem.',
            tanggal: now.subtract(const Duration(days: 4)),
          ),
        ],
      ),
      KontrakSewaDto(
        idRequest: 1003,
        idKontrak: 492,
        idPelanggan: 101,
        nomorKontrak: 'TERA/KONT/202606/0009',
        judulProyek: 'Sewa Repeater Proyek Pelabuhan Surabaya',
        jenisTransaksi: 'sewa',
        status: ContractStatus.selesai,
        lokasiSite: 'Site Surabaya',
        durasiBulan: 6,
        skemaBayar: 'Angsuran Bulanan',
        tarifDasarBulanan: 3000000,
        potonganSlaPersen: 0.0,
        biayaOtc: 0,
        slaCompliancePersen: 100.0,
        tanggalPengajuan: now.subtract(const Duration(days: 200)),
        tanggalMulai: now.subtract(const Duration(days: 190)),
        tanggalSelesai: now.subtract(const Duration(days: 10)),
        dokumenKontrakPath: '/files/kontrak/492/bast_selesai_pdf',
        items: const <RentalRequestItemDto>[
          RentalRequestItemDto(
            idItem: 3,
            idRequest: 1003,
            idUnit: 5,
            kodeUnit: 'REP-MOT-SLR5300',
            namaUnit: 'Base Station Repeater SLR 5300',
            kategori: 'Repeater',
            qty: 2,
            hargaSatuanBulanan: 1500000,
          ),
        ],
        activityLogs: <KontrakActivityLogDto>[
          KontrakActivityLogDto(
            idLog: 6,
            judul: 'Kontrak Selesai & BAST Pengembalian',
            deskripsi: 'Seluruh perangkat dikembalikan dengan performa 100% SLA.',
            tanggal: now.subtract(const Duration(days: 10)),
          ),
        ],
      ),
      // Secondary company isolated contract (PT Nusantara Logistik Pratama)
      KontrakSewaDto(
        idRequest: 2001,
        idPelanggan: 102,
        nomorKontrak: 'TERA/REQ/202611/0011',
        judulProyek: 'Pengajuan Radio Rig Armada Tanjung Priok',
        jenisTransaksi: 'sewa',
        status: ContractStatus.pengajuan,
        lokasiSite: 'Site Pelabuhan Tanjung Priok',
        durasiBulan: 12,
        skemaBayar: 'Angsuran Bulanan',
        tarifDasarBulanan: 2600000,
        potonganSlaPersen: 0.0,
        biayaOtc: 0,
        slaCompliancePersen: 100.0,
        tanggalPengajuan: now.subtract(const Duration(days: 2)),
        catatanTeknis: 'Pemasangan pada 4 unit truk logistik kontainer.',
        items: const <RentalRequestItemDto>[
          RentalRequestItemDto(
            idItem: 4,
            idRequest: 2001,
            idUnit: 3,
            kodeUnit: 'RIG-ICM-IC2300H',
            namaUnit: 'Radio Rig Icom IC-2300H VHF 65W',
            kategori: 'Radio Rig',
            qty: 4,
            hargaSatuanBulanan: 650000,
          ),
        ],
        activityLogs: <KontrakActivityLogDto>[
          KontrakActivityLogDto(
            idLog: 7,
            judul: 'Pengajuan Baru Diterima',
            deskripsi:
                'Tim admin sedang memverifikasi ketersediaan stok dan penawaran.',
            tanggal: now.subtract(const Duration(days: 2)),
          ),
        ],
      ),
    ];

    _invoices = <PembayaranInvoiceDto>[
      PembayaranInvoiceDto(
        idInvoice: 14,
        idKontrak: 501,
        idRequest: 1001,
        idPelanggan: 101,
        nomorInvoice: 'INV/202611/0014',
        nomorKontrak: 'TERA/KONT/202611/0001',
        terminKe: 4,
        periodeLabel: 'Nov 2026',
        jatuhTempo: now.add(const Duration(days: 3)),
        nominalTagihan: 2250000,
        potonganSlaNominal: 112500,
        potonganSlaPersen: 5.0,
        status: InvoiceStatus.belumLunas,
      ),
      PembayaranInvoiceDto(
        idInvoice: 9,
        idKontrak: 501,
        idRequest: 1001,
        idPelanggan: 101,
        nomorInvoice: 'INV/202610/0009',
        nomorKontrak: 'TERA/KONT/202611/0001',
        terminKe: 3,
        periodeLabel: 'Okt 2026',
        jatuhTempo: now.subtract(const Duration(days: 25)),
        nominalTagihan: 2250000,
        potonganSlaNominal: 0,
        potonganSlaPersen: 0.0,
        status: InvoiceStatus.verifikasi,
        detailPembayaran: PembayaranDetailDto(
          idDetail: 7002,
          idInvoice: 9,
          kodeTransfer: 'TRF-20261028-4120',
          tanggalTransfer: now.subtract(const Duration(days: 26)),
          nominalTransfer: 2250000,
          namaPengirim: 'PT Karya Nusantara Mandiri',
          bankPengirim: 'Bank Mandiri',
          buktiTransferPath: '/files/pembayaran/7002/bukti',
          catatanVerifikasi: 'Menunggu verifikasi mutasi tim finance.',
        ),
      ),
      PembayaranInvoiceDto(
        idInvoice: 4,
        idKontrak: 501,
        idRequest: 1001,
        idPelanggan: 101,
        nomorInvoice: 'INV/202609/0004',
        nomorKontrak: 'TERA/KONT/202611/0001',
        terminKe: 2,
        periodeLabel: 'Sep 2026',
        jatuhTempo: now.subtract(const Duration(days: 55)),
        nominalTagihan: 2250000,
        potonganSlaNominal: 0,
        potonganSlaPersen: 0.0,
        status: InvoiceStatus.lunas,
        detailPembayaran: PembayaranDetailDto(
          idDetail: 7001,
          idInvoice: 4,
          kodeTransfer: 'TRF-20260927-7315',
          tanggalTransfer: now.subtract(const Duration(days: 56)),
          nominalTransfer: 2250000,
          namaPengirim: 'PT Karya Nusantara Mandiri',
          bankPengirim: 'Bank Mandiri',
          buktiTransferPath: '/files/pembayaran/7001/bukti',
          catatanVerifikasi: 'Lunas terverifikasi.',
        ),
      ),
    ];

    _slaTickets = <SlaTicketDto>[
      SlaTicketDto(
        idTicket: 5004,
        kodeTicket: 'SLA-202611-004',
        idKontrak: 501,
        idRequest: 1001,
        idPelanggan: 101,
        nomorKontrak: 'TERA/KONT/202611/0001',
        idPolicy: 2,
        prioritas: SlaPriority.tinggi,
        kategoriGangguan: 'Perangkat Rusak / Mati Total (Tinggi)',
        kodeUnit: 'HT-MOT-CP1660-U1',
        namaUnit: 'Radio HT Motorola CP1660',
        jumlahUnit: 1,
        lokasiSite: 'Site Jakarta (Warehouse Marunda Hub)',
        ringkasanKendala: 'Radio HT CP1660 mati mendadak saat shift malam',
        kronologi:
            'Indikator LED padam total setelah pengisian daya penuh selama 4 jam.',
        klaimTukarUnit: true,
        status: SlaTicketStatus.menungguKonfirmasi,
        isMelanggarSla: true,
        penaltiPersen: 5.0,
        createdAt: now.subtract(const Duration(days: 1, hours: 6)),
        progressNote: 'Unit pengganti dikirim ke Site Jakarta via kurir instan.',
      ),
    ];

    _notifications = <NotificationItemDto>[
      NotificationItemDto(
        id: 1,
        idPelanggan: 101,
        type: NotificationType.penawaran,
        title: 'Penawaran Diperbarui',
        body:
            'Admin memperbarui penawaran TERA/REQ/202611/0004 dengan diskon sewa volume.',
        createdAt: now.subtract(const Duration(minutes: 10)),
        targetRoute: '/contracts/1002',
        ctaLabel: 'Lihat Detail',
        contractId: 1002,
      ),
      NotificationItemDto(
        id: 2,
        idPelanggan: 101,
        type: NotificationType.tagihan,
        title: 'Tagihan Terdekat â€¢ H-3',
        body:
            'INV/202611/0014 jatuh tempo 30 Nov â€¢ Rp 2.137.500 (sudah termasuk potongan SLA -5%).',
        createdAt: now.subtract(const Duration(hours: 2)),
        targetRoute: '/installments?status=unpaid&payInvoiceId=14',
        ctaLabel: 'Bayar Sekarang',
        invoiceId: 14,
      ),
      NotificationItemDto(
        id: 3,
        idPelanggan: 101,
        type: NotificationType.sla,
        title: 'Progres SLA-202611-004',
        body: 'Unit pengganti dikirim ke Site Jakarta via kurir instan.',
        createdAt: now.subtract(const Duration(days: 1)),
        targetRoute: '/history?section=sla',
        ctaLabel: 'Pantau SLA',
        contractId: 1001,
      ),
      NotificationItemDto(
        id: 4,
        idPelanggan: 102,
        type: NotificationType.info,
        title: 'Pengajuan Baru Diterima',
        body:
            'Pengajuan TERA/REQ/202611/0011 untuk 4x Radio Rig Icom sedang ditinjau Admin.',
        createdAt: now.subtract(const Duration(hours: 5)),
        targetRoute: '/contracts/2001',
        ctaLabel: 'Lihat Detail',
        contractId: 2001,
      ),
    ];
  }

  // ---- Auth ----
  @override
  Future<AuthSessionDto> login({
    required String identifier,
    required String password,
    bool rememberMe = true,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final normalizedIdentifier = identifier.trim().toLowerCase();
    final normalizedPassword = password.trim();

    if (normalizedIdentifier.isEmpty || normalizedPassword.isEmpty) {
      throw const ApiException(
        message: 'Email/username dan kata sandi wajib diisi.',
        statusCode: 422,
        fieldErrors: <String, List<String>>{
          'identifier': <String>['Email atau username wajib diisi.'],
          'password': <String>['Kata sandi wajib diisi.'],
        },
      );
    }

    final validIdentifiers = <String>{
      demoEmail.toLowerCase(),
      demoUsername.toLowerCase(),
      _user.email.trim().toLowerCase(),
      _user.username.trim().toLowerCase(),
    };
    final isValidIdentifier = validIdentifiers.contains(normalizedIdentifier);
    final isValidPassword =
        normalizedPassword == _currentPassword ||
        normalizedPassword == demoPassword;

    if (!isValidIdentifier || !isValidPassword) {
      throw const ApiException(
        message:
            'Kredensial tidak cocok. Gunakan akun demo: $demoEmail / $demoPassword.',
        statusCode: 422,
        fieldErrors: <String, List<String>>{
          'identifier': <String>[
            'Periksa kembali email/username akun demo Anda.',
          ],
          'password': <String>['Kata sandi tidak sesuai.'],
        },
      );
    }

    return getCurrentSession();
  }

  @override
  bool get isLiveBackend => false;

  @override
  String? get currentAuthUid => null;

  @override
  int get otpLength => 8;

  @override
  String? get lastDevOtpPreview => null;

  @override
  Future<AuthSessionDto?> tryRestoreSession() async => null;

  @override
  Future<AuthSessionDto?> register({
    required String namaPic,
    required String namaPerusahaan,
    required String email,
    required String nomorWa,
    required String password,
    required String passwordConfirmation,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    if (password != passwordConfirmation) {
      throw const ApiException(
        message: 'Konfirmasi kata sandi tidak cocok.',
        statusCode: 422,
        fieldErrors: <String, List<String>>{
          'password_confirmation': <String>[
            'Konfirmasi kata sandi tidak sesuai.',
          ],
        },
      );
    }

    // Per Stitch Screen 2 rule: Nama Perusahaan & WA PIC create an initial
    // pelanggan record (with NPWP & alamat still empty until completed in Profile).
    _user = _user.copyWith(
      nama: namaPic.trim(),
      email: email.trim(),
      telepon: nomorWa.trim(),
    );
    _currentPassword = password.trim();
    final newCompany = PelangganDto(
      idPelanggan: _nextCompanyId++,
      idUser: _user.idUser,
      namaPerusahaan: namaPerusahaan.trim(),
      npwp: '',
      picNama: namaPic.trim(),
      telepon: nomorWa.trim(),
      alamat: '',
      isNpwpValid: false,
    );
    _companies = <PelangganDto>[newCompany, ..._companies];
    _activePelangganId = newCompany.idPelanggan;
    _cartsByCompany[newCompany.idPelanggan] = <CartItemDto>[];
    return null;
  }

  @override
  Future<AuthSessionDto?> verifyRegisterOtp({
    required String email,
    required String otpCode,
    String? picName,
    String? companyName,
    String? phone,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    if (otpCode.trim().length != 6) {
      throw const ApiException(
        message: 'Kode OTP harus terdiri dari 6 digit.',
        statusCode: 422,
      );
    }
    return getCurrentSession();
  }

  @override
  Future<void> resendRegisterOtp({required String email}) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
  }

  @override
  Future<void> requestPasswordReset({required String identifier}) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
  }

  @override
  Future<String> verifyResetOtp({
    required String email,
    required String otpCode,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    if (otpCode.trim().length != 6) {
      throw const ApiException(
        message: 'Kode OTP reset tidak valid.',
        statusCode: 422,
      );
    }
    return 'reset_token_${DateTime.now().millisecondsSinceEpoch}';
  }

  @override
  Future<void> resendResetOtp({required String email}) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
  }

  @override
  Future<void> resetPassword({
    required String email,
    required String token,
    required String password,
    required String passwordConfirmation,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    if (password != passwordConfirmation) {
      throw const ApiException(
        message: 'Konfirmasi kata sandi baru tidak cocok.',
        statusCode: 422,
      );
    }
    _currentPassword = password.trim();
  }

  @override
  Future<void> logout() async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }

  // ---- Dashboard, Multi-PT & Profile ----
  @override
  Future<AuthSessionDto> getCurrentSession() async {
    return AuthSessionDto(
      token: demoToken,
      user: _user,
      companies: List<PelangganDto>.unmodifiable(_companies),
      activePelangganId: _activePelangganId,
    );
  }

  @override
  Future<DashboardSummaryDto> getDashboard(int idPelanggan) async {
    final companyContracts =
        _contracts.where((c) => c.idPelanggan == idPelanggan).toList();
    final companyInvoices =
        _invoices.where((i) => i.idPelanggan == idPelanggan).toList();
    final companyCart = _cartsByCompany[idPelanggan] ?? const <CartItemDto>[];
    final companyNotifs = _notifications
        .where((n) => n.idPelanggan == idPelanggan && !n.isRead)
        .toList();

    final activeContracts =
        companyContracts.where((c) => c.status == ContractStatus.aktif).toList();
    final pendingRequests = companyContracts
        .where(
          (c) =>
              c.status == ContractStatus.pengajuan ||
              c.status == ContractStatus.penawaran,
        )
        .toList();
    final unpaidInvoices = companyInvoices
        .where((i) => i.status == InvoiceStatus.belumLunas)
        .toList();

    final unitAktifDisewa = activeContracts.fold<int>(
      0,
      (sum, contract) => sum + contract.totalUnitQty,
    );
    final sisaTagihan = unpaidInvoices.fold<int>(
      0,
      (sum, inv) => sum + inv.totalKewajiban,
    );
    final totalStockUnits = _units.fold<int>(
      0,
      (sum, unit) => sum + unit.stokTersedia,
    );

    return DashboardSummaryDto(
      idPelanggan: idPelanggan,
      unitAktifDisewa: unitAktifDisewa,
      kontrakBerjalan: activeContracts.length,
      totalAjuan: pendingRequests.length,
      sisaTagihan: sisaTagihan,
      tagihanAktifCount: unpaidInvoices.length,
      katalogSiapSewaUnits: totalStockUnits,
      katalogSiapSewaModels: _units.length,
      featuredUnits: _units.take(4).toList(),
      recentContracts: companyContracts.take(4).toList(),
      cartCount: companyCart.length,
      unpaidInvoiceCount: unpaidInvoices.length,
      unreadNotifCount: companyNotifs.length,
    );
  }

  @override
  Future<PelangganDto> switchPerusahaan(int idPelanggan) async {
    final index = _companies.indexWhere((c) => c.idPelanggan == idPelanggan);
    if (index == -1) {
      throw const ApiException(
        message: 'Entitas perusahaan tidak ditemukan.',
        statusCode: 404,
      );
    }
    _activePelangganId = idPelanggan;
    return _companies[index];
  }

  @override
  Future<UserDto> updatePicProfile({
    required String nama,
    required String username,
    required String email,
    required String telepon,
  }) async {
    _user = _user.copyWith(
      nama: nama.trim(),
      username: username.trim(),
      email: email.trim(),
      telepon: telepon.trim(),
    );
    return _user;
  }

  @override
  Future<PelangganDto> updateCompanyProfile({
    required int idPelanggan,
    required String namaPerusahaan,
    required String npwp,
    required String telepon,
    required String alamat,
    String teleponKantor = '',
  }) async {
    final index = _companies.indexWhere((c) => c.idPelanggan == idPelanggan);
    if (index == -1) {
      throw const ApiException(
        message: 'Perusahaan tidak ditemukan.',
        statusCode: 404,
      );
    }
    final cleanedNpwp = npwp.trim();
    final updated = _companies[index].copyWith(
      namaPerusahaan: namaPerusahaan.trim(),
      npwp: cleanedNpwp,
      telepon: telepon.trim(),
      alamat: alamat.trim(),
      teleponKantor: teleponKantor.trim(),
      isNpwpValid: cleanedNpwp.replaceAll(RegExp(r'[^0-9]'), '').length >= 15,
    );
    _companies[index] = updated;
    return updated;
  }

  @override
  Future<PelangganDto> createCompanyProfile({
    required String namaPerusahaan,
    required String npwp,
    required String picNama,
    required String telepon,
    required String alamat,
    String teleponKantor = '',
  }) async {
    final cleanedNpwp = npwp.trim();
    final created = PelangganDto(
      idPelanggan: _nextCompanyId++,
      idUser: _user.idUser,
      namaPerusahaan: namaPerusahaan.trim(),
      npwp: cleanedNpwp,
      picNama: picNama.trim(),
      telepon: telepon.trim(),
      alamat: alamat.trim(),
      teleponKantor: teleponKantor.trim(),
      isNpwpValid: cleanedNpwp.replaceAll(RegExp(r'[^0-9]'), '').length >= 15,
    );
    _companies = <PelangganDto>[..._companies, created];
    _cartsByCompany[created.idPelanggan] = <CartItemDto>[];
    return created;
  }

  @override
  Future<void> updatePassword({
    required String currentPassword,
    required String newPassword,
    required String newPasswordConfirmation,
  }) async {
    if (newPassword.length < 8) {
      throw const ApiException(
        message: 'Kata sandi baru minimal 8 karakter.',
        statusCode: 422,
      );
    }
    if (newPassword != newPasswordConfirmation) {
      throw const ApiException(
        message: 'Konfirmasi kata sandi baru tidak cocok.',
        statusCode: 422,
      );
    }
  }

  @override
  Future<void> deleteAccount({required String password}) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
  }

  // ---- Catalog & Cart ----
  @override
  Future<List<UnitDto>> getUnits({
    String? search,
    String? kategori,
    bool? inStockOnly,
    String? sortBy,
  }) async {
    Iterable<UnitDto> result = _units;

    if (search != null && search.trim().isNotEmpty) {
      final q = search.trim().toLowerCase();
      result = result.where(
        (u) =>
            u.namaUnit.toLowerCase().contains(q) ||
            u.kodeUnit.toLowerCase().contains(q) ||
            u.merk.toLowerCase().contains(q) ||
            u.kategori.toLowerCase().contains(q),
      );
    }

    if (kategori != null &&
        kategori.trim().isNotEmpty &&
        kategori.toLowerCase() != 'semua') {
      final k = kategori.trim().toLowerCase();
      result = result.where((u) => u.kategori.toLowerCase() == k);
    }

    if (inStockOnly == true) {
      result = result.where((u) => u.stokTersedia > 0);
    }

    final list = result.toList();
    switch (sortBy) {
      case 'price_asc':
        list.sort((a, b) => a.hargaSewaBulanan.compareTo(b.hargaSewaBulanan));
      case 'price_desc':
        list.sort((a, b) => b.hargaSewaBulanan.compareTo(a.hargaSewaBulanan));
      case 'stock_desc':
        list.sort((a, b) => b.stokTersedia.compareTo(a.stokTersedia));
      default:
        break;
    }
    return list;
  }

  @override
  Future<List<CartItemDto>> getCart(int idPelanggan) async {
    return List<CartItemDto>.unmodifiable(
      _cartsByCompany[idPelanggan] ?? const <CartItemDto>[],
    );
  }

  @override
  Future<List<CartItemDto>> addToCart({
    required int idPelanggan,
    required int idUnit,
    int qty = 1,
  }) async {
    final unit = _units.firstWhere(
      (u) => u.idUnit == idUnit,
      orElse: () => throw const ApiException(
        message: 'Unit tidak ditemukan.',
        statusCode: 404,
      ),
    );
    final items = List<CartItemDto>.from(
      _cartsByCompany[idPelanggan] ?? const <CartItemDto>[],
    );
    final existingIdx = items.indexWhere((i) => i.unit.idUnit == idUnit);
    if (existingIdx >= 0) {
      final existing = items[existingIdx];
      final updatedQty = (existing.qty + qty).clamp(1, unit.stokTersedia);
      items[existingIdx] = existing.copyWith(qty: updatedQty);
    } else {
      items.add(CartItemDto(unit: unit, qty: qty.clamp(1, unit.stokTersedia)));
    }
    _cartsByCompany[idPelanggan] = items;
    return List<CartItemDto>.unmodifiable(items);
  }

  @override
  Future<List<CartItemDto>> updateCartItemQty({
    required int idPelanggan,
    required int idUnit,
    required int qty,
  }) async {
    final items = List<CartItemDto>.from(
      _cartsByCompany[idPelanggan] ?? const <CartItemDto>[],
    );
    if (qty <= 0) {
      items.removeWhere((i) => i.unit.idUnit == idUnit);
    } else {
      final idx = items.indexWhere((i) => i.unit.idUnit == idUnit);
      if (idx >= 0) {
        final item = items[idx];
        items[idx] = item.copyWith(qty: qty.clamp(1, item.unit.stokTersedia));
      }
    }
    _cartsByCompany[idPelanggan] = items;
    return List<CartItemDto>.unmodifiable(items);
  }

  @override
  Future<List<CartItemDto>> removeCartItem({
    required int idPelanggan,
    required int idUnit,
  }) async {
    final items = List<CartItemDto>.from(
      _cartsByCompany[idPelanggan] ?? const <CartItemDto>[],
    )..removeWhere((i) => i.unit.idUnit == idUnit);
    _cartsByCompany[idPelanggan] = items;
    return List<CartItemDto>.unmodifiable(items);
  }

  @override
  Future<void> clearCart(int idPelanggan) async {
    _cartsByCompany[idPelanggan] = <CartItemDto>[];
  }

  @override
  Future<KontrakSewaDto> submitRentalRequest({
    required int idPelanggan,
    required String jenisTransaksi,
    required int durasiBulan,
    required String skemaBayar,
    required String lokasiSite,
    String catatanTeknis = '',
    List<CartItemDto>? items,
  }) async {
    final cartItems =
        items ?? _cartsByCompany[idPelanggan] ?? const <CartItemDto>[];
    if (cartItems.isEmpty) {
      throw const ApiException(
        message: 'Keranjang masih kosong. Tambahkan perangkat terlebih dahulu.',
        statusCode: 422,
      );
    }

    final reqId = _nextRequestId++;
    final now = DateTime.now();
    final requestItems = <RentalRequestItemDto>[
      for (var i = 0; i < cartItems.length; i++)
        RentalRequestItemDto(
          idItem: i + 1,
          idRequest: reqId,
          idUnit: cartItems[i].unit.idUnit,
          kodeUnit: cartItems[i].unit.kodeUnit,
          namaUnit: cartItems[i].unit.namaUnit,
          kategori: cartItems[i].unit.kategori,
          qty: cartItems[i].qty,
          hargaSatuanBulanan: cartItems[i].unit.hargaSewaBulanan,
        ),
    ];

    final monthlyTotal = requestItems.fold<int>(
      0,
      (sum, item) => sum + item.subtotalBulanan,
    );
    final codeNum = reqId.toString().padLeft(4, '0');
    final created = KontrakSewaDto(
      idRequest: reqId,
      idPelanggan: idPelanggan,
      nomorKontrak:
          'TERA/REQ/${now.year}${now.month.toString().padLeft(2, '0')}/$codeNum',
      judulProyek: 'Pengajuan Sewa $lokasiSite',
      jenisTransaksi: jenisTransaksi,
      status: ContractStatus.pengajuan,
      lokasiSite: lokasiSite,
      durasiBulan: durasiBulan,
      skemaBayar: skemaBayar,
      tarifDasarBulanan: monthlyTotal,
      potonganSlaPersen: 0.0,
      biayaOtc: 0,
      slaCompliancePersen: 100.0,
      tanggalPengajuan: now,
      catatanTeknis: catatanTeknis,
      items: requestItems,
      activityLogs: <KontrakActivityLogDto>[
        KontrakActivityLogDto(
          idLog: 1,
          judul: 'Pengajuan Sewa Masuk',
          deskripsi: 'Permintaan berhasil dikirim dan menunggu review Admin.',
          tanggal: now,
        ),
      ],
    );

    _contracts = <KontrakSewaDto>[created, ..._contracts];
    _cartsByCompany[idPelanggan] = <CartItemDto>[];
    return created;
  }

  // ---- Installments, Contracts & SLA ----
  @override
  Future<List<PembayaranInvoiceDto>> getInstallments(
    int idPelanggan, {
    InvoiceStatus? status,
    String? search,
  }) async {
    Iterable<PembayaranInvoiceDto> result = _invoices.where(
      (i) => i.idPelanggan == idPelanggan,
    );
    if (status != null) {
      result = result.where((i) => i.status == status);
    }
    if (search != null && search.trim().isNotEmpty) {
      final q = search.trim().toLowerCase();
      result = result.where(
        (i) =>
            i.nomorInvoice.toLowerCase().contains(q) ||
            i.nomorKontrak.toLowerCase().contains(q) ||
            i.periodeLabel.toLowerCase().contains(q),
      );
    }
    return result.toList();
  }

  @override
  Future<PembayaranInvoiceDto> submitPaymentConfirmation({
    required int idInvoice,
    required DateTime tanggalTransfer,
    required int nominalTransfer,
    required String namaPengirim,
    required String bankPengirim,
    required String kodeTransfer,
    String? buktiTransferPath,
    Uint8List? buktiTransferBytes,
    String? buktiTransferFileName,
  }) async {
    final idx = _invoices.indexWhere((i) => i.idInvoice == idInvoice);
    if (idx == -1) {
      throw const ApiException(
        message: 'Faktur tagihan tidak ditemukan.',
        statusCode: 404,
      );
    }
    final detail = PembayaranDetailDto(
      idDetail: _nextPaymentDetailId++,
      idInvoice: idInvoice,
      kodeTransfer: kodeTransfer,
      tanggalTransfer: tanggalTransfer,
      nominalTransfer: nominalTransfer,
      namaPengirim: namaPengirim,
      bankPengirim: bankPengirim,
      buktiTransferPath: buktiTransferPath,
      catatanVerifikasi: 'Menunggu verifikasi finance.',
    );
    final updated = _invoices[idx].copyWith(
      status: InvoiceStatus.verifikasi,
      detailPembayaran: detail,
    );
    _invoices[idx] = updated;
    return updated;
  }

  @override
  Future<List<KontrakSewaDto>> getContracts(
    int idPelanggan, {
    ContractStatus? status,
  }) async {
    Iterable<KontrakSewaDto> result = _contracts.where(
      (c) => c.idPelanggan == idPelanggan,
    );
    if (status != null) {
      result = result.where((c) => c.status == status);
    }
    return result.toList();
  }

  @override
  Future<KontrakSewaDto> getContractDetail(int idRequest) async {
    return _contracts.firstWhere(
      (c) => c.idRequest == idRequest,
      orElse: () => throw const ApiException(
        message: 'Detail kontrak tidak ditemukan.',
        statusCode: 404,
      ),
    );
  }

  @override
  Future<KontrakSewaDto> approveOffer(int idRequest) async {
    final idx = _contracts.indexWhere((c) => c.idRequest == idRequest);
    if (idx == -1) {
      throw const ApiException(
        message: 'Kontrak tidak ditemukan.',
        statusCode: 404,
      );
    }
    final updated = _contracts[idx].copyWith(
      status: ContractStatus.kontrak,
      activityLogs: <KontrakActivityLogDto>[
        KontrakActivityLogDto(
          idLog: _contracts[idx].activityLogs.length + 1,
          judul: 'Penawaran Disetujui Pelanggan',
          deskripsi: 'Melanjutkan ke tahap penerbitan kontrak SPK.',
          tanggal: DateTime.now(),
        ),
        ..._contracts[idx].activityLogs,
      ],
    );
    _contracts[idx] = updated;
    return updated;
  }

  @override
  Future<KontrakSewaDto> extendContract({
    required int idRequest,
    required int tambahanBulan,
    String catatan = '',
  }) async {
    final idx = _contracts.indexWhere((c) => c.idRequest == idRequest);
    if (idx == -1) {
      throw const ApiException(
        message: 'Kontrak tidak ditemukan.',
        statusCode: 404,
      );
    }
    final current = _contracts[idx];
    final updated = current.copyWith(
      durasiBulan: current.durasiBulan + tambahanBulan,
      activityLogs: <KontrakActivityLogDto>[
        KontrakActivityLogDto(
          idLog: current.activityLogs.length + 1,
          judul: 'Pengajuan Perpanjangan +$tambahanBulan Bulan',
          deskripsi: catatan.isEmpty
              ? 'Permintaan perpanjangan tenor sewa dikirim ke Admin.'
              : catatan,
          tanggal: DateTime.now(),
        ),
        ...current.activityLogs,
      ],
    );
    _contracts[idx] = updated;
    return updated;
  }

  @override
  Future<KontrakSewaDto> requestAddendum({
    required int idRequest,
    required String judul,
    required String deskripsi,
  }) async {
    final idx = _contracts.indexWhere((c) => c.idRequest == idRequest);
    if (idx == -1) {
      throw const ApiException(
        message: 'Kontrak tidak ditemukan.',
        statusCode: 404,
      );
    }
    final current = _contracts[idx];
    final now = DateTime.now();
    final addendum = KontrakAddendumDto(
      idAddendum: _nextAddendumId++,
      idKontrak: current.idKontrak ?? current.idRequest,
      nomorAddendum:
          'ADD-${now.year}${now.month.toString().padLeft(2, '0')}-${_nextAddendumId % 100}',
      judul: judul,
      deskripsi: deskripsi,
      status: 'Diajukan',
      selisihBiayaBulanan: 0,
      createdAt: now,
    );
    final updated = current.copyWith(
      addendums: <KontrakAddendumDto>[addendum, ...current.addendums],
    );
    _contracts[idx] = updated;
    return updated;
  }

  @override
  Future<KontrakSewaDto> uploadContractDocument({
    required int idRequest,
    required String fileName,
    required String filePath,
    required int fileSizeBytes,
    Uint8List? fileBytes,
  }) async {
    final idx = _contracts.indexWhere((c) => c.idRequest == idRequest);
    if (idx == -1) {
      throw const ApiException(
        message: 'Kontrak tidak ditemukan.',
        statusCode: 404,
      );
    }
    final current = _contracts[idx];
    final now = DateTime.now();
    final doc = UploadedDocumentDto(
      fileName: fileName,
      filePath: filePath,
      fileSizeBytes: fileSizeBytes,
      uploadedAt: now,
    );
    final updated = current.copyWith(
      uploadedDocument: doc,
      activityLogs: <KontrakActivityLogDto>[
        KontrakActivityLogDto(
          idLog: current.activityLogs.length + 1,
          judul: 'Dokumen Kontrak Diunggah',
          deskripsi: 'Berkas $fileName berhasil diunggah oleh pelanggan.',
          tanggal: now,
        ),
        ...current.activityLogs,
      ],
    );
    _contracts[idx] = updated;
    return updated;
  }

  @override
  Future<KontrakSewaDto> removeContractDocument(int idRequest) async {
    final idx = _contracts.indexWhere((c) => c.idRequest == idRequest);
    if (idx == -1) {
      throw const ApiException(
        message: 'Kontrak tidak ditemukan.',
        statusCode: 404,
      );
    }
    final updated = _contracts[idx].copyWith(clearUploadedDocument: true);
    _contracts[idx] = updated;
    return updated;
  }

  @override
  Future<List<SlaPolicyDto>> getSlaPolicies() async {
    return List<SlaPolicyDto>.unmodifiable(_slaPolicies);
  }

  @override
  Future<List<SlaTicketDto>> getSlaTickets(int idPelanggan) async {
    return _slaTickets.where((t) => t.idPelanggan == idPelanggan).toList();
  }

  @override
  Future<SlaTicketDto> createSlaTicket({
    required int idPelanggan,
    required int idRequest,
    required SlaPriority prioritas,
    required String kategoriGangguan,
    required String kodeUnit,
    required String namaUnit,
    required int jumlahUnit,
    required String lokasiSite,
    required String ringkasanKendala,
    required String kronologi,
    required bool klaimTukarUnit,
    String? buktiLampiranNama,
    String? buktiLampiranPath,
    Uint8List? buktiLampiranBytes,
  }) async {
    final contract = _contracts.firstWhere(
      (c) => c.idRequest == idRequest && c.idPelanggan == idPelanggan,
      orElse: () => throw const ApiException(
        message: 'Kontrak tidak ditemukan.',
        statusCode: 404,
      ),
    );

    // Golden Rule #4: SLA claim is strictly locked to active contracts.
    if (!contract.canClaimSla) {
      throw const ApiException(
        message: 'Klaim SLA hanya tersedia untuk kontrak dengan status Aktif.',
        statusCode: 422,
      );
    }

    final policy = _slaPolicies.firstWhere((p) => p.prioritas == prioritas);
    final id = _nextTicketId++;
    final now = DateTime.now();
    final ticket = SlaTicketDto(
      idTicket: id,
      kodeTicket:
          'SLA-${now.year}${now.month.toString().padLeft(2, '0')}-${(id % 1000).toString().padLeft(3, '0')}',
      idKontrak: contract.idKontrak ?? contract.idRequest,
      idRequest: contract.idRequest,
      idPelanggan: idPelanggan,
      nomorKontrak: contract.nomorKontrak,
      idPolicy: policy.idPolicy,
      prioritas: prioritas,
      kategoriGangguan: kategoriGangguan,
      kodeUnit: kodeUnit,
      namaUnit: namaUnit,
      jumlahUnit: jumlahUnit,
      lokasiSite: lokasiSite,
      ringkasanKendala: ringkasanKendala,
      kronologi: kronologi,
      klaimTukarUnit: klaimTukarUnit,
      status: SlaTicketStatus.terbuka,
      isMelanggarSla: false,
      penaltiPersen: 0.0,
      createdAt: now,
      buktiLampiranNama: buktiLampiranNama,
      buktiLampiranPath: buktiLampiranPath,
      progressNote: 'Laporan gangguan diterima tim teknis TERA.',
    );

    _slaTickets = <SlaTicketDto>[ticket, ..._slaTickets];
    return ticket;
  }

  @override
  Future<SlaTicketDto> confirmSlaTicket({
    required int idTicket,
    required int rating,
    String ulasan = '',
  }) async {
    final idx = _slaTickets.indexWhere((t) => t.idTicket == idTicket);
    if (idx == -1) {
      throw const ApiException(
        message: 'Tiket SLA tidak ditemukan.',
        statusCode: 404,
      );
    }
    final updated = _slaTickets[idx].copyWith(
      status: SlaTicketStatus.selesai,
      rating: rating.clamp(1, 5),
      ulasanPelanggan: ulasan.trim(),
      resolvedAt: DateTime.now(),
      progressNote: 'Terkonfirmasi selesai oleh pelanggan.',
    );
    _slaTickets[idx] = updated;
    return updated;
  }

  @override
  Future<CompanyRatingDto?> getCompanyPerformanceRating(
    int idPelanggan,
  ) async {
    return _companyRatings[idPelanggan];
  }

  @override
  Future<CompanyRatingDto> submitCompanyPerformanceRating({
    required int idPelanggan,
    required int rating,
    String ulasan = '',
  }) async {
    final saved = CompanyRatingDto(
      idPelanggan: idPelanggan,
      rating: rating.clamp(1, 5),
      ulasan: ulasan.trim(),
      updatedAt: DateTime.now(),
    );
    _companyRatings[idPelanggan] = saved;
    return saved;
  }

  // ---- Notifications & Bank Accounts ----
  @override
  Future<List<NotificationItemDto>> getNotifications(int idPelanggan) async {
    return _notifications
        .where((n) => n.idPelanggan == idPelanggan)
        .toList();
  }

  @override
  Future<void> markNotificationRead(int idNotification) async {
    final idx = _notifications.indexWhere((n) => n.id == idNotification);
    if (idx >= 0) {
      _notifications[idx] = _notifications[idx].copyWith(isRead: true);
    }
  }

  @override
  Future<void> markAllNotificationsRead(int idPelanggan) async {
    _notifications = _notifications
        .map(
          (n) => n.idPelanggan == idPelanggan ? n.copyWith(isRead: true) : n,
        )
        .toList();
  }

  @override
  List<BankAccountDto> getOfficialBankAccounts() => _officialBankAccounts;
}

