import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../models/unit_model.dart';

enum CatalogSortOption {
  terbaru('Terbaru'),
  termurah('Harga Terendah'),
  termahal('Harga Tertinggi'),
  stokTerbanyak('Stok Terbanyak'),
  namaAZ('Nama A–Z');

  final String label;
  const CatalogSortOption(this.label);
}

enum StockFilterOption {
  semua('Semua Stok'),
  banyak('Stok Banyak (≥10)'),
  terbatas('Stok Terbatas (<10)');

  final String label;
  const StockFilterOption(this.label);
}

enum PriceRangeFilter {
  semua('Semua Harga'),
  diBawah500('< Rp 500rb'),
  antara500Dan1Jt('Rp 500rb – 1jt'),
  diAtas1Jt('> Rp 1jt');

  final String label;
  const PriceRangeFilter(this.label);
}

class CatalogFilterState {
  final UnitCategory? category;
  final bool onlyFavorites;
  final StockFilterOption stockFilter;
  final PriceRangeFilter priceFilter;
  final CatalogSortOption sortBy;

  const CatalogFilterState({
    this.category,
    this.onlyFavorites = false,
    this.stockFilter = StockFilterOption.semua,
    this.priceFilter = PriceRangeFilter.semua,
    this.sortBy = CatalogSortOption.terbaru,
  });

  int get activeFilterCount {
    var count = 0;
    if (category != null) count++;
    if (onlyFavorites) count++;
    if (stockFilter != StockFilterOption.semua) count++;
    if (priceFilter != PriceRangeFilter.semua) count++;
    if (sortBy != CatalogSortOption.terbaru) count++;
    return count;
  }

  CatalogFilterState copyWith({
    UnitCategory? category,
    bool clearCategory = false,
    bool? onlyFavorites,
    StockFilterOption? stockFilter,
    PriceRangeFilter? priceFilter,
    CatalogSortOption? sortBy,
  }) {
    return CatalogFilterState(
      category: clearCategory ? null : (category ?? this.category),
      onlyFavorites: onlyFavorites ?? this.onlyFavorites,
      stockFilter: stockFilter ?? this.stockFilter,
      priceFilter: priceFilter ?? this.priceFilter,
      sortBy: sortBy ?? this.sortBy,
    );
  }
}

/// Bottom Sheet Filter & Urutkan Katalog Perangkat.
class CatalogFilterBottomSheet extends StatefulWidget {
  final CatalogFilterState initialState;

  const CatalogFilterBottomSheet({
    super.key,
    required this.initialState,
  });

  static Future<CatalogFilterState?> show(
    BuildContext context, {
    required CatalogFilterState current,
  }) {
    return showModalBottomSheet<CatalogFilterState>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CatalogFilterBottomSheet(initialState: current),
    );
  }

  @override
  State<CatalogFilterBottomSheet> createState() =>
      _CatalogFilterBottomSheetState();
}

class _CatalogFilterBottomSheetState extends State<CatalogFilterBottomSheet> {
  late CatalogFilterState _draft;

  @override
  void initState() {
    super.initState();
    _draft = widget.initialState;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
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
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Filter & Urutkan Katalog',
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _draft = const CatalogFilterState();
                      });
                    },
                    child: const Text(
                      'Reset',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryBlue,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Kategori
              const _FilterLabel('Kategori Perangkat'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _ChoicePill(
                    label: 'Semua',
                    selected: _draft.category == null,
                    onTap: () => setState(
                      () => _draft = _draft.copyWith(clearCategory: true),
                    ),
                  ),
                  ...UnitCategory.values.map(
                    (cat) => _ChoicePill(
                      label: cat.label,
                      selected: _draft.category == cat,
                      onTap: () => setState(
                        () => _draft = _draft.copyWith(category: cat),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Ketersediaan Stok
              const _FilterLabel('Ketersediaan Stok'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: StockFilterOption.values
                    .map(
                      (opt) => _ChoicePill(
                        label: opt.label,
                        selected: _draft.stockFilter == opt,
                        onTap: () => setState(
                          () => _draft = _draft.copyWith(stockFilter: opt),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 16),

              // Rentang Harga Sewa
              const _FilterLabel('Tarif Sewa / Bulan'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: PriceRangeFilter.values
                    .map(
                      (opt) => _ChoicePill(
                        label: opt.label,
                        selected: _draft.priceFilter == opt,
                        onTap: () => setState(
                          () => _draft = _draft.copyWith(priceFilter: opt),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 14),

              // Toggle Wishlist
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.scaffoldBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  value: _draft.onlyFavorites,
                  activeTrackColor: AppColors.primaryBlue,
                  title: const Text(
                    'Hanya Unit Favorit (Wishlist)',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  onChanged: (val) {
                    setState(
                      () => _draft = _draft.copyWith(onlyFavorites: val),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),

              // Urutkan
              const _FilterLabel('Urutkan Berdasarkan'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: CatalogSortOption.values
                    .map(
                      (opt) => _ChoicePill(
                        label: opt.label,
                        selected: _draft.sortBy == opt,
                        onTap: () => setState(
                          () => _draft = _draft.copyWith(sortBy: opt),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 22),

              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context, _draft),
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
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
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

class _FilterLabel extends StatelessWidget {
  final String text;
  const _FilterLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
      ),
    );
  }
}

class _ChoicePill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ChoicePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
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
            color: selected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

