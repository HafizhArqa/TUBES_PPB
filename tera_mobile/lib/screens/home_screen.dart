import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../constants/app_colors.dart';
import '../models/app_state.dart';
import '../widgets/app_dialogs.dart';
import '../widgets/device_illustrations.dart';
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

  PageController get _statController => _statPageController ??=
      PageController(initialPage: (_selectedStatTab ?? 0).clamp(0, _statTabs.length - 1));

  TextEditingController get _searchCtrl =>
      _searchController ??= TextEditingController();

  bool get _hasActiveFilter =>
      (_selectedCategory != null && _selectedCategory != 'Semua') ||
      (_selectedBrand != null && _selectedBrand != 'Semua');

  // Filter daftar perangkat berdasarkan kata kunci pencarian dan filter pilihan
  List<_ProductData> get _filteredProducts {
    final query = (_searchQuery ?? '').trim().toLowerCase();
    final category = _selectedCategory ?? 'Semua';
    final brand = _selectedBrand ?? 'Semua';

    return _products.where((p) {
      final matchesCategory = category == 'Semua' || p.category == category;
      final matchesBrand = brand == 'Semua' || p.brand == brand;
      final matchesQuery = query.isEmpty ||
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
    final targetOffset =
        (maxExtent * (clamped / (total - 1))).clamp(0.0, maxExtent);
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
    const categories = ['Semua', 'Handy Talky', 'Repeater Base'];
    const brands = ['Semua', 'MOTOROLA', 'HYTERA'];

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
                            fontSize: 16,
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
                              fontSize: 12.5,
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
                        fontSize: 12.5,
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
                            color:
                                selected ? Colors.white : AppColors.textPrimary,
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Merk',
                      style: TextStyle(
                        fontSize: 12.5,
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
                            color:
                                selected ? Colors.white : AppColors.textPrimary,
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
                            fontSize: 13.5,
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
      listenable: AppState.instance,
      builder: (context, _) {
        final state = AppState.instance;

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.dark,
          child: Scaffold(
            backgroundColor: AppColors.scaffoldBg,
            body: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Header atas (avatar profil, sapaan, notifikasi, search & filter)
                  _buildUnifiedModernHeader(context, state),

                  // 2. Card ringkasan layanan (4 tab dalam 1 kotak)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                    child: _buildStatGrid(context),
                  ),

                  const SizedBox(height: 22),

                  // 3. Banner promo yang bisa digeser
                  _buildPromoCarousel(context),

                  const SizedBox(height: 24),

                  // 4. List horizontal perangkat siap sewa
                  _buildProductSection(context),

                  const SizedBox(height: 24),

                  // 5. Daftar kontrak & pengajuan terbaru
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _buildContractSection(context),
                  ),

                  const SizedBox(height: 18),

                  // 6. Card pintasan ke pusat bantuan
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _buildCompactHelpStrip(context),
                  ),

                  const SizedBox(height: 28),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // Bagian header utama beranda (avatar, sapaan, notifikasi, search bar & filter)
  Widget _buildUnifiedModernHeader(BuildContext context, AppState state) {
    final hasQuery = (_searchQuery ?? '').isNotEmpty;

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Baris atas: avatar profil, sapaan + nama user, dan tombol notifikasi
            Row(
              children: [
                // Avatar profil bulat -> ke halaman profil
                InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ProfileScreen(),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(24),
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [AppColors.navyDark, AppColors.primaryBlue],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primaryBlue.withValues(alpha: 0.24),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        state.initials,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                // Sapaan singkat + logo TERA & nama user
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Image.asset(
                            'assets/images/tera_logo.png',
                            width: 14,
                            height: 14,
                            fit: BoxFit.contain,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              'TERA • ${state.companyName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        state.picName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),

                // Tombol lonceng bulat putih ke halaman notifikasi + badge belum dibaca
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Material(
                      color: Colors.white,
                      shape: const CircleBorder(),
                      child: InkWell(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const NotificationScreen(),
                            ),
                          );
                        },
                        customBorder: const CircleBorder(),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.border),
                            boxShadow: AppColors.softShadow,
                          ),
                          child: const Icon(
                            Icons.notifications_none_rounded,
                            color: AppColors.textPrimary,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                    if (state.unreadNotificationCount > 0)
                      Positioned(
                        top: -1,
                        right: -1,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5.5,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.redDanger,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: Colors.white,
                              width: 1.5,
                            ),
                          ),
                          child: Text(
                            '${state.unreadNotificationCount}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Baris pencarian (search bar pill putih + tombol filter bulat)
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppColors.border),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF0F172A).withValues(alpha: 0.05),
                          blurRadius: 14,
                          offset: const Offset(0, 4),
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
                        fontSize: 13.5,
                        color: AppColors.textPrimary,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Cari Radio HT, Repeater, merk...',
                        hintStyle: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textMuted,
                        ),
                        prefixIcon: const Padding(
                          padding: EdgeInsets.only(left: 14, right: 8),
                          child: Icon(
                            Icons.search_rounded,
                            color: AppColors.textMuted,
                            size: 21,
                          ),
                        ),
                        prefixIconConstraints: const BoxConstraints(
                          minWidth: 42,
                          minHeight: 42,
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
                            : null,
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 14,
                          horizontal: 4,
                        ),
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
                      color: _hasActiveFilter
                          ? AppColors.primaryBlue
                          : Colors.white,
                      shape: const CircleBorder(),
                      child: InkWell(
                        onTap: () => _showFilterSheet(context),
                        customBorder: const CircleBorder(),
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _hasActiveFilter
                                  ? AppColors.primaryBlue
                                  : AppColors.border,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF0F172A)
                                    .withValues(alpha: 0.05),
                                blurRadius: 14,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Icon(
                            Icons.tune_rounded,
                            color: _hasActiveFilter
                                ? Colors.white
                                : AppColors.textPrimary,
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
            ),
          ],
        ),
      ),
    );
  }

  // Card ringkasan layanan (1 kotak putih dengan 4 tab + bisa swipe slide)
  Widget _buildStatGrid(BuildContext context) {
    final activeIndex = (_selectedStatTab ?? 0).clamp(0, _statTabs.length - 1);
    final activeTab = _statTabs[activeIndex];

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
                    fontSize: 15,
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
            children: List.generate(_statTabs.length, (i) {
              final tab = _statTabs[i];
              final isSelected = i == activeIndex;
              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _selectStatTab(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    margin: EdgeInsets.only(
                      right: i < _statTabs.length - 1 ? 6 : 0,
                    ),
                    padding: const EdgeInsets.symmetric(
                      vertical: 9,
                      horizontal: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primaryBlueSoft
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(16),
                      border: isSelected
                          ? Border.all(
                              color: AppColors.primaryBlue
                                  .withValues(alpha: 0.18),
                            )
                          : null,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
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
                            fontWeight:
                                isSelected ? FontWeight.w800 : FontWeight.w600,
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
                itemCount: _statTabs.length,
                onPageChanged: (i) => setState(() => _selectedStatTab = i),
                itemBuilder: (context, index) {
                  final tab = _statTabs[index];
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
                            padding:
                                const EdgeInsets.fromLTRB(16, 14, 16, 14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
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
                                          color: Colors.white
                                              .withValues(alpha: 0.86),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 9,
                                        vertical: 3.5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white
                                            .withValues(alpha: 0.16),
                                        borderRadius:
                                            BorderRadius.circular(20),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            width: 6,
                                            height: 6,
                                            decoration: BoxDecoration(
                                              color: tab.dotColor,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          const SizedBox(width: 5),
                                          Text(
                                            tab.badgeText,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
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
                                              fontSize: 11.5,
                                              color: Colors.white
                                                  .withValues(alpha: 0.78),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    const Icon(
                                      Icons.arrow_forward_rounded,
                                      color: Colors.white,
                                      size: 20,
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

  // Carousel banner promo
  Widget _buildPromoCarousel(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 136,
          child: PageView.builder(
            controller: _promoController,
            itemCount: _promoSlides.length,
            onPageChanged: (i) => setState(() => _promoIndex = i),
            itemBuilder: (context, index) {
              final slide = _promoSlides[index];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: slide.gradientColors,
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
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
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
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
                                    fontSize: 14.5,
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
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                ),
                                child: Text(
                                  '${slide.cta} →',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                  ),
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
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_promoSlides.length, (i) {
            final active = i == _promoIndex;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: active ? 20 : 6,
              height: 5,
              decoration: BoxDecoration(
                color: active
                    ? AppColors.primaryBlue
                    : AppColors.textMuted.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(3),
              ),
            );
          }),
        ),
      ],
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
                    fontSize: 16,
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
                child: const Text(
                  'Lihat Semua →',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.primaryBlue,
                    fontWeight: FontWeight.w600,
                  ),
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
                      fontSize: 13,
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
            height: 206,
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
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _showProductQuickDetail(context, product),
        child: Container(
          width: 158,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
            boxShadow: AppColors.softShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Bagian atas card produk (ilustrasi perangkat + stok)
              Container(
                height: 82,
                width: double.infinity,
                color: const Color(0xFFF3F6FC),
                child: Stack(
                  children: [
                    Center(
                      child: product.isRepeater
                          ? const RepeaterIllustration(size: 54)
                          : const HandyTalkyIllustration(size: 58),
                    ),
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          product.stock,
                          style: const TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.bold,
                            color: AppColors.greenDark,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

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
                          fontSize: 10,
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
                          fontSize: 12,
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
                            child: RichText(
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              text: TextSpan(
                                children: [
                                  TextSpan(
                                    text: product.price,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.navyDark,
                                    ),
                                  ),
                                  const TextSpan(
                                    text: '/bln',
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              color: AppColors.primaryBlueSoft,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.arrow_forward_rounded,
                              size: 14,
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
                        child: product.isRepeater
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
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            product.title,
                            style: const TextStyle(
                              fontSize: 15,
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
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        product.spec,
                        style: const TextStyle(
                          fontSize: 12.5,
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
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          '${product.price} /bln',
                          style: const TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryBlue,
                          ),
                        ),
                      ],
                    ),
                    ElevatedButton.icon(
                      onPressed: () {
                        AppState.instance.addToCart();
                        Navigator.pop(ctx);
                        showFlashToast(
                          context,
                          '${product.title} ditambahkan ke keranjang.',
                        );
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
                      icon: const Icon(Icons.add_shopping_cart_rounded,
                          size: 18),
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
    final firstOfferNotif = AppState.instance.notifications.first;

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
                        fontSize: 16.5,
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
              child: const Text(
                'Semua →',
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppColors.primaryBlue,
                  fontWeight: FontWeight.w600,
                ),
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
                            fontSize: 14.5,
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
                            fontSize: 11.5,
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
                      color: AppColors.greenSoft,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.circle,
                          size: 6,
                          color: AppColors.greenSuccess,
                        ),
                        SizedBox(width: 5),
                        Text(
                          'Aktif',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            color: AppColors.greenDark,
                          ),
                        ),
                      ],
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
                    child: SizedBox(
                      height: 36,
                      child: OutlinedButton(
                        onPressed: () {
                          showFlashToast(
                            context,
                            'Pengajuan perpanjangan kontrak telah dicatat.',
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textPrimary,
                          side: const BorderSide(color: AppColors.border),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                        child: const Text(
                          'Perpanjang',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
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
                        child: const Text(
                          'Lihat Detail →',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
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
                            fontSize: 14.5,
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
                            fontSize: 11.5,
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
                      color: AppColors.amberSoft,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.circle,
                          size: 6,
                          color: AppColors.amberWarning,
                        ),
                        SizedBox(width: 5),
                        Text(
                          'Pengajuan',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            color: AppColors.amberDark,
                          ),
                        ),
                      ],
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
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => NotificationDetailScreen(
                        item: firstOfferNotif,
                      ),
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

  // Card bawah buat langsung ke halaman pusat bantuan
  Widget _buildCompactHelpStrip(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const HelpCenterScreen()),
          );
        },
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
            boxShadow: AppColors.cardShadow,
          ),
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
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Hubungi Admin via WhatsApp atau Email',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
              ),
            ],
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

  const _ProductData({
    required this.category,
    required this.sku,
    required this.title,
    required this.price,
    required this.stock,
    required this.brand,
    required this.spec,
    required this.isRepeater,
  });
}
