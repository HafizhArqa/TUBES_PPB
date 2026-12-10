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
  final String? brand;
  final StockFilterOption stockFilter;
  final PriceRangeFilter priceFilter;
  final CatalogSortOption sortBy;

  const CatalogFilterState({
    this.category,
    this.brand,
    this.stockFilter = StockFilterOption.semua,
    this.priceFilter = PriceRangeFilter.semua,
    this.sortBy = CatalogSortOption.terbaru,
  });

  int get activeFilterCount {
    var count = 0;
    if (category != null) count++;
    if (brand != null) count++;
    if (stockFilter != StockFilterOption.semua) count++;
    if (priceFilter != PriceRangeFilter.semua) count++;
    if (sortBy != CatalogSortOption.terbaru) count++;
    return count;
  }

  CatalogFilterState copyWith({
    UnitCategory? category,
    bool clearCategory = false,
    String? brand,
    bool clearBrand = false,
    StockFilterOption? stockFilter,
    PriceRangeFilter? priceFilter,
    CatalogSortOption? sortBy,
  }) {
    return CatalogFilterState(
      category: clearCategory ? null : (category ?? this.category),
      brand: clearBrand ? null : (brand ?? this.brand),
      stockFilter: stockFilter ?? this.stockFilter,
      priceFilter: priceFilter ?? this.priceFilter,
      sortBy: sortBy ?? this.sortBy,
    );
  }
}

/// Bottom Sheet Filter Perangkat dengan gaya `ChoiceChip` identik branch `marta`.
class CatalogFilterBottomSheet extends StatefulWidget {
  final CatalogFilterState initialState;

  const CatalogFilterBottomSheet({super.key, required this.initialState});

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

  static const _brands = ['MOTOROLA', 'HYTERA', 'ICOM', 'DIAMOND', 'HUSTLER'];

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
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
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
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Filter Perangkat',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() => _draft = const CatalogFilterState());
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

              const _FilterLabel('Kategori Perangkat'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildChip(
                    label: 'Semua',
                    selected: _draft.category == null,
                    onTap: () => setState(
                      () => _draft = _draft.copyWith(clearCategory: true),
                    ),
                  ),
                  ...UnitCategory.values.map(
                    (cat) => _buildChip(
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

              const _FilterLabel('Merk'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildChip(
                    label: 'Semua',
                    selected: _draft.brand == null,
                    onTap: () => setState(
                      () => _draft = _draft.copyWith(clearBrand: true),
                    ),
                  ),
                  ..._brands.map(
                    (brand) => _buildChip(
                      label: brand,
                      selected: _draft.brand == brand,
                      onTap: () => setState(
                        () => _draft = _draft.copyWith(brand: brand),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              const _FilterLabel('Ketersediaan Stok'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: StockFilterOption.values
                    .map(
                      (opt) => _buildChip(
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

              const _FilterLabel('Tarif Sewa / Bulan'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: PriceRangeFilter.values
                    .map(
                      (opt) => _buildChip(
                        label: opt.label,
                        selected: _draft.priceFilter == opt,
                        onTap: () => setState(
                          () => _draft = _draft.copyWith(priceFilter: opt),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 16),

              const _FilterLabel('Urutkan Berdasarkan'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: CatalogSortOption.values
                    .map(
                      (opt) => _buildChip(
                        label: opt.label,
                        selected: _draft.sortBy == opt,
                        onTap: () => setState(
                          () => _draft = _draft.copyWith(sortBy: opt),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 20),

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
                      fontSize: 13.5,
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

  Widget _buildChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.primaryBlue,
      backgroundColor: AppColors.scaffoldBg,
      showCheckmark: false,
      side: BorderSide(
        color: selected ? AppColors.primaryBlue : AppColors.border,
      ),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: selected ? Colors.white : AppColors.textPrimary,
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
        color: AppColors.textSecondary,
      ),
    );
  }
}
