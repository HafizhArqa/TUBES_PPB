import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../constants/app_colors.dart';
import '../core/state/tera_sync_service.dart';
import '../models/catalog_cart_state.dart';
import '../models/unit_model.dart';
import '../utils/currency_formatter.dart';
import '../widgets/catalog_device_illustrations.dart';
import '../widgets/catalog_filter_sheet.dart';
import '../widgets/flash_toast.dart';
import '../widgets/tera_brand_header.dart';
import 'unit_detail_screen.dart';

class UnitCatalogScreen extends StatefulWidget {
  final VoidCallback onOpenCart;

  const UnitCatalogScreen({super.key, required this.onOpenCart});

  @override
  State<UnitCatalogScreen> createState() => _UnitCatalogScreenState();
}

class _UnitCatalogScreenState extends State<UnitCatalogScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';
  CatalogFilterState _filter = const CatalogFilterState();

  static const Color _pageBg = AppColors.scaffoldBg;
  static const Color _cardBorder = Color(0xFFE2E8F0);

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<UnitModel> _applyFilters(CatalogCartState state) {
    final q = _searchQuery.trim().toLowerCase();

    final list = state.catalogUnits.where((unit) {
      if (_filter.category != null && unit.category != _filter.category) {
        return false;
      }
      if (_filter.brand != null &&
          unit.brand.toUpperCase() != _filter.brand!.toUpperCase()) {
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
      if (q.isNotEmpty) {
        final hay =
            '${unit.name} ${unit.sku} ${unit.shortCode} ${unit.brand} ${unit.category.label} ${unit.frequency}'
                .toLowerCase();
        if (!hay.contains(q)) return false;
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

  bool get _hasAnyFilter =>
      _filter.activeFilterCount > 0 || _searchQuery.trim().isNotEmpty;

  void _resetAll() {
    _searchCtrl.clear();
    setState(() {
      _searchQuery = '';
      _filter = const CatalogFilterState();
    });
  }

  Future<void> _openFilterSheet() async {
    final next = await CatalogFilterBottomSheet.show(context, current: _filter);
    if (next != null && mounted) {
      setState(() => _filter = next);
    }
  }

  void _openUnitDetail(UnitModel unit) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            UnitDetailScreen(unit: unit, onGoToCart: widget.onOpenCart),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: CatalogCartState.instance,
      builder: (context, _) {
        final state = CatalogCartState.instance;
        final units = _applyFilters(state);

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: Scaffold(
            backgroundColor: TeraBrandHeader.headerColor,
            body: Column(
              children: [
                // 1. Sticky solid blue header + search bar pill & filter bulat
                TeraBrandHeader(bottomContent: _buildSearchAndFilterRow()),

                // 2. Curved rounded-top content sheet (stays below sticky header)
                Expanded(
                  child: TeraCurvedContentSheet(
                    backgroundColor: _pageBg,
                    child: RefreshIndicator(
                      color: AppColors.primaryBlue,
                      onRefresh: () async {
                        try {
                          await TeraSyncService.refreshActiveCompany(context);
                        } catch (_) {}
                      },
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 18, 16, 104),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // 2. Category Chips Clean
                              _buildCategoryChips(),
                              const SizedBox(height: 14),

                              // 3. Active Cart Strip
                              if (state.cartItems.isNotEmpty) ...[
                                _buildActiveCartBanner(state),
                                const SizedBox(height: 16),
                              ],

                              // 4. Section Header: Perangkat Siap Sewa
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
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
                                  if (_hasAnyFilter)
                                    GestureDetector(
                                      onTap: _resetAll,
                                      child: const Padding(
                                        padding: EdgeInsets.only(right: 10),
                                        child: Text(
                                          'Reset',
                                          style: TextStyle(
                                            fontSize: AppFontSize.description,
                                            color: AppColors.redDanger,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                  Text(
                                    '${units.length} model',
                                    style: const TextStyle(
                                      fontSize: AppFontSize.description,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.primaryBlue,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),

                              // 5. Grid 2 Kolom Kartu Pure Putih + Foto Asli Perangkat
                              if (units.isEmpty)
                                _buildEmptyState()
                              else
                                GridView.builder(
                                  shrinkWrap: true,
                                  padding: EdgeInsets.zero,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: units.length,
                                  gridDelegate:
                                      const SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 2,
                                        crossAxisSpacing: 12,
                                        mainAxisSpacing: 12,
                                        mainAxisExtent: 244,
                                      ),
                                  itemBuilder: (context, index) {
                                    final unit = units[index];
                                    return _PureWhiteUnitCard(
                                      unit: unit,
                                      inCartQty: state.quantityInCart(unit.id),
                                      onTap: () => _openUnitDetail(unit),
                                      onQuickAdd: () {
                                        final ok = state.addUnitToCart(unit);
                                        showFlashToast(
                                          context,
                                          ok
                                              ? '${unit.name} ditambahkan ke keranjang.'
                                              : 'Stok maksimal (${unit.stock} unit) tercapai.',
                                          isSuccess: ok,
                                        );
                                      },
                                    );
                                  },
                                ),

                              const SizedBox(height: 18),

                              // 6. Card Info Kalibrasi Pure Putih
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: _cardBorder),
                                  boxShadow: AppColors.softShadow,
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: AppColors.primaryBlueSoft,
                                        borderRadius: BorderRadius.circular(12),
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
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Unit Siap Deploy & Terkalibrasi',
                                            style: TextStyle(
                                              fontSize: AppFontSize.subtitle,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                          SizedBox(height: 2),
                                          Text(
                                            'Sertifikasi frekuensi, baterai cadangan & garansi SLA 99.6%',
                                            style: TextStyle(
                                              fontSize: AppFontSize.description,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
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

  /// Baris pencarian pill pure putih + tombol filter bulat di dalam header biru sticky.
  Widget _buildSearchAndFilterRow() {
    final activeFilters = _filter.activeFilterCount;
    final hasFilter = activeFilters > 0;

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
              onChanged: (v) => setState(() => _searchQuery = v),
              textInputAction: TextInputAction.search,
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
        Stack(
          clipBehavior: Clip.none,
          children: [
            Material(
              color: hasFilter ? AppColors.navyDark : Colors.white,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: _openFilterSheet,
                customBorder: const CircleBorder(),
                child: SizedBox(
                  width: 46,
                  height: 46,
                  child: Icon(
                    Icons.tune_rounded,
                    color: hasFilter ? Colors.white : AppColors.primaryBlue,
                    size: 20,
                  ),
                ),
              ),
            ),
            if (hasFilter)
              Positioned(
                top: -2,
                right: -2,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5.5,
                    vertical: 1.5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.redDanger,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                  child: Text(
                    '$activeFilters',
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

  Widget _buildCategoryChips() {
    return SizedBox(
      height: 36,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _CleanCategoryChip(
            label: 'Semua',
            selected: _filter.category == null,
            onTap: () =>
                setState(() => _filter = _filter.copyWith(clearCategory: true)),
          ),
          ...UnitCategory.values.map((cat) {
            final selected = _filter.category == cat;
            return _CleanCategoryChip(
              label: cat.label,
              selected: selected,
              onTap: () {
                setState(() {
                  _filter = selected
                      ? _filter.copyWith(clearCategory: true)
                      : _filter.copyWith(category: cat);
                });
              },
            );
          }),
        ],
      ),
    );
  }

  Widget _buildActiveCartBanner(CatalogCartState state) {
    return Material(
      color: AppColors.primaryBlue,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: widget.onOpenCart,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Icon(
                  Icons.shopping_cart_outlined,
                  size: 16,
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
                    fontSize: AppFontSize.description,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              const Text(
                'Lihat',
                style: TextStyle(
                  fontSize: AppFontSize.description,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 2),
              const Icon(
                Icons.chevron_right_rounded,
                size: 16,
                color: Colors.white,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.softShadow,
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
            onPressed: _resetAll,
            child: const Text(
              'Tampilkan Semua Perangkat',
              style: TextStyle(
                fontSize: AppFontSize.description,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryBlue,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CleanCategoryChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CleanCategoryChip({
    required this.label,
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
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

/// Kartu produk pure putih (`#FFFFFF`) agar kontras tegas dengan background + foto studio asli.
class _PureWhiteUnitCard extends StatelessWidget {
  final UnitModel unit;
  final int inCartQty;
  final VoidCallback onTap;
  final VoidCallback onQuickAdd;

  const _PureWhiteUnitCard({
    required this.unit,
    required this.inCartQty,
    required this.onTap,
    required this.onQuickAdd,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: AppColors.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Stage foto studio pure putih (anti-crop, menyatu mulus dengan foto asli)
              Container(
                height: 106,
                width: double.infinity,
                color: Colors.white,
                child: Stack(
                  children: [
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 24, 12, 6),
                        child: UnitStudioArtwork(unit: unit, size: 74),
                      ),
                    ),
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF0F172A)
                                  .withValues(alpha: 0.06),
                              blurRadius: 6,
                              offset: const Offset(0, 1.5),
                            ),
                          ],
                        ),
                        child: Text(
                          unit.stock <= 0 ? 'Habis' : 'Stok ${unit.stock}',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            color: unit.stock <= 0
                                ? AppColors.redDanger
                                : unit.isLowStock
                                ? const Color(0xFFD97706)
                                : AppColors.greenDark,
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
                        '${unit.displayCategory} • ${unit.shortCode}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: AppFontSize.description,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        unit.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: AppFontSize.subtitle,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                          height: 1.24,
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
                              child: Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(
                                      text: TeraFormatter.rupiah(
                                        unit.monthlyPrice,
                                      ),
                                      style: const TextStyle(
                                        fontSize: AppFontSize.subtitle,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.navyDark,
                                        fontFeatures: [
                                          FontFeature.tabularFigures(),
                                        ],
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
                                maxLines: 1,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          InkWell(
                            onTap: onQuickAdd,
                            borderRadius: BorderRadius.circular(9),
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: inCartQty > 0
                                    ? AppColors.primaryBlue
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(9),
                                border: inCartQty > 0
                                    ? null
                                    : Border.all(
                                        color: const Color(0xFFE2E8F0),
                                      ),
                                boxShadow: [
                                  BoxShadow(
                                    color: inCartQty > 0
                                        ? AppColors.primaryBlue.withValues(
                                            alpha: 0.28,
                                          )
                                        : const Color(0xFF0F172A)
                                              .withValues(alpha: 0.10),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2.5),
                                  ),
                                ],
                              ),
                              child: Center(
                                child: inCartQty > 0
                                    ? Text(
                                        '$inCartQty',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.add_rounded,
                                        size: 16,
                                        color: AppColors.primaryBlue,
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
