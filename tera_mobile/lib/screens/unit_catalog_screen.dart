import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../constants/app_colors.dart';
import '../models/app_state.dart';
import '../models/unit_model.dart';
import '../utils/currency_formatter.dart';
import '../widgets/app_dialogs.dart';
import '../widgets/catalog_device_illustrations.dart';
import '../widgets/catalog_filter_sheet.dart';
import '../widgets/portal_top_app_bar.dart';
import '../widgets/unit_detail_sheet.dart';

/// Screen 9 — Daftar Unit / Katalog Perangkat (Modul 3 — Klaster Hijau).
class UnitCatalogScreen extends StatefulWidget {
  final ValueChanged<int> onSwitchTab;

  const UnitCatalogScreen({
    super.key,
    required this.onSwitchTab,
  });

  @override
  State<UnitCatalogScreen> createState() => _UnitCatalogScreenState();
}

class _UnitCatalogScreenState extends State<UnitCatalogScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';
  CatalogFilterState _filter = const CatalogFilterState();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<UnitModel> _applyFilters(AppState state) {
    final query = _searchQuery.trim().toLowerCase();

    final list = state.catalogUnits.where((unit) {
      if (_filter.category != null && unit.category != _filter.category) {
        return false;
      }
      if (_filter.onlyFavorites && !state.isWishlisted(unit.id)) {
        return false;
      }
      switch (_filter.stockFilter) {
        case StockFilterOption.semua:
          break;
        case StockFilterOption.banyak:
          if (unit.stock < 10) return false;
        case StockFilterOption.terbatas:
          if (unit.stock >= 10) return false;
      }
      switch (_filter.priceFilter) {
        case PriceRangeFilter.semua:
          break;
        case PriceRangeFilter.diBawah500:
          if (unit.monthlyPrice >= 500000) return false;
        case PriceRangeFilter.antara500Dan1Jt:
          if (unit.monthlyPrice < 500000 || unit.monthlyPrice > 1000000) {
            return false;
          }
        case PriceRangeFilter.diAtas1Jt:
          if (unit.monthlyPrice <= 1000000) return false;
      }
      if (query.isNotEmpty) {
        final searchable =
            '${unit.name} ${unit.sku} ${unit.shortCode} ${unit.brand} ${unit.category.label} ${unit.frequency}'
                .toLowerCase();
        if (!searchable.contains(query)) return false;
      }
      return true;
    }).toList();

    switch (_filter.sortBy) {
      case CatalogSortOption.terbaru:
        list.sort((a, b) => b.releaseOrder.compareTo(a.releaseOrder));
      case CatalogSortOption.termurah:
        list.sort((a, b) => a.monthlyPrice.compareTo(b.monthlyPrice));
      case CatalogSortOption.termahal:
        list.sort((a, b) => b.monthlyPrice.compareTo(a.monthlyPrice));
      case CatalogSortOption.stokTerbanyak:
        list.sort((a, b) => b.stock.compareTo(a.stock));
      case CatalogSortOption.namaAZ:
        list.sort((a, b) => a.name.compareTo(b.name));
    }

    return list;
  }

  Future<void> _openFilterSheet() async {
    final next = await CatalogFilterBottomSheet.show(
      context,
      current: _filter,
    );
    if (next != null && mounted) {
      setState(() => _filter = next);
    }
  }

  void _resetAllFilters() {
    _searchCtrl.clear();
    setState(() {
      _searchQuery = '';
      _filter = const CatalogFilterState();
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.instance,
      builder: (context, _) {
        final state = AppState.instance;
        final units = _applyFilters(state);

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: Scaffold(
            backgroundColor: AppColors.scaffoldBg,
            body: Column(
              children: [
                const PortalTopAppBar(),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 1. Search Bar + Tombol Filter Sheet
                        _buildSearchRow(),
                        const SizedBox(height: 12),

                        // 2. Horizontal Category Pills (+ Favorit)
                        _buildCategoryPills(state),
                        const SizedBox(height: 12),

                        // 3. Active Cart Info Strip
                        if (state.cartItems.isNotEmpty) ...[
                          _buildActiveCartStrip(state),
                          const SizedBox(height: 14),
                        ],

                        // 4. Subheader Jumlah Model & Sort Dropdown
                        _buildResultHeader(units.length),
                        const SizedBox(height: 12),

                        // 5. Grid 2 Kolom Kartu Unit Anti-Crop
                        if (units.isEmpty)
                          _buildEmptyState()
                        else
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: units.length,
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  crossAxisSpacing: 11,
                                  mainAxisSpacing: 11,
                                  mainAxisExtent: 268,
                                ),
                            itemBuilder: (context, index) {
                              return _UnitCatalogCard(
                                unit: units[index],
                                isWishlisted: state.isWishlisted(
                                  units[index].id,
                                ),
                                inCartQuantity: state.quantityInCart(
                                  units[index].id,
                                ),
                                onTapCard: () {
                                  UnitDetailBottomSheet.show(
                                    context,
                                    unit: units[index],
                                    onGoToCart: () => widget.onSwitchTab(2),
                                  );
                                },
                                onToggleWishlist: () {
                                  final added = state.toggleWishlist(
                                    units[index].id,
                                  );
                                  showFlashToast(
                                    context,
                                    added
                                        ? '${units[index].name} ditandai sebagai favorit.'
                                        : '${units[index].name} dihapus dari favorit.',
                                  );
                                },
                                onAddToCart: () {
                                  final ok = state.addUnitToCart(units[index]);
                                  showFlashToast(
                                    context,
                                    ok
                                        ? '${units[index].name} ditambahkan ke keranjang.'
                                        : 'Stok maksimal (${units[index].stock} unit) sudah di keranjang.',
                                    isSuccess: ok,
                                  );
                                },
                                onRentNow: () {
                                  if (state.quantityInCart(units[index].id) ==
                                      0) {
                                    state.addUnitToCart(units[index]);
                                  }
                                  widget.onSwitchTab(2);
                                  showFlashToast(
                                    context,
                                    '${units[index].name} siap diatur di Keranjang Sewa.',
                                  );
                                },
                              );
                            },
                          ),

                        const SizedBox(height: 16),

                        // 6. Info Banner Kesiapan Kalibrasi Unit
                        _buildCalibrationBanner(),
                      ],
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

  Widget _buildSearchRow() {
    final activeCount = _filter.activeFilterCount;

    return Row(
      children: [
        Expanded(
          child: Container(
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
              boxShadow: AppColors.softShadow,
            ),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (val) => setState(() => _searchQuery = val),
              textInputAction: TextInputAction.search,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textPrimary,
              ),
              decoration: InputDecoration(
                hintText: 'Cari HT, repeater, kode, merk...',
                hintStyle: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textMuted,
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  size: 20,
                  color: AppColors.textMuted,
                ),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _searchQuery = '');
                        },
                        icon: const Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: AppColors.textMuted,
                        ),
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 11),
              ),
            ),
          ),
        ),
        const SizedBox(width: 9),
        Stack(
          clipBehavior: Clip.none,
          children: [
            InkWell(
              onTap: _openFilterSheet,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: activeCount > 0
                      ? AppColors.primaryBlueSoft
                      : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: activeCount > 0
                        ? AppColors.primaryBlue
                        : AppColors.border,
                  ),
                  boxShadow: AppColors.softShadow,
                ),
                child: Icon(
                  Icons.tune_rounded,
                  size: 20,
                  color: activeCount > 0
                      ? AppColors.primaryBlue
                      : AppColors.textPrimary,
                ),
              ),
            ),
            if (activeCount > 0)
              Positioned(
                top: -4,
                right: -4,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5.5,
                    vertical: 1.5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlue,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                  child: Text(
                    '$activeCount',
                    style: const TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildCategoryPills(AppState state) {
    final isAllSelected = _filter.category == null && !_filter.onlyFavorites;

    return SizedBox(
      height: 36,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _CategoryPill(
            label: 'Semua',
            selected: isAllSelected,
            onTap: () => setState(
              () => _filter = _filter.copyWith(
                clearCategory: true,
                onlyFavorites: false,
              ),
            ),
          ),
          ...UnitCategory.values.map(
            (cat) => _CategoryPill(
              label: cat.label,
              selected: _filter.category == cat && !_filter.onlyFavorites,
              onTap: () => setState(
                () => _filter = _filter.copyWith(
                  category: cat,
                  onlyFavorites: false,
                ),
              ),
            ),
          ),
          _CategoryPill(
            label: 'Favorit (${state.wishlistCount})',
            icon: Icons.favorite_rounded,
            selected: _filter.onlyFavorites,
            onTap: () => setState(
              () => _filter = _filter.copyWith(
                clearCategory: true,
                onlyFavorites: !_filter.onlyFavorites,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveCartStrip(AppState state) {
    return Material(
      color: AppColors.primaryBlueSoft,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: () => widget.onSwitchTab(2),
        borderRadius: BorderRadius.circular(13),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: AppColors.primaryBlue.withValues(alpha: 0.22),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: const BoxDecoration(
                  color: AppColors.primaryBlue,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.shopping_cart_rounded,
                  size: 15,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${state.cartCount} model (${state.totalCartUnits} unit) di keranjang',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navyDark,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              const Text(
                'Lihat →',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryBlue,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResultHeader(int count) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text.rich(
            TextSpan(
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
              ),
              children: [
                const TextSpan(text: 'Menampilkan '),
                TextSpan(
                  text: '$count model',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const TextSpan(text: ' siap sewa'),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8),
        PopupMenuButton<CatalogSortOption>(
          initialValue: _filter.sortBy,
          onSelected: (option) {
            setState(() => _filter = _filter.copyWith(sortBy: option));
          },
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          itemBuilder: (_) => CatalogSortOption.values
              .map(
                (opt) => PopupMenuItem<CatalogSortOption>(
                  value: opt,
                  child: Row(
                    children: [
                      Icon(
                        opt == _filter.sortBy
                            ? Icons.check_rounded
                            : Icons.sort_rounded,
                        size: 16,
                        color: opt == _filter.sortBy
                            ? AppColors.primaryBlue
                            : AppColors.textMuted,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        opt.label,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: opt == _filter.sortBy
                              ? FontWeight.bold
                              : FontWeight.w500,
                          color: opt == _filter.sortBy
                              ? AppColors.primaryBlue
                              : AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              )
              .toList(),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _filter.sortBy.label,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(width: 3),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 34),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: const BoxDecoration(
              color: AppColors.primaryBlueSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.search_off_rounded,
              size: 28,
              color: AppColors.primaryBlue,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Perangkat Tidak Ditemukan',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Coba gunakan kata kunci lain atau ubah filter kategori dan rentang harga.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton(
            onPressed: _resetAllFilters,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primaryBlue,
              side: const BorderSide(color: AppColors.primaryBlue),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Reset Pencarian & Filter',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalibrationBanner() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.softShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              color: AppColors.primaryBlueSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.verified_user_outlined,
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
                  'Unit Siap Deploy & Terkalibrasi',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Termasuk sertifikasi frekuensi & baterai cadangan',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryPill extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryPill({
    required this.label,
    this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? AppColors.primaryBlue : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? AppColors.primaryBlue : AppColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 13,
                  color: selected ? Colors.white : AppColors.redDanger,
                ),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kartu Unit Katalog Anti-Crop 2 Kolom sesuai Klaster Hijau Stitch.
class _UnitCatalogCard extends StatelessWidget {
  final UnitModel unit;
  final bool isWishlisted;
  final int inCartQuantity;
  final VoidCallback onTapCard;
  final VoidCallback onToggleWishlist;
  final VoidCallback onAddToCart;
  final VoidCallback onRentNow;

  const _UnitCatalogCard({
    required this.unit,
    required this.isWishlisted,
    required this.inCartQuantity,
    required this.onTapCard,
    required this.onToggleWishlist,
    required this.onAddToCart,
    required this.onRentNow,
  });

  @override
  Widget build(BuildContext context) {
    final isLowStock = unit.isLowStock;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTapCard,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
            boxShadow: AppColors.softShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Anti-Crop White Studio Canvas
              Container(
                height: 104,
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
                ),
                child: Stack(
                  children: [
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 24, 12, 6),
                        child: UnitStudioArtwork(unit: unit, size: 70),
                      ),
                    ),
                    // Stock Pill (top-left)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: isLowStock
                              ? AppColors.amberSoft
                              : AppColors.greenSoft,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color:
                                (isLowStock
                                        ? AppColors.amberWarning
                                        : AppColors.greenSuccess)
                                    .withValues(alpha: 0.35),
                          ),
                        ),
                        child: Text(
                          'STOK ${unit.stock}',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: isLowStock
                                ? AppColors.amberDark
                                : AppColors.greenDark,
                          ),
                        ),
                      ),
                    ),
                    // Wishlist Toggle (top-right)
                    Positioned(
                      top: 4,
                      right: 4,
                      child: InkWell(
                        onTap: onToggleWishlist,
                        borderRadius: BorderRadius.circular(16),
                        child: Padding(
                          padding: const EdgeInsets.all(5),
                          child: Icon(
                            isWishlisted
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            size: 16,
                            color: isWishlisted
                                ? AppColors.redDanger
                                : AppColors.textMuted,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: AppColors.divider),

              // Body Meta + Buttons
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Category Pill + Short SKU
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryBlueSoft,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              unit.category.label,
                              style: const TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primaryBlue,
                              ),
                            ),
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              unit.shortCode,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.right,
                              style: const TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),

                      // Unit Name
                      Text(
                        unit.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                          height: 1.22,
                        ),
                      ),
                      const Spacer(),

                      // Price Row
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: TeraFormatter.rupiah(unit.monthlyPrice),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: AppColors.navyDark,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            const TextSpan(
                              text: '/bln',
                              style: TextStyle(
                                fontSize: 10,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),

                      // Action Row: [Cart Icon] + [Sewa]
                      Row(
                        children: [
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              InkWell(
                                onTap: onAddToCart,
                                borderRadius: BorderRadius.circular(9),
                                child: Container(
                                  width: 36,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: inCartQuantity > 0
                                        ? AppColors.primaryBlueSoft
                                        : AppColors.scaffoldBg,
                                    borderRadius: BorderRadius.circular(9),
                                    border: Border.all(
                                      color: inCartQuantity > 0
                                          ? AppColors.primaryBlue
                                          : AppColors.border,
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.add_shopping_cart_rounded,
                                    size: 16,
                                    color: inCartQuantity > 0
                                        ? AppColors.primaryBlue
                                        : AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              if (inCartQuantity > 0)
                                Positioned(
                                  top: -5,
                                  right: -5,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4.5,
                                      vertical: 1,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.primaryBlue,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      '$inCartQuantity',
                                      style: const TextStyle(
                                        fontSize: 8.5,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: SizedBox(
                              height: 34,
                              child: ElevatedButton(
                                onPressed: onRentNow,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primaryBlue,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  padding: EdgeInsets.zero,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(9),
                                  ),
                                ),
                                child: const Text(
                                  'Sewa',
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
              ),
            ],
          ),
        ),
      ),
    );
  }
}
