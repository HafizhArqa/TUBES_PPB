import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../constants/app_colors.dart';
import '../core/api/api_models.dart' as api;
import '../core/router/app_router.dart';
import '../core/state/tera_sync_service.dart';
import '../models/app_state.dart';
import '../models/catalog_cart_state.dart';
import '../models/unit_model.dart';
import '../utils/currency_formatter.dart';
import '../widgets/app_dialogs.dart';
import '../widgets/catalog_device_illustrations.dart';
import '../widgets/device_illustrations.dart';
import '../widgets/tera_brand_header.dart';
import 'notification_screen.dart';
import 'profile_screen.dart';
import 'help_center_screen.dart';

class HomeScreen extends StatefulWidget {
  final ValueChanged<int> onSwitchTab;

  const HomeScreen({super.key, required this.onSwitchTab});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final PageController _promoController = PageController();
  final ScrollController _productScrollController = ScrollController();
  PageController? _statPageController;
  TextEditingController? _searchController;
  int _promoIndex = 0;
  int _productIndex = 0;
  int? _selectedStatTab = 0;
  String? _searchQuery;
  String? _selectedCategory;
  String? _selectedBrand;

  PageController get _statController => _statPageController ??= PageController(
    initialPage: (_selectedStatTab ?? 0).clamp(0, _statTabs.length - 1),
  );

  TextEditingController get _searchCtrl =>
      _searchController ??= TextEditingController();

  bool get _hasActiveFilter =>
      (_selectedCategory != null && _selectedCategory != 'Semua') ||
      (_selectedBrand != null && _selectedBrand != 'Semua');

  List<_ProductData> get _sourceProducts {
    final catalog = CatalogCartState.instance;
    if (!catalog.isSyncedWithBackend || catalog.catalogUnits.isEmpty) {
      return _products;
    }
    return catalog.catalogUnits
        .map(
          (u) => _ProductData(
            category: u.displayCategory,
            sku: u.sku,
            title: u.name,
            price: TeraFormatter.rupiah(u.monthlyPrice),
            stock: 'Stok ${u.stock}',
            brand: u.brand.toUpperCase(),
            spec: '${u.frequency} • ${u.protection}',
            isRepeater: u.category == UnitCategory.repeater,
            sourceUnit: u,
          ),
        )
        .toList();
  }

  List<_StatTabData> _resolveStatTabs(AppState state) {
    final summary = state.dashboardSummary;
    if (!state.isSyncedWithBackend || summary == null) {
      return _statTabs;
    }
    return [
      _StatTabData(
        tabLabel: 'Unit Aktif',
        title: 'Unit Aktif Disewa',
        value: '${summary.unitAktifDisewa} Unit',
        subtitle: 'Perangkat beroperasi di lokasi site',
        badgeText: summary.unitAktifDisewa > 0 ? 'On-Site' : 'Belum Ada',
        dotColor: const Color(0xFF34D399),
        icon: Icons.cell_tower_rounded,
        iconColor: AppColors.primaryBlue,
        iconBg: const Color(0xFFD6E6FF),
        actionText: 'Lihat Unit Aktif',
        targetTab: 1,
      ),
      _StatTabData(
        tabLabel: 'Kontrak',
        title: 'Kontrak Berjalan',
        value: '${summary.kontrakBerjalan} Kontrak',
        subtitle: 'Status sewa & pengajuan perusahaan',
        badgeText: '${summary.totalAjuan} Ajuan',
        dotColor: const Color(0xFF60A5FA),
        icon: Icons.description_rounded,
        iconColor: AppColors.primaryBlue,
        iconBg: const Color(0xFFD6E6FF),
        actionText: 'Semua Kontrak',
        targetTab: 4,
      ),
      _StatTabData(
        tabLabel: 'Tagihan',
        title: 'Sisa Tagihan',
        value: TeraFormatter.rupiah(summary.sisaTagihan),
        subtitle: summary.tagihanAktifCount > 0
            ? '${summary.tagihanAktifCount} invoice menunggu pembayaran'
            : 'Tidak ada tagihan jatuh tempo',
        badgeText: '${summary.tagihanAktifCount} Aktif',
        dotColor: const Color(0xFFFBBF24),
        icon: Icons.account_balance_wallet_rounded,
        iconColor: AppColors.primaryBlue,
        iconBg: const Color(0xFFD6E6FF),
        actionText: 'Cek Angsuran',
        targetTab: 3,
      ),
      _StatTabData(
        tabLabel: 'Katalog',
        title: 'Katalog Siap Sewa',
        value: '${summary.katalogSiapSewaUnits} Unit',
        subtitle: 'Pilihan perangkat siap deploy dari gudang TERA',
        badgeText: '${summary.katalogSiapSewaModels} Model',
        dotColor: const Color(0xFF38BDF8),
        icon: Icons.inventory_2_rounded,
        iconColor: AppColors.primaryBlue,
        iconBg: const Color(0xFFD6E6FF),
        actionText: 'Lihat Katalog',
        targetTab: 1,
      ),
    ];
  }

  // Filter daftar perangkat berdasarkan kata kunci pencarian dan filter pilihan
  List<_ProductData> get _filteredProducts {
    final query = (_searchQuery ?? '').trim().toLowerCase();
    final category = _selectedCategory ?? 'Semua';
    final brand = _selectedBrand ?? 'Semua';

    return _sourceProducts.where((p) {
      final matchesCategory = category == 'Semua' || p.category == category;
      final matchesBrand = brand == 'Semua' || p.brand == brand;
      final matchesQuery =
          query.isEmpty ||
          p.title.toLowerCase().contains(query) ||
          p.category.toLowerCase().contains(query) ||
          p.brand.toLowerCase().contains(query) ||
          p.sku.toLowerCase().contains(query);
      return matchesCategory && matchesBrand && matchesQuery;
    }).toList();
  }

  static const List<_StatTabData> _statTabs = [
    _StatTabData(
      tabLabel: 'Unit Aktif',
      title: 'Unit Aktif Disewa',
      value: '15 Unit',
      subtitle: 'Perangkat beroperasi di lokasi site',
      badgeText: 'On-Site',
      dotColor: Color(0xFF34D399),
      icon: Icons.cell_tower_rounded,
      iconColor: AppColors.primaryBlue,
      iconBg: Color(0xFFD6E6FF),
      actionText: 'Lihat Unit Aktif',
      targetTab: 1,
    ),
    _StatTabData(
      tabLabel: 'Kontrak',
      title: 'Kontrak Berjalan',
      value: '2 Kontrak',
      subtitle: 'Status sewa & pengajuan perusahaan',
      badgeText: '3 Ajuan',
      dotColor: Color(0xFF60A5FA),
      icon: Icons.description_rounded,
      iconColor: AppColors.primaryBlue,
      iconBg: Color(0xFFD6E6FF),
      actionText: 'Semua Kontrak',
      targetTab: 4,
    ),
    _StatTabData(
      tabLabel: 'Tagihan',
      title: 'Sisa Tagihan',
      value: 'Rp 2.250.000',
      subtitle: 'Jatuh tempo terdekat 30 Nov 2026',
      badgeText: '1 Aktif',
      dotColor: Color(0xFFFBBF24),
      icon: Icons.account_balance_wallet_rounded,
      iconColor: AppColors.primaryBlue,
      iconBg: Color(0xFFD6E6FF),
      actionText: 'Cek Angsuran',
      targetTab: 3,
    ),
    _StatTabData(
      tabLabel: 'Katalog',
      title: 'Katalog Siap Sewa',
      value: '84 Unit',
      subtitle: 'Pilihan Radio HT & Repeater tersedia',
      badgeText: '12 Model',
      dotColor: Color(0xFF38BDF8),
      icon: Icons.inventory_2_rounded,
      iconColor: AppColors.primaryBlue,
      iconBg: Color(0xFFD6E6FF),
      actionText: 'Lihat Katalog',
      targetTab: 1,
    ),
  ];

  static const List<_ProductData> _products = [
    _ProductData(
      category: 'Handy Talky',
      sku: 'HT-MOT-CP1660-U1',
      title: 'Radio HT Motorola CP1660 (UHF 350–400 MHz)',
      price: 'Rp 450.000',
      stock: 'Stok 20',
      brand: 'MOTOROLA',
      spec: '99 Channel • Daya 4W/5W • Baterai Li-Ion 1500mAh • IP54',
      isRepeater: false,
    ),
    _ProductData(
      category: 'Repeater Base',
      sku: 'REP-HYT-RD988S',
      title: 'Repeater Hytera RD988S 50W Tier II',
      price: 'Rp 1.850.000',
      stock: 'Stok 5',
      brand: 'HYTERA',
      spec: 'Dual Mode Analog/DMR • Output 50W • IP Site Connect',
      isRepeater: true,
    ),
    _ProductData(
      category: 'Handy Talky',
      sku: 'HT-HYT-PD408',
      title: 'Radio HT Hytera PD408 Digital UHF',
      price: 'Rp 390.000',
      stock: 'Stok 32',
      brand: 'HYTERA',
      spec: 'Dual Mode Analog/Digital • Baterai 16 Jam • Standar MIL-STD',
      isRepeater: false,
    ),
  ];

  final List<_PromoSlide> _promoSlides = const [
    _PromoSlide(
      tag: 'INFRASTRUKTUR B2B',
      title: 'Solusi Radio Komunikasi & Repeater Standar Industri',
      cta: 'Lihat Katalog',
      icon: Icons.cell_tower_rounded,
      gradientColors: [Color(0xFF0F172A), Color(0xFF1E3A8A)],
    ),
    _PromoSlide(
      tag: 'GARANSI KORPORASI',
      title: 'Jaminan SLA 99.6% & Unit Pengganti Cepat 1x24 Jam',
      cta: 'Cek Layanan',
      icon: Icons.verified_user_rounded,
      gradientColors: [Color(0xFF0B2545), Color(0xFF134074)],
    ),
    _PromoSlide(
      tag: 'SEWA FLEKSIBEL',
      title: 'Diskon Volume Korporasi untuk Kontrak 12–24 Bulan',
      cta: 'Hubungi Admin',
      icon: Icons.auto_awesome_rounded,
      gradientColors: [Color(0xFF111827), Color(0xFF1D4ED8)],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _productScrollController.addListener(_onProductScroll);
  }

  // Update indikator titik saat list produk digeser
  void _onProductScroll() {
    final total = _filteredProducts.length;
    if (!_productScrollController.hasClients || total <= 1) return;
    final maxExtent = _productScrollController.position.maxScrollExtent;
    if (maxExtent <= 0) return;
    final ratio = (_productScrollController.offset / maxExtent).clamp(0.0, 1.0);
    final newIndex = (ratio * (total - 1)).round();
    if (newIndex != _productIndex) {
      setState(() => _productIndex = newIndex);
    }
  }

  // Geser list produk ke index tertentu lewat tombol panah atau klik titik
  void _scrollToProduct(int index) {
    final total = _filteredProducts.length;
    if (!_productScrollController.hasClients || total <= 1) return;
    final clamped = index.clamp(0, total - 1);
    final maxExtent = _productScrollController.position.maxScrollExtent;
    final targetOffset = (maxExtent * (clamped / (total - 1))).clamp(
      0.0,
      maxExtent,
    );
    setState(() => _productIndex = clamped);
    _productScrollController.animateTo(
      targetOffset,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  // Reset semua filter dan pencarian perangkat
  void _resetProductFilter() {
    _searchCtrl.clear();
    setState(() {
      _searchQuery = '';
      _selectedCategory = 'Semua';
      _selectedBrand = 'Semua';
      _productIndex = 0;
    });
    if (_productScrollController.hasClients) {
      _productScrollController.jumpTo(0);
    }
  }

  // Bottom sheet pilihan filter kategori & merk perangkat
  void _showFilterSheet(BuildContext context) {
    String tempCategory = _selectedCategory ?? 'Semua';
    String tempBrand = _selectedBrand ?? 'Semua';
    final source = _sourceProducts;
    final categories = <String>[
      'Semua',
      ...source.map((p) => p.category).toSet(),
    ];
    final brands = <String>['Semua', ...source.map((p) => p.brand).toSet()];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Filter Perangkat',
                          style: TextStyle(
                            fontSize: AppFontSize.title,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            setModalState(() {
                              tempCategory = 'Semua';
                              tempBrand = 'Semua';
                            });
                          },
                          child: const Text(
                            'Reset',
                            style: TextStyle(
                              fontSize: AppFontSize.description,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryBlue,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Kategori Perangkat',
                      style: TextStyle(
                        fontSize: AppFontSize.subtitle,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: categories.map((cat) {
                        final selected = tempCategory == cat;
                        return ChoiceChip(
                          label: Text(cat),
                          selected: selected,
                          onSelected: (_) =>
                              setModalState(() => tempCategory = cat),
                          selectedColor: AppColors.primaryBlue,
                          backgroundColor: AppColors.scaffoldBg,
                          side: BorderSide(
                            color: selected
                                ? AppColors.primaryBlue
                                : AppColors.border,
                          ),
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: selected
                                ? Colors.white
                                : AppColors.textPrimary,
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Merk',
                      style: TextStyle(
                        fontSize: AppFontSize.subtitle,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: brands.map((brand) {
                        final selected = tempBrand == brand;
                        return ChoiceChip(
                          label: Text(brand),
                          selected: selected,
                          onSelected: (_) =>
                              setModalState(() => tempBrand = brand),
                          selectedColor: AppColors.primaryBlue,
                          backgroundColor: AppColors.scaffoldBg,
                          side: BorderSide(
                            color: selected
                                ? AppColors.primaryBlue
                                : AppColors.border,
                          ),
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: selected
                                ? Colors.white
                                : AppColors.textPrimary,
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: ElevatedButton(
                        onPressed: () {
                          setState(() {
                            _selectedCategory = tempCategory;
                            _selectedBrand = tempBrand;
                            _productIndex = 0;
                          });
                          if (_productScrollController.hasClients) {
                            _productScrollController.jumpTo(0);
                          }
                          Navigator.pop(ctx);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryBlue,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Terapkan Filter',
                          style: TextStyle(
                            fontSize: AppFontSize.subtitle,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // Pindah tab ringkasan layanan dengan animasi geser halus
  void _selectStatTab(int index) {
    final clamped = index.clamp(0, _statTabs.length - 1);
    setState(() => _selectedStatTab = clamped);
    if (_statController.hasClients) {
      _statController.animateToPage(
        clamped,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  void dispose() {
    _promoController.dispose();
    _statPageController?.dispose();
    _searchController?.dispose();
    _productScrollController.removeListener(_onProductScroll);
    _productScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        AppState.instance,
        CatalogCartState.instance,
      ]),
      builder: (context, _) {
        final state = AppState.instance;

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: Scaffold(
            backgroundColor: TeraBrandHeader.headerColor,
            body: Column(
              children: [
                // 1. Header biru solid sticky (tetap di atas saat scroll) + search bar pill
                TeraBrandHeader(
                  onAvatarTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ProfileScreen()),
                    );
                  },
                  onBellTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const NotificationScreen(),
                      ),
                    );
                  },
                  bottomContent: _buildHeaderSearchRow(context),
                ),

                // 2. Pembatas melengkung header-ke-konten + body yang bisa di-scroll
                Expanded(
                  child: TeraCurvedContentSheet(
                    backgroundColor: AppColors.scaffoldBg,
                    child: RefreshIndicator(
                      color: AppColors.primaryBlue,
                      onRefresh: () async {
                        try {
                          await TeraSyncService.refreshActiveCompany(context);
                        } catch (_) {}
                      },
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Card ringkasan layanan (4 tab dalam 1 kotak)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
                              child: _buildStatGrid(context, state),
                            ),

                            const SizedBox(height: 22),

                            // Banner promo yang bisa digeser
                            _buildPromoCarousel(context),

                            const SizedBox(height: 24),

                            // List horizontal perangkat siap sewa
                            _buildProductSection(context),

                            const SizedBox(height: 24),

                            // Daftar kontrak & pengajuan terbaru
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              child: _buildContractSection(context),
                            ),

                            const SizedBox(height: 18),

                            // Card pintasan ke pusat bantuan
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              child: _buildCompactHelpStrip(context),
                            ),

                            const SizedBox(height: 104),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Baris pencarian pill putih + tombol filter bulat di dalam sticky header biru
  Widget _buildHeaderSearchRow(BuildContext context) {
    final hasQuery = (_searchQuery ?? '').isNotEmpty;

    return Row(
      children: [
        Expanded(
          child: Container(
            height: 46,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0B1C38).withValues(alpha: 0.12),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (val) {
                setState(() {
                  _searchQuery = val;
                  _productIndex = 0;
                });
                if (_productScrollController.hasClients) {
                  _productScrollController.jumpTo(0);
                }
              },
              style: const TextStyle(
                fontSize: AppFontSize.subtitle,
                color: AppColors.textPrimary,
              ),
              decoration: InputDecoration(
                hintText: 'Cari Radio HT, Repeater, merk...',
                hintStyle: const TextStyle(
                  fontSize: AppFontSize.description,
                  color: AppColors.textMuted,
                ),
                suffixIcon: hasQuery
                    ? IconButton(
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() {
                            _searchQuery = '';
                            _productIndex = 0;
                          });
                        },
                        icon: const Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: AppColors.textMuted,
                        ),
                      )
                    : const Padding(
                        padding: EdgeInsets.only(right: 14, left: 6),
                        child: Icon(
                          Icons.search_rounded,
                          color: AppColors.textMuted,
                          size: 21,
                        ),
                      ),
                suffixIconConstraints: const BoxConstraints(
                  minWidth: 42,
                  minHeight: 42,
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.fromLTRB(18, 13, 4, 13),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        // Tombol ikon filter pencarian
        Stack(
          clipBehavior: Clip.none,
          children: [
            Material(
              color: _hasActiveFilter ? AppColors.navyDark : Colors.white,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => _showFilterSheet(context),
                customBorder: const CircleBorder(),
                child: SizedBox(
                  width: 46,
                  height: 46,
                  child: Icon(
                    Icons.tune_rounded,
                    color: _hasActiveFilter
                        ? Colors.white
                        : AppColors.primaryBlue,
                    size: 21,
                  ),
                ),
              ),
            ),
            if (_hasActiveFilter)
              Positioned(
                top: 2,
                right: 2,
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: AppColors.amberWarning,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  // Card ringkasan layanan (1 kotak putih dengan 4 tab + bisa swipe slide)
  Widget _buildStatGrid(BuildContext context, AppState state) {
    final statTabs = _resolveStatTabs(state);
    final activeIndex = (_selectedStatTab ?? 0).clamp(0, statTabs.length - 1);
    final activeTab = statTabs[activeIndex];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header judul card + shortcut ke halaman tab aktif
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 2, 4, 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Ringkasan Layanan',
                  style: TextStyle(
                    fontSize: AppFontSize.title,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                    color: AppColors.navyDark,
                  ),
                ),
                GestureDetector(
                  onTap: () => widget.onSwitchTab(activeTab.targetTab),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        activeTab.actionText,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 16,
                        color: AppColors.primaryBlue,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 4 tab horizontal dengan warna ikon biru solid konsisten
          Row(
            children: List.generate(statTabs.length, (i) {
              final tab = statTabs[i];
              final isSelected = i == activeIndex;
              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _selectStatTab(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    height: 76,
                    alignment: Alignment.center,
                    margin: EdgeInsets.only(
                      right: i < statTabs.length - 1 ? 6 : 0,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primaryBlueSoft
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isSelected
                            ? AppColors.primaryBlue.withValues(alpha: 0.18)
                            : Colors.transparent,
                        width: 1,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.primaryBlue
                                : tab.iconBg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            tab.icon,
                            color: isSelected ? Colors.white : tab.iconColor,
                            size: 19,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          tab.tabLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            height: 1.2,
                            fontWeight: isSelected
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: isSelected
                                ? AppColors.navyDark
                                : const Color(0xFF334155),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),

          const SizedBox(height: 12),

          // Panel nilai utama biru solid (tanpa gradient & tanpa lingkaran hiasan)
          SizedBox(
            height: 114,
            child: ScrollConfiguration(
              behavior: ScrollConfiguration.of(context).copyWith(
                dragDevices: {
                  PointerDeviceKind.touch,
                  PointerDeviceKind.mouse,
                  PointerDeviceKind.trackpad,
                },
              ),
              child: PageView.builder(
                controller: _statController,
                itemCount: statTabs.length,
                onPageChanged: (i) => setState(() => _selectedStatTab = i),
                itemBuilder: (context, index) {
                  final tab = statTabs[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(18),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => widget.onSwitchTab(tab.targetTab),
                        child: Ink(
                          decoration: BoxDecoration(
                            color: AppColors.primaryBlue,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        tab.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white.withValues(
                                            alpha: 0.86,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Builder(
                                      builder: (_) {
                                        final badgeLower = tab.badgeText
                                            .toLowerCase();
                                        final isWarn =
                                            badgeLower.contains('belum ada') ||
                                            (badgeLower.contains('aktif') &&
                                                tab.tabLabel == 'Tagihan');
                                        final isGreen =
                                            badgeLower.contains('on-site') ||
                                            badgeLower.contains('lunas');
                                        final badgeColor = isWarn
                                            ? const Color(0xFFD97706)
                                            : isGreen
                                            ? AppColors.greenDark
                                            : AppColors.primaryBlue;
                                        return Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 3.5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                          ),
                                          child: Text(
                                            tab.badgeText,
                                            style: TextStyle(
                                              color: badgeColor,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          FittedBox(
                                            fit: BoxFit.scaleDown,
                                            alignment: Alignment.centerLeft,
                                            child: Text(
                                              tab.value,
                                              style: const TextStyle(
                                                fontSize: 23,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: -0.5,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            tab.subtitle,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: AppFontSize.description,
                                              color: Colors.white.withValues(
                                                alpha: 0.78,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    const Icon(
                                      Icons.chevron_right_rounded,
                                      color: Colors.white,
                                      size: 22,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Carousel banner promo di dalam box pure white (ukuran & gaya selaras Ringkasan Layanan + swiper nav)
  Widget _buildPromoCarousel(BuildContext context) {
    void goToSlide(int target) {
      final clamped = target.clamp(0, _promoSlides.length - 1);
      setState(() => _promoIndex = clamped);
      if (_promoController.hasClients) {
        _promoController.animateToPage(
          clamped,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        );
      }
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F172A).withValues(alpha: 0.08),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          children: [
            SizedBox(
              height: 132,
              child: ScrollConfiguration(
                behavior: ScrollConfiguration.of(context).copyWith(
                  dragDevices: const {
                    PointerDeviceKind.touch,
                    PointerDeviceKind.mouse,
                    PointerDeviceKind.trackpad,
                    PointerDeviceKind.stylus,
                  },
                ),
                child: PageView.builder(
                  controller: _promoController,
                  physics: const PageScrollPhysics(),
                  itemCount: _promoSlides.length,
                  onPageChanged: (i) => setState(() => _promoIndex = i),
                  itemBuilder: (context, index) {
                    final slide = _promoSlides[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Container(
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: slide.gradientColors,
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Stack(
                          children: [
                            Positioned(
                              right: -12,
                              bottom: -16,
                              child: Icon(
                                slide.icon,
                                size: 112,
                                color: Colors.white.withValues(alpha: 0.08),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        slide.tag,
                                        style: const TextStyle(
                                          color: Color(0xFF93C5FD),
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 0.8,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        slide.title,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: AppFontSize.subtitle,
                                          fontWeight: FontWeight.bold,
                                          height: 1.3,
                                          letterSpacing: -0.2,
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(
                                    height: 32,
                                    child: ElevatedButton(
                                      onPressed: () {
                                        if (index == 2) {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  const HelpCenterScreen(),
                                            ),
                                          );
                                        } else {
                                          widget.onSwitchTab(1);
                                        }
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.white,
                                        foregroundColor: AppColors.navyDark,
                                        elevation: 0,
                                        padding: const EdgeInsets.fromLTRB(
                                          14,
                                          0,
                                          10,
                                          0,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            slide.cta,
                                            style: const TextStyle(
                                              fontSize: AppFontSize.description,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const SizedBox(width: 2),
                                          const Icon(
                                            Icons.chevron_right_rounded,
                                            size: 16,
                                            color: AppColors.primaryBlue,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Swiper navigasi (< + dots + >) sejajar rapi di dalam box
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildSwiperButton(
                  icon: Icons.chevron_left_rounded,
                  enabled: _promoIndex > 0,
                  onTap: () => goToSlide(_promoIndex - 1),
                ),
                const SizedBox(width: 12),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(_promoSlides.length, (i) {
                    final active = i == _promoIndex;
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => goToSlide(i),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 3,
                          vertical: 4,
                        ),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: active ? 20 : 6,
                          height: 5.5,
                          decoration: BoxDecoration(
                            color: active
                                ? AppColors.primaryBlue
                                : AppColors.textMuted.withValues(alpha: 0.4),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(width: 12),
                _buildSwiperButton(
                  icon: Icons.chevron_right_rounded,
                  enabled: _promoIndex < _promoSlides.length - 1,
                  onTap: () => goToSlide(_promoIndex + 1),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Section daftar perangkat siap sewa (ukuran ringkas & clean)
  Widget _buildProductSection(BuildContext context) {
    final products = _filteredProducts;
    final safeIndex = products.isEmpty
        ? 0
        : _productIndex.clamp(0, products.length - 1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'Perangkat Siap Sewa',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: AppFontSize.title,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (_hasActiveFilter || (_searchQuery ?? '').isNotEmpty)
                GestureDetector(
                  onTap: _resetProductFilter,
                  child: const Padding(
                    padding: EdgeInsets.only(right: 10),
                    child: Text(
                      'Reset',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.redDanger,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              GestureDetector(
                onTap: () => widget.onSwitchTab(1),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Lihat Semua',
                      style: TextStyle(
                        fontSize: AppFontSize.description,
                        color: AppColors.primaryBlue,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(width: 2),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 17,
                      color: AppColors.primaryBlue,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (products.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.search_off_rounded,
                    size: 28,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Perangkat tidak ditemukan',
                    style: TextStyle(
                      fontSize: AppFontSize.subtitle,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  TextButton(
                    onPressed: _resetProductFilter,
                    child: const Text(
                      'Tampilkan Semua Perangkat',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryBlue,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
        else ...[
          SizedBox(
            height: 218,
            child: ScrollConfiguration(
              behavior: ScrollConfiguration.of(context).copyWith(
                dragDevices: {
                  PointerDeviceKind.touch,
                  PointerDeviceKind.mouse,
                  PointerDeviceKind.trackpad,
                },
              ),
              child: ListView.separated(
                controller: _productScrollController,
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: products.length,
                separatorBuilder: (context, index) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  return _buildProductCard(context, products[index]);
                },
              ),
            ),
          ),
          if (products.length > 1) ...[
            const SizedBox(height: 10),
            // Navigasi swiper di tengah (panah kiri + titik indikator + panah kanan)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildSwiperButton(
                    icon: Icons.chevron_left_rounded,
                    enabled: safeIndex > 0,
                    onTap: () => _scrollToProduct(safeIndex - 1),
                  ),
                  const SizedBox(width: 12),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(products.length, (i) {
                      final active = i == safeIndex;
                      return GestureDetector(
                        onTap: () => _scrollToProduct(i),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: active ? 18 : 6,
                          height: 5,
                          decoration: BoxDecoration(
                            color: active
                                ? AppColors.primaryBlue
                                : AppColors.textMuted.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(width: 12),
                  _buildSwiperButton(
                    icon: Icons.chevron_right_rounded,
                    enabled: safeIndex < products.length - 1,
                    onTap: () => _scrollToProduct(safeIndex + 1),
                  ),
                ],
              ),
            ),
          ],
        ],
      ],
    );
  }

  // Tombol panah kiri/kanan buat geser list perangkat
  Widget _buildSwiperButton({
    required IconData icon,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return Material(
      color: enabled ? Colors.white : AppColors.scaffoldBg,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(9),
        child: Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: enabled
                  ? AppColors.border
                  : AppColors.border.withValues(alpha: 0.6),
            ),
            boxShadow: enabled ? AppColors.softShadow : null,
          ),
          child: Icon(
            icon,
            size: 18,
            color: enabled
                ? AppColors.textPrimary
                : AppColors.textMuted.withValues(alpha: 0.5),
          ),
        ),
      ),
    );
  }

  Widget _buildProductCard(BuildContext context, _ProductData product) {
    final stockCount = product.sourceUnit?.stock;
    final stockColor = stockCount != null
        ? (stockCount <= 0
              ? AppColors.redDanger
              : stockCount <= 6
              ? const Color(0xFFD97706)
              : AppColors.greenDark)
        : AppColors.greenDark;

    return Container(
      width: 158,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _showProductQuickDetail(context, product),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Bagian atas card produk pure white (#FFFFFF) agar kontras tegas dgn background
              Container(
                height: 84,
                width: double.infinity,
                color: Colors.white,
                child: Stack(
                  children: [
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: product.sourceUnit != null
                            ? UnitStudioArtwork(
                                unit: product.sourceUnit!,
                                size: 60,
                              )
                            : product.isRepeater
                            ? const RepeaterIllustration(size: 54)
                            : const HandyTalkyIllustration(size: 58),
                      ),
                    ),
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7.5,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF0F172A)
                                  .withValues(alpha: 0.06),
                              blurRadius: 5,
                              offset: const Offset(0, 1.5),
                            ),
                          ],
                        ),
                        child: Text(
                          product.stock,
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            color: stockColor,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: AppColors.divider),

              // Info ringkas produk & harga
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(11, 9, 11, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.category,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: AppFontSize.description,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        product.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: AppFontSize.subtitle,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                          height: 1.25,
                        ),
                      ),
                      const Spacer(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: RichText(
                                maxLines: 1,
                                text: TextSpan(
                                  children: [
                                    TextSpan(
                                      text: product.price,
                                      style: const TextStyle(
                                        fontSize: AppFontSize.subtitle,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.navyDark,
                                      ),
                                    ),
                                    const TextSpan(
                                      text: '/bln',
                                      style: TextStyle(
                                        fontSize: AppFontSize.description,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: const Color(0xFFE2E8F0),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF0F172A)
                                      .withValues(alpha: 0.09),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2.5),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.chevron_right_rounded,
                              size: 17,
                              color: AppColors.primaryBlue,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Bottom sheet detail singkat produk & tombol tambah ke keranjang
  void _showProductQuickDetail(BuildContext context, _ProductData product) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlueSoft,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Center(
                        child: product.sourceUnit != null
                            ? UnitStudioArtwork(
                                unit: product.sourceUnit!,
                                size: 48,
                              )
                            : product.isRepeater
                            ? const RepeaterIllustration(size: 44)
                            : const HandyTalkyIllustration(size: 48),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${product.brand} • ${product.sku}',
                            style: const TextStyle(
                              fontSize: AppFontSize.description,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            product.title,
                            style: const TextStyle(
                              fontSize: AppFontSize.subtitle,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.scaffoldBg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Spesifikasi Utama',
                        style: TextStyle(
                          fontSize: AppFontSize.subtitle,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        product.spec,
                        style: const TextStyle(
                          fontSize: AppFontSize.description,
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Harga Sewa',
                          style: TextStyle(
                            fontSize: AppFontSize.description,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          '${product.price} /bln',
                          style: const TextStyle(
                            fontSize: AppFontSize.title,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryBlue,
                          ),
                        ),
                      ],
                    ),
                    ElevatedButton.icon(
                      onPressed: () {
                        if (product.sourceUnit != null) {
                          final ok = CatalogCartState.instance.addUnitToCart(
                            product.sourceUnit!,
                          );
                          AppState.instance.cartCount =
                              CatalogCartState.instance.cartCount;
                          Navigator.pop(ctx);
                          showFlashToast(
                            context,
                            ok
                                ? '${product.title} ditambahkan ke keranjang.'
                                : 'Stok maksimal unit sudah tercapai.',
                            isSuccess: ok,
                          );
                        } else {
                          AppState.instance.addToCart();
                          Navigator.pop(ctx);
                          showFlashToast(
                            context,
                            '${product.title} ditambahkan ke keranjang.',
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryBlue,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(
                        Icons.add_shopping_cart_rounded,
                        size: 18,
                      ),
                      label: const Text(
                        'Tambah Sewa',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Section kontrak dan pengajuan terbaru
  Widget _buildContractSection(BuildContext context) {
    final appState = AppState.instance;
    if (appState.isSyncedWithBackend) {
      return _buildLiveContractSection(context, appState.recentContracts);
    }
    final firstOfferNotif = appState.notifications.isNotEmpty
        ? appState.notifications.first
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlueSoft,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(
                      Icons.description_rounded,
                      size: 16,
                      color: AppColors.primaryBlue,
                    ),
                  ),
                  const SizedBox(width: 9),
                  const Expanded(
                    child: Text(
                      'Kontrak & Pengajuan Terkini',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: AppFontSize.title,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () => widget.onSwitchTab(4),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Semua',
                    style: TextStyle(
                      fontSize: AppFontSize.description,
                      color: AppColors.primaryBlue,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(width: 2),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 17,
                    color: AppColors.primaryBlue,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Card kontrak yang sedang aktif
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
            boxShadow: AppColors.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlueSoft,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(
                      Icons.assignment_turned_in_rounded,
                      size: 20,
                      color: AppColors.primaryBlue,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '5x Radio HT Motorola CP1660',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: AppFontSize.subtitle,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'TERA/KONT/202611/0002',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: AppFontSize.description,
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF0F172A)
                              .withValues(alpha: 0.05),
                          blurRadius: 5,
                          offset: const Offset(0, 1.5),
                        ),
                      ],
                    ),
                    child: const Text(
                      'Aktif',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.greenDark,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.scaffoldBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 15,
                      color: AppColors.textSecondary,
                    ),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Site Jakarta Selatan',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 36,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF0F172A)
                                .withValues(alpha: 0.08),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: TextButton(
                        onPressed: () {
                          showFlashToast(
                            context,
                            'Pengajuan perpanjangan kontrak telah dicatat.',
                          );
                        },
                        style: TextButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.primaryBlue,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                        child: const Text(
                          'Perpanjang',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SizedBox(
                      height: 36,
                      child: ElevatedButton(
                        onPressed: () {
                          if (firstOfferNotif == null) {
                            widget.onSwitchTab(4);
                            return;
                          }
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => NotificationDetailScreen(
                                item: firstOfferNotif,
                              ),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryBlue,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Lihat Detail',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(width: 2),
                            Icon(Icons.chevron_right_rounded, size: 16),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Card pengajuan sewa (RFQ)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
            boxShadow: AppColors.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlueSoft,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(
                      Icons.description_outlined,
                      size: 20,
                      color: AppColors.primaryBlue,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '2x Repeater Hytera RD988S UHF',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: AppFontSize.subtitle,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'TERA/RFQ/202611/0004',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: AppFontSize.description,
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF0F172A)
                              .withValues(alpha: 0.05),
                          blurRadius: 5,
                          offset: const Offset(0, 1.5),
                        ),
                      ],
                    ),
                    child: const Text(
                      'Pengajuan',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFD97706),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.scaffoldBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 15,
                      color: AppColors.textSecondary,
                    ),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Site Bekasi',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              InkWell(
                onTap: () {
                  if (firstOfferNotif == null) {
                    widget.onSwitchTab(4);
                    return;
                  }
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          NotificationDetailScreen(item: firstOfferNotif),
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(11),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.amberSoft,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Icon(
                              Icons.schedule_rounded,
                              size: 15,
                              color: AppColors.amberDark,
                            ),
                            SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'Menunggu review Anda',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.amberDark,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Lihat Penawaran →',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLiveContractSection(
    BuildContext context,
    List<api.KontrakSewaDto> contracts,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlueSoft,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(
                      Icons.description_rounded,
                      size: 16,
                      color: AppColors.primaryBlue,
                    ),
                  ),
                  const SizedBox(width: 9),
                  const Expanded(
                    child: Text(
                      'Kontrak & Pengajuan Terkini',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: AppFontSize.title,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () => widget.onSwitchTab(4),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Semua',
                    style: TextStyle(
                      fontSize: AppFontSize.description,
                      color: AppColors.primaryBlue,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(width: 2),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 17,
                    color: AppColors.primaryBlue,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (contracts.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
              boxShadow: AppColors.cardShadow,
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.assignment_outlined,
                  size: 32,
                  color: AppColors.textMuted,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Belum ada pengajuan atau kontrak aktif',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Pilih perangkat dari katalog untuk mengajukan kontrak sewa atau beli lepas B2B.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () => widget.onSwitchTab(1),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                  child: const Text(
                    'Jelajahi Katalog Unit',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          ...contracts.take(3).map((c) {
            final isActive =
                c.status == api.ContractStatus.aktif ||
                c.status == api.ContractStatus.selesai;
            final isDanger = c.status == api.ContractStatus.dibatalkan;
            final isInfo =
                c.status == api.ContractStatus.kontrak ||
                c.status == api.ContractStatus.instalasi;
            final pillFg = isActive
                ? AppColors.greenDark
                : isDanger
                ? AppColors.redDanger
                : isInfo
                ? AppColors.primaryBlue
                : const Color(0xFFD97706);

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                  boxShadow: AppColors.cardShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.primaryBlueSoft,
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: Icon(
                            isActive
                                ? Icons.assignment_turned_in_rounded
                                : Icons.description_outlined,
                            size: 20,
                            color: AppColors.primaryBlue,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                c.ringkasanPerangkat,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: AppFontSize.subtitle,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                c.nomorKontrak,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: AppFontSize.description,
                                  color: AppColors.textMuted,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF0F172A)
                                    .withValues(alpha: 0.05),
                                blurRadius: 5,
                                offset: const Offset(0, 1.5),
                              ),
                            ],
                          ),
                          child: Text(
                            c.status.label,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.bold,
                              color: pillFg,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.scaffoldBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 15,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              c.lokasiSite,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        if (isActive) ...[
                          Expanded(
                            child: Container(
                              height: 36,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(11),
                                border: Border.all(
                                  color: const Color(0xFFE2E8F0),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF0F172A)
                                        .withValues(alpha: 0.08),
                                    blurRadius: 10,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: TextButton(
                                onPressed: () {
                                  Navigator.of(context).pushNamed(
                                    AppRoutes.contractDetailPath(
                                      c.idRequest,
                                      action: 'extend',
                                    ),
                                  );
                                },
                                style: TextButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: AppColors.primaryBlue,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(11),
                                  ),
                                ),
                                child: const Text(
                                  'Perpanjang',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: SizedBox(
                            height: 36,
                            child: ElevatedButton(
                              onPressed: () {
                                Navigator.of(context).pushNamed(
                                  AppRoutes.contractDetailPath(c.idRequest),
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primaryBlue,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(11),
                                ),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'Lihat Detail',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  SizedBox(width: 2),
                                  Icon(Icons.chevron_right_rounded, size: 16),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  // Card bawah buat langsung ke halaman pusat bantuan (pure white #FFFFFF kontras dgn background)
  Widget _buildCompactHelpStrip(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const HelpCenterScreen()),
            );
          },
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.greenSoft,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(
                    Icons.headset_mic_rounded,
                    color: AppColors.greenSuccess,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Butuh bantuan teknis atau sewa?',
                        style: TextStyle(
                          fontSize: AppFontSize.subtitle,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Hubungi Admin via WhatsApp atau Email',
                        style: TextStyle(
                          fontSize: AppFontSize.description,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.primaryBlue,
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatTabData {
  final String tabLabel;
  final String title;
  final String value;
  final String subtitle;
  final String badgeText;
  final Color dotColor;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String actionText;
  final int targetTab;

  const _StatTabData({
    required this.tabLabel,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.badgeText,
    required this.dotColor,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.actionText,
    required this.targetTab,
  });
}

class _PromoSlide {
  final String tag;
  final String title;
  final String cta;
  final IconData icon;
  final List<Color> gradientColors;

  const _PromoSlide({
    required this.tag,
    required this.title,
    required this.cta,
    required this.icon,
    required this.gradientColors,
  });
}

class _ProductData {
  final String category;
  final String sku;
  final String title;
  final String price;
  final String stock;
  final String brand;
  final String spec;
  final bool isRepeater;
  final UnitModel? sourceUnit;

  const _ProductData({
    required this.category,
    required this.sku,
    required this.title,
    required this.price,
    required this.stock,
    required this.brand,
    required this.spec,
    required this.isRepeater,
    this.sourceUnit,
  });
}
