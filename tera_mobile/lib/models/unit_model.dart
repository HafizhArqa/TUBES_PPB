import '../core/api/api_models.dart';

/// Kategori perangkat telekomunikasi pada katalog B2B TERA.
enum UnitCategory {
  handyTalky('Handy Talky'),
  radioRig('Radio Rig'),
  repeater('Repeater'),
  antena('Antena');

  final String label;
  const UnitCategory(this.label);

  static UnitCategory fromBackendLabel(String raw) {
    final lower = raw.toLowerCase();
    if (lower.contains('repeater') || lower.contains('microwave')) {
      return UnitCategory.repeater;
    }
    if (lower.contains('rig') ||
        lower.contains('base') ||
        lower.contains('hf') ||
        lower.contains('ssb')) {
      return UnitCategory.radioRig;
    }
    if (lower.contains('antena') ||
        lower.contains('antenna') ||
        lower.contains('power') ||
        lower.contains('battery')) {
      return UnitCategory.antena;
    }
    return UnitCategory.handyTalky;
  }
}

/// Representasi model perangkat sesuai entitas database `UNIT` TERA.
class UnitModel {
  final String id;
  final int? remoteId;
  final String sku;
  final String shortCode;
  final String name;
  final String brand;
  final UnitCategory category;
  final String? rawCategory;
  final String imageAsset;
  final String? imageUrl;
  final int monthlyPrice;
  final int buyPrice;
  final int stock;
  final String slaScore;
  final String frequency;
  final String powerOutput;
  final String channels;
  final String protection;
  final String accessories;
  final String description;
  final int releaseOrder;

  const UnitModel({
    required this.id,
    this.remoteId,
    required this.sku,
    required this.shortCode,
    required this.name,
    required this.brand,
    required this.category,
    this.rawCategory,
    required this.imageAsset,
    this.imageUrl,
    required this.monthlyPrice,
    required this.buyPrice,
    required this.stock,
    required this.slaScore,
    required this.frequency,
    required this.powerOutput,
    required this.channels,
    required this.protection,
    required this.accessories,
    required this.description,
    required this.releaseOrder,
  });

  String get displayCategory =>
      (rawCategory != null && rawCategory!.trim().isNotEmpty)
          ? rawCategory!.trim()
          : category.label;

  bool get isLowStock => stock > 0 && stock < 10;
  bool get isOutOfStock => stock <= 0;

  factory UnitModel.fromDto(UnitDto dto, {int releaseOrder = 1}) {
    final cat = UnitCategory.fromBackendLabel(dto.kategori);
    final short = dto.kodeUnit.length > 12
        ? dto.kodeUnit.substring(dto.kodeUnit.length - 10)
        : dto.kodeUnit;
    return UnitModel(
      id: 'unit-${dto.idUnit}',
      remoteId: dto.idUnit,
      sku: dto.kodeUnit,
      shortCode: short,
      name: dto.namaUnit,
      brand: dto.merk.toUpperCase(),
      category: cat,
      rawCategory: dto.kategori,
      imageAsset: _resolveLocalStudioAsset(dto, cat),
      imageUrl: dto.imageUrl,
      monthlyPrice: dto.hargaSewaBulanan,
      buyPrice: dto.hargaBeli,
      stock: dto.stokTersedia,
      slaScore: '99.6%',
      frequency: dto.frekuensi.isNotEmpty ? dto.frekuensi : 'UHF / VHF Enterprise',
      powerOutput: 'Enterprise Grade',
      channels: dto.kategori,
      protection: 'Terkalibrasi • Standar Industri',
      accessories: 'Unit Utama, Charger/Power Supply, Manual & Sertifikat Uji',
      description: dto.deskripsi.isNotEmpty
          ? dto.deskripsi
          : 'Perangkat komunikasi profesional siap deploy dari PT Utama Telekomindo.',
      releaseOrder: releaseOrder,
    );
  }

  static String _resolveLocalStudioAsset(UnitDto dto, UnitCategory cat) {
    final text = '${dto.namaUnit} ${dto.kodeUnit} ${dto.merk}'.toLowerCase();
    if (text.contains('cp1660')) {
      return 'assets/images/units/motorola_cp1660.png';
    }
    if (text.contains('slr') || text.contains('5300')) {
      return 'assets/images/units/motorola_slr5300.png';
    }
    if (text.contains('p8660') || text.contains('p6620')) {
      return 'assets/images/units/motorola_xir_p6620i.jpg';
    }
    if (text.contains('c2620') || text.contains('p3688')) {
      return 'assets/images/units/motorola_xir_p3688.png';
    }
    if (text.contains('m8628') || text.contains('m3688') || text.contains('radio base')) {
      return 'assets/images/units/motorola_xir_m3688.jpg';
    }
    if (text.contains('hytera') && text.contains('rd988')) {
      return 'assets/images/units/hytera_rd988s.png';
    }
    if (text.contains('icom') && text.contains('2300')) {
      return 'assets/images/units/icom_ic2300h.png';
    }
    if (text.contains('barrett') || text.contains('hf ssb')) {
      return 'assets/images/units/hytera_md788.png';
    }
    if (text.contains('microwave') || text.contains('ericsson')) {
      return 'assets/images/units/icom_fr5300.webp';
    }
    return switch (cat) {
      UnitCategory.handyTalky => 'assets/images/units/motorola_cp1660.png',
      UnitCategory.radioRig => 'assets/images/units/motorola_xir_m3688.jpg',
      UnitCategory.repeater => 'assets/images/units/motorola_slr5300.png',
      UnitCategory.antena => 'assets/images/units/hustler_g7440.jpg',
    };
  }
}

/// 12 model perangkat siap sewa sesuai katalog PT Utama Telekomindo (TERA).
const List<UnitModel> defaultCatalogUnits = [
  UnitModel(
    id: 'unit-01',
    sku: 'HT-MOT-CP1660-U1',
    shortCode: 'CP1660-U1',
    name: 'Radio HT Motorola CP1660 UHF',
    brand: 'MOTOROLA',
    category: UnitCategory.handyTalky,
    imageAsset: 'assets/images/units/motorola_cp1660.png',
    monthlyPrice: 450000,
    buyPrice: 4250000,
    stock: 20,
    slaScore: '99.6%',
    frequency: 'UHF 350–400 MHz / 403–447 MHz',
    powerOutput: '4W / 5W',
    channels: '99 Channel',
    protection: 'IP54 • MIL-STD 810F',
    accessories: 'Baterai Li-Ion 1500mAh, Desktop Charger, Antena, Belt Clip',
    description:
        'Radio genggam tangguh untuk operasional keamanan, logistik, dan proyek konstruksi. Dilengkapi keypad penuh untuk pemrograman cepat di lapangan.',
    releaseOrder: 12,
  ),
  UnitModel(
    id: 'unit-02',
    sku: 'RIG-ICM-IC2300H',
    shortCode: 'IC-2300H',
    name: 'Radio Rig Icom IC-2300H VHF',
    brand: 'ICOM',
    category: UnitCategory.radioRig,
    imageAsset: 'assets/images/units/icom_ic2300h.png',
    monthlyPrice: 650000,
    buyPrice: 5900000,
    stock: 8,
    slaScore: '99.5%',
    frequency: 'VHF 136–174 MHz',
    powerOutput: '65W RF Output',
    channels: '207 Memory Channel',
    protection: 'MIL-STD 810G • Die-Cast Aluminum',
    accessories: 'Hand Mic HM-133V, Mounting Bracket, Kabel DC, Fuse Cadangan',
    description:
        'Radio mobile base station berdaya tinggi 65 Watt dengan pendingin aluminium solid. Ideal untuk pos komando, armada tambang, dan kendaraan operasional.',
    releaseOrder: 11,
  ),
  UnitModel(
    id: 'unit-03',
    sku: 'RPT-HYT-RD988S',
    shortCode: 'RD988S-U',
    name: 'Repeater Hytera RD988S UHF',
    brand: 'HYTERA',
    category: UnitCategory.repeater,
    imageAsset: 'assets/images/units/hytera_rd988s.png',
    monthlyPrice: 1850000,
    buyPrice: 28500000,
    stock: 5,
    slaScore: '99.8%',
    frequency: 'UHF 400–470 MHz (Dual Mode)',
    powerOutput: '50W Continuous Duty',
    channels: 'DMR Tier II / Analog Auto-Detect',
    protection: 'Rack Mount 2U • Dual Cooling Fan',
    accessories: 'Power Cable, Bracket Rack 19", Manual Kalibrasi Frekuensi',
    description:
        'Repeater profesional DMR Tier II mendukung IP Site Connect untuk memperluas jangkauan komunikasi antar gedung, kawasan industri, dan area tambang.',
    releaseOrder: 10,
  ),
  UnitModel(
    id: 'unit-04',
    sku: 'HT-MOT-XIR-P3688',
    shortCode: 'XIR-P3688',
    name: 'HT Motorola XiR P3688 Digital',
    brand: 'MOTOROLA',
    category: UnitCategory.handyTalky,
    imageAsset: 'assets/images/units/motorola_xir_p3688.png',
    monthlyPrice: 550000,
    buyPrice: 5150000,
    stock: 14,
    slaScore: '99.6%',
    frequency: 'UHF 403–470 MHz / VHF 136–174 MHz',
    powerOutput: '4W (UHF) / 5W (VHF)',
    channels: '16 Channel • Dual Capacity Direct',
    protection: 'IP54 • Tahan Debu & Percikan',
    accessories: 'Baterai Li-Ion 2250mAh, Charger IMPRES, Antena Stubby',
    description:
        'Handy talky digital DMR kelas bisnis dengan audio jernih dan masa pakai baterai 40% lebih panjang dibanding mode analog konvensional.',
    releaseOrder: 9,
  ),
  UnitModel(
    id: 'unit-05',
    sku: 'HT-HYT-PD408',
    shortCode: 'PD408-U',
    name: 'Radio HT Hytera PD408 Digital UHF',
    brand: 'HYTERA',
    category: UnitCategory.handyTalky,
    imageAsset: 'assets/images/units/hytera_pd408.png',
    monthlyPrice: 390000,
    buyPrice: 3650000,
    stock: 32,
    slaScore: '99.4%',
    frequency: 'UHF 400–470 MHz',
    powerOutput: '4W / 1W Selectable',
    channels: '48 Channel (3 Zona)',
    protection: 'IP55 • MIL-STD-810 C/D/E/F/G',
    accessories: 'Baterai 1500mAh (16 Jam), Charger, Strap, Belt Clip',
    description:
        'Pilihan ekonomis berstandar industri untuk kebutuhan tim dalam jumlah besar seperti event korporasi, manufaktur, dan pergudangan.',
    releaseOrder: 8,
  ),
  UnitModel(
    id: 'unit-06',
    sku: 'HT-MOT-P6620I',
    shortCode: 'P6620i',
    name: 'Radio HT Motorola XiR P6620i DMR',
    brand: 'MOTOROLA',
    category: UnitCategory.handyTalky,
    imageAsset: 'assets/images/units/motorola_xir_p6620i.jpg',
    monthlyPrice: 680000,
    buyPrice: 6950000,
    stock: 12,
    slaScore: '99.7%',
    frequency: 'UHF 403–527 MHz Digital DMR',
    powerOutput: '4W Digital / Analog',
    channels: '256 Channel • Layar Monokrom',
    protection: 'IP67 Waterproof • HazLoc Ready',
    accessories: 'Baterai IMPRES 2100mAh, Charger, Klip Sabuk, Antena',
    description:
        'Handy talky premium tahan air IP67 dengan fitur Intelligent Audio, Bluetooth, dan manajemen pemrograman jarak jauh.',
    releaseOrder: 7,
  ),
  UnitModel(
    id: 'unit-07',
    sku: 'RIG-MOT-M3688',
    shortCode: 'M3688-U',
    name: 'Radio Rig Motorola XiR M3688',
    brand: 'MOTOROLA',
    category: UnitCategory.radioRig,
    imageAsset: 'assets/images/units/motorola_xir_m3688.jpg',
    monthlyPrice: 780000,
    buyPrice: 7800000,
    stock: 9,
    slaScore: '99.6%',
    frequency: 'UHF 403–470 MHz',
    powerOutput: '40W Digital / Analog',
    channels: '160 Channel • Display Numerik',
    protection: 'IP54 • Heavy-Duty Mobile Unit',
    accessories: 'Palm Microphone, Mounting Trunnion, Kabel Power 3m',
    description:
        'Radio mobile MOTOTRBO dengan kejernihan suara digital tinggi untuk koordinasi armada angkut, bandara, dan control room site.',
    releaseOrder: 6,
  ),
  UnitModel(
    id: 'unit-08',
    sku: 'RIG-HYT-MD788',
    shortCode: 'MD788-D',
    name: 'Radio Rig Hytera MD788 Digital',
    brand: 'HYTERA',
    category: UnitCategory.radioRig,
    imageAsset: 'assets/images/units/hytera_md788.png',
    monthlyPrice: 820000,
    buyPrice: 8400000,
    stock: 6,
    slaScore: '99.7%',
    frequency: 'UHF 400–470 MHz',
    powerOutput: '45W RF Output',
    channels: '1024 Channel • Layar Warna 2.0"',
    protection: 'IP54 • MIL-STD 810G',
    accessories: 'Hand Mic, Mounting Kit, Antena GPS Eksternal Opsional',
    description:
        'Radio rig digital kelas enterprise dilengkapi layar warna tajam serta dukungan pengiriman pesan teks singkat maupun telemetri.',
    releaseOrder: 5,
  ),
  UnitModel(
    id: 'unit-09',
    sku: 'RPT-MOT-SLR5300',
    shortCode: 'SLR-5300',
    name: 'Repeater Motorola SLR 5300 50W',
    brand: 'MOTOROLA',
    category: UnitCategory.repeater,
    imageAsset: 'assets/images/units/motorola_slr5300.png',
    monthlyPrice: 2450000,
    buyPrice: 38000000,
    stock: 3,
    slaScore: '99.9%',
    frequency: 'UHF 400–470 MHz MOTOTRBO',
    powerOutput: '50W Continuous • 1U Slim',
    channels: '64 Channel • Capacity Plus',
    protection: 'Chassis 1U Modular • Efisiensi Daya',
    accessories: 'Kabel AC/DC Backup, Rack Ear Kit, Laporan Uji RF',
    description:
        'Repeater generasi terbaru MOTOTRBO 1U hemat ruang dengan keandalan operasional 24/7 untuk jaringan komunikasi misi kritis.',
    releaseOrder: 4,
  ),
  UnitModel(
    id: 'unit-10',
    sku: 'RPT-ICM-FR5300',
    shortCode: 'FR5300-V',
    name: 'Repeater Icom IC-FR5300 VHF',
    brand: 'ICOM',
    category: UnitCategory.repeater,
    imageAsset: 'assets/images/units/icom_fr5300.webp',
    monthlyPrice: 1950000,
    buyPrice: 31200000,
    stock: 4,
    slaScore: '99.7%',
    frequency: 'VHF 136–174 MHz IDAS / Analog',
    powerOutput: '50W RF Output',
    channels: '32 Channel • Multi-Site Trunking',
    protection: 'Rack Mount 2U • Proteksi Thermal',
    accessories: 'Power Cord, Bracket Rack, Panduan Integrasi Duplexer',
    description:
        'Repeater VHF serbaguna yang mendukung ekspansi dua modul RF dalam satu chassis untuk area perkebunan, pelabuhan, dan tambang.',
    releaseOrder: 3,
  ),
  UnitModel(
    id: 'unit-11',
    sku: 'ANT-DMD-F23H',
    shortCode: 'F23H-VHF',
    name: 'Antena Omni Diamond F23H VHF',
    brand: 'DIAMOND',
    category: UnitCategory.antena,
    imageAsset: 'assets/images/units/diamond_f23h.jpg',
    monthlyPrice: 175000,
    buyPrice: 2350000,
    stock: 18,
    slaScore: '99.5%',
    frequency: 'VHF 144–174 MHz Tunable',
    powerOutput: 'Max 200W • Gain 7.8 dBi',
    channels: 'Omnidirectional 360°',
    protection: 'Fiberglass 3-Section • Tahan Angin',
    accessories: 'U-Bolt Clamp Tiang, Radial Kit, Konektor M-Female',
    description:
        'Antena omnidirectional fiberglass tinggi 4.6 meter untuk memaksimalkan pancaran Radio Rig maupun Repeater VHF di tower site.',
    releaseOrder: 2,
  ),
  UnitModel(
    id: 'unit-12',
    sku: 'ANT-HST-G7440',
    shortCode: 'G7-440',
    name: 'Antena Base Hustler G7-440 UHF',
    brand: 'HUSTLER',
    category: UnitCategory.antena,
    imageAsset: 'assets/images/units/hustler_g7440.jpg',
    monthlyPrice: 225000,
    buyPrice: 3100000,
    stock: 11,
    slaScore: '99.6%',
    frequency: 'UHF 430–470 MHz',
    powerOutput: 'Max 600W • Gain 7 dBd',
    channels: 'Collinear Industrial Omnidirectional',
    protection: 'Heavy-Duty Fiberglass • Anti Korosi',
    accessories: 'Heavy Clamp Mount, Konektor N-Female, Sealant Tape',
    description:
        'Antena collinear kelas komersial dengan gain tinggi dan daya tahan cuaca ekstrem untuk repeater UHF site pertambangan maupun gedung bertingkat.',
    releaseOrder: 1,
  ),
];
