import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../constants/app_colors.dart';
import '../models/app_state.dart';
import '../models/cart_models.dart';
import '../utils/currency_formatter.dart';
import '../widgets/app_dialogs.dart';
import '../widgets/catalog_device_illustrations.dart';
import '../widgets/company_form_sheet.dart';
import '../widgets/portal_top_app_bar.dart';
import '../widgets/quick_add_unit_sheet.dart';
import '../widgets/submission_success_sheet.dart';
import 'edit_company_screen.dart';
import 'profile_screen.dart';

/// Screen 10 — Keranjang Sewa & Formulir Pengajuan (Modul 3 — Klaster Hijau).
class CartScreen extends StatefulWidget {
  final ValueChanged<int> onSwitchTab;

  const CartScreen({
    super.key,
    required this.onSwitchTab,
  });

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final _formKey = GlobalKey<FormState>();
  final _siteCtrl = TextEditingController(
    text: 'Site Tambang Morowali & Jakarta',
  );
  final _notesCtrl = TextEditingController();

  TransactionScheme _scheme = TransactionScheme.kontrakSewa;
  int _durationMonths = 12;
  String _rentalPaymentPlan = 'Angsuran Bulanan';
  String _buyPaymentPlan = 'Transfer Penuh (100%)';
  bool _waPreviewExpanded = false;

  static const _durationOptions = [6, 12, 18, 24, 36, 48, 60];
  static const _rentalPaymentPlans = [
    'Angsuran Bulanan',
    'Termin Per 3 Bulan',
    'Termin Per 6 Bulan',
    'Pelunasan di Muka',
  ];
  static const _buyPaymentPlans = [
    'Transfer Penuh (100%)',
    'DP 50% + Pelunasan BAST',
  ];

  String get _activePaymentPlan => _scheme == TransactionScheme.kontrakSewa
      ? _rentalPaymentPlan
      : _buyPaymentPlan;

  @override
  void dispose() {
    _siteCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _confirmClearCart(AppState state) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Kosongkan Keranjang?',
          style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Semua ${state.cartCount} model (${state.totalCartUnits} unit) akan dihapus dari daftar keranjang sewa.',
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              state.clearCart();
              showFlashToast(context, 'Keranjang sewa dikosongkan.');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.redDanger,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Kosongkan'),
          ),
        ],
      ),
    );
  }

  void _showIncompleteProfileDialog(AppState state) {
    final missing = state.missingProfileFields.join(', ');
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: const BoxDecoration(
                  color: AppColors.amberSoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.domain_verification_outlined,
                  color: AppColors.amberDark,
                  size: 28,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Profil Perusahaan Belum Lengkap',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Pengajuan kontrak B2B untuk ${state.companyName} memerlukan kelengkapan: $missing.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textPrimary,
                        side: const BorderSide(color: AppColors.border),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11),
                        ),
                      ),
                      child: const Text(
                        'Nanti',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const EditCompanyScreen(),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryBlue,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11),
                        ),
                      ),
                      child: const Text(
                        'Lengkapi Profil',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _handleSubmitRequest(AppState state) {
    if (state.cartItems.isEmpty) {
      showFlashToast(
        context,
        'Tambahkan minimal satu perangkat sebelum mengirim pengajuan.',
        isSuccess: false,
      );
      return;
    }

    // Gerbang Kelengkapan Profil B2B (4 field wajib sesuai aturan bisnis TERA)
    if (!state.isProfileComplete) {
      _showIncompleteProfileDialog(state);
      return;
    }

    if (!(_formKey.currentState?.validate() ?? false)) {
      showFlashToast(
        context,
        'Lengkapi Lokasi Site Pemasangan terlebih dahulu.',
        isSuccess: false,
      );
      return;
    }

    final record = state.submitRentalRequest(
      scheme: _scheme,
      durationMonths: _durationMonths,
      paymentPlan: _activePaymentPlan,
      siteLocation: _siteCtrl.text,
      technicalNotes: _notesCtrl.text,
    );

    showFlashToast(
      context,
      'Pengajuan ${record.requestCode} berhasil dikirim ke Admin TERA.',
    );

    SubmissionSuccessBottomSheet.show(
      context,
      record: record,
      onOpenHistory: () => widget.onSwitchTab(4),
      onBackToCatalog: () => widget.onSwitchTab(1),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.instance,
      builder: (context, _) {
        final state = AppState.instance;
        final isRent = _scheme == TransactionScheme.kontrakSewa;
        final estimatedTotal = isRent
            ? state.cartMonthlySubtotal * _durationMonths
            : state.cartBuySubtotal;

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: Scaffold(
            backgroundColor: AppColors.scaffoldBg,
            body: Column(
              children: [
                const PortalTopAppBar(),

                // Scrollable Body
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 1. Header Keranjang + Tombol "+ Tambah Unit"
                        _buildCartHeader(state),
                        const SizedBox(height: 12),

                        if (state.cartItems.isEmpty)
                          _buildEmptyCartCard()
                        else ...[
                          // 2. Daftar Item Keranjang
                          ...state.cartItems.map(
                            (item) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _CartItemCard(
                                item: item,
                                isRentalScheme: isRent,
                                onDecrement: () {
                                  if (item.quantity <= 1) {
                                    state.removeFromCart(item.unit.id);
                                    showFlashToast(
                                      context,
                                      '${item.unit.name} dihapus dari keranjang.',
                                    );
                                  } else {
                                    state.updateCartQuantity(
                                      item.unit.id,
                                      item.quantity - 1,
                                    );
                                  }
                                },
                                onIncrement: () {
                                  final ok = state.updateCartQuantity(
                                    item.unit.id,
                                    item.quantity + 1,
                                  );
                                  if (!ok) {
                                    showFlashToast(
                                      context,
                                      'Stok maksimal tersedia: ${item.unit.stock} unit.',
                                      isSuccess: false,
                                    );
                                  }
                                },
                                onRemove: () {
                                  state.removeFromCart(item.unit.id);
                                  showFlashToast(
                                    context,
                                    '${item.unit.name} dihapus dari keranjang.',
                                  );
                                },
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),

                          // 3. Peringatan jika Profil B2B Belum Lengkap
                          if (!state.isProfileComplete) ...[
                            _buildIncompleteB2bBanner(state),
                            const SizedBox(height: 12),
                          ],

                          // 4. Form Card: Skema & Detail Pengajuan
                          Form(
                            key: _formKey,
                            child: _buildProposalFormCard(state, isRent),
                          ),
                          const SizedBox(height: 12),

                          // 5. Accordion: Preview Pesan WhatsApp Admin
                          _buildWhatsappPreviewAccordion(state),
                          const SizedBox(height: 8),
                        ],
                      ],
                    ),
                  ),
                ),

                // 6. PINNED Sticky Bottom Checkout Bar (tepat di atas Bottom Nav)
                if (state.cartItems.isNotEmpty)
                  _buildStickyCheckoutBar(
                    state: state,
                    isRent: isRent,
                    estimatedTotal: estimatedTotal,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCartHeader(AppState state) {
    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: Text(
                  'Keranjang Sewa (${state.cartCount} Model)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
              if (state.cartCount > 0) ...[
                const SizedBox(width: 6),
                Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    color: AppColors.primaryBlue,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (state.cartItems.isNotEmpty)
          IconButton(
            tooltip: 'Kosongkan Keranjang',
            onPressed: () => _confirmClearCart(state),
            visualDensity: VisualDensity.compact,
            icon: const Icon(
              Icons.delete_sweep_outlined,
              size: 20,
              color: AppColors.textMuted,
            ),
          ),
        const SizedBox(width: 4),
        InkWell(
          onTap: () => QuickAddUnitBottomSheet.show(context),
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.primaryBlueSoft,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppColors.primaryBlue.withValues(alpha: 0.2),
              ),
            ),
            child: const Text(
              '+ Tambah Unit',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: AppColors.primaryBlue,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyCartCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 34, 22, 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: AppColors.primaryBlueSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.shopping_cart_outlined,
              size: 30,
              color: AppColors.primaryBlue,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Keranjang Sewa Masih Kosong',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Tambahkan perangkat Handy Talky, Radio Rig, Repeater, atau Antena dari katalog untuk menyusun pengajuan.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => QuickAddUnitBottomSheet.show(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primaryBlue,
                    side: const BorderSide(color: AppColors.primaryBlue),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                  child: const Text(
                    '+ Tambah Cepat',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => widget.onSwitchTab(1),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                  child: const Text(
                    'Jelajahi Katalog',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildIncompleteB2bBanner(AppState state) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.amberSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.amberWarning.withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: AppColors.amberDark,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Kelengkapan Profil B2B Dibutuhkan',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.amberDark,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Data belum lengkap: ${state.missingProfileFields.join(", ")}. Lengkapi terlebih dahulu sebelum mengirim pengajuan.',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textPrimary,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 8),
                InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ProfileScreen()),
                    );
                  },
                  child: const Text(
                    'Lengkapi Profil & NPWP →',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryBlue,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProposalFormCard(AppState state, bool isRent) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title + Verified Pill
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'Skema & Detail Pengajuan',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: state.isProfileComplete
                      ? AppColors.greenSoft
                      : AppColors.amberSoft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  state.isProfileComplete ? 'B2B Verified' : 'Lengkapi B2B',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: state.isProfileComplete
                        ? AppColors.greenDark
                        : AppColors.amberDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Toggle Kontrak Sewa vs Beli Lepas
          Row(
            children: [
              Expanded(
                child: _SchemeToggleCard(
                  scheme: TransactionScheme.kontrakSewa,
                  selected: _scheme == TransactionScheme.kontrakSewa,
                  onTap: () => setState(
                    () => _scheme = TransactionScheme.kontrakSewa,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SchemeToggleCard(
                  scheme: TransactionScheme.beliLepas,
                  selected: _scheme == TransactionScheme.beliLepas,
                  onTap: () => setState(
                    () => _scheme = TransactionScheme.beliLepas,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Durasi Sewa & Skema Bayar
          if (isRent)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _buildDropdownField<int>(
                    label: 'Durasi Sewa *',
                    value: _durationMonths,
                    items: _durationOptions
                        .map(
                          (m) => DropdownMenuItem<int>(
                            value: m,
                            child: Text('$m Bulan'),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _durationMonths = v);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildDropdownField<String>(
                    label: 'Skema Bayar *',
                    value: _rentalPaymentPlan,
                    items: _rentalPaymentPlans
                        .map(
                          (p) => DropdownMenuItem<String>(
                            value: p,
                            child: Text(
                              p,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _rentalPaymentPlan = v);
                    },
                  ),
                ),
              ],
            )
          else
            _buildDropdownField<String>(
              label: 'Skema Pembayaran Beli Lepas *',
              value: _buyPaymentPlan,
              items: _buyPaymentPlans
                  .map(
                    (p) => DropdownMenuItem<String>(
                      value: p,
                      child: Text(p),
                    ),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _buyPaymentPlan = v);
              },
            ),
          const SizedBox(height: 13),

          // Read-Only Info Card: Biaya Pemasangan Awal (OTC)
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: AppColors.scaffoldBg,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.construction_rounded,
                      size: 16,
                      color: AppColors.primaryBlue,
                    ),
                    const SizedBox(width: 7),
                    const Expanded(
                      child: Text(
                        'Biaya Pemasangan Awal (OTC)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlueSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'Ditentukan Admin',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                const Text(
                  'Survey lokasi, instalasi repeater/antena, dan perizinan kanal ditetapkan pada dokumen penawaran resmi.',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Dropdown Perusahaan Mitra + Opsi Daftar PT Baru
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'Perusahaan Mitra *',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: () => CompanyFormBottomSheet.show(context),
                child: const Text(
                  '+ Daftar PT Baru',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryBlue,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: AppColors.scaffoldBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: state.activeCompany.idPelanggan,
                isExpanded: true,
                icon: const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: AppColors.textSecondary,
                ),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
                items: state.companies
                    .map(
                      (c) => DropdownMenuItem<String>(
                        value: c.idPelanggan,
                        child: Text(
                          c.dropdownLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (id) {
                  if (id != null) {
                    state.switchCompany(id);
                  }
                },
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Input Lokasi Site Pemasangan
          const Text(
            'Lokasi Site Pemasangan *',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: _siteCtrl,
            onChanged: (_) => setState(() {}),
            validator: (val) => (val == null || val.trim().isEmpty)
                ? 'Lokasi site pemasangan wajib diisi'
                : null,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
            decoration: InputDecoration(
              hintText: 'Contoh: Site Tambang Morowali & Jakarta',
              hintStyle: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textMuted,
              ),
              suffixIcon: const Icon(
                Icons.location_on_outlined,
                size: 19,
                color: AppColors.textSecondary,
              ),
              filled: true,
              fillColor: AppColors.scaffoldBg,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 11,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.primaryBlue),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Input Catatan Teknis (Opsional)
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Catatan Teknis',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              SizedBox(width: 8),
              Text(
                'Opsional',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: _notesCtrl,
            onChanged: (_) => setState(() {}),
            maxLines: 3,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textPrimary,
            ),
            decoration: InputDecoration(
              hintText:
                  'Contoh: Frekuensi TX/RX spesifik UHF 400-470MHz, bantuan antenna omni...',
              hintStyle: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textMuted,
              ),
              filled: true,
              fillColor: AppColors.scaffoldBg,
              contentPadding: const EdgeInsets.all(12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.primaryBlue),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDropdownField<T>({
    required String label,
    required T value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: AppColors.scaffoldBg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              value: value,
              isExpanded: true,
              icon: const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: AppColors.textSecondary,
              ),
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
              items: items,
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWhatsappPreviewAccordion(AppState state) {
    final previewText = state.buildWhatsappPreview(
      scheme: _scheme,
      durationMonths: _durationMonths,
      paymentPlan: _activePaymentPlan,
      siteLocation: _siteCtrl.text,
      technicalNotes: _notesCtrl.text,
    );

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.softShadow,
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () =>
                setState(() => _waPreviewExpanded = !_waPreviewExpanded),
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: AppColors.greenSoft,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.chat_rounded,
                      size: 16,
                      color: AppColors.greenDark,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Preview Pesan WhatsApp Admin',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Icon(
                    _waPreviewExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
          if (_waPreviewExpanded) ...[
            const Divider(height: 1, color: AppColors.divider),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.scaffoldBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      previewText,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textPrimary,
                        height: 1.48,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: previewText));
                        showFlashToast(
                          context,
                          'Preview pesan WhatsApp disalin ke clipboard.',
                        );
                      },
                      icon: const Icon(Icons.copy_rounded, size: 15),
                      label: const Text(
                        'Salin Pesan',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Sticky Bottom Checkout Bar terpin rapi tepat di atas Bottom Navigation Bar.
  Widget _buildStickyCheckoutBar({
    required AppState state,
    required bool isRent,
    required int estimatedTotal,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 11, 16, 11),
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: AppColors.border)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isRent
                      ? 'Estimasi Total ($_durationMonths Bln)'
                      : 'Estimasi Beli Lepas',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  TeraFormatter.rupiah(estimatedTotal),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: AppColors.primaryBlue,
                    letterSpacing: -0.3,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                Text(
                  isRent
                      ? '${TeraFormatter.rupiah(state.cartMonthlySubtotal)}/bln • OTC terpisah'
                      : '${state.totalCartUnits} unit • OTC terpisah',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            height: 44,
            child: ElevatedButton.icon(
              onPressed: () => _handleSubmitRequest(state),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11),
                ),
              ),
              icon: const Icon(Icons.send_rounded, size: 16),
              label: const Text(
                'Kirim Pengajuan',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CartItemCard extends StatelessWidget {
  final CartItem item;
  final bool isRentalScheme;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final VoidCallback onRemove;

  const _CartItemCard({
    required this.item,
    required this.isRentalScheme,
    required this.onDecrement,
    required this.onIncrement,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final unit = item.unit;
    final unitRateText = isRentalScheme
        ? 'Tarif Unit: ${TeraFormatter.rupiah(unit.monthlyPrice)}/bln'
        : 'Harga Beli: ${TeraFormatter.rupiah(unit.buyPrice)}/unit';
    final subtotal = isRentalScheme ? item.monthlySubtotal : item.buySubtotal;

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.softShadow,
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Anti-crop thumbnail
              Container(
                width: 54,
                height: 54,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: AppColors.border),
                ),
                child: UnitStudioArtwork(unit: unit, size: 42),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            unit.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        InkWell(
                          onTap: onRemove,
                          borderRadius: BorderRadius.circular(8),
                          child: const Padding(
                            padding: EdgeInsets.all(2),
                            child: Icon(
                              Icons.delete_outline_rounded,
                              size: 18,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.scaffoldBg,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Text(
                            unit.sku,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        Text(
                          '• Stok: ${unit.stock}',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: unit.isLowStock
                                ? AppColors.amberDark
                                : AppColors.greenDark,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: AppColors.divider),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      unitRateText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      TeraFormatter.rupiah(subtotal),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryBlue,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              // Qty Stepper
              Container(
                decoration: BoxDecoration(
                  color: AppColors.scaffoldBg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      onTap: onDecrement,
                      borderRadius: BorderRadius.circular(9),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        child: Icon(
                          Icons.remove_rounded,
                          size: 16,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        '${item.quantity}',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: onIncrement,
                      borderRadius: BorderRadius.circular(9),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        child: Icon(
                          Icons.add_rounded,
                          size: 16,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SchemeToggleCard extends StatelessWidget {
  final TransactionScheme scheme;
  final bool selected;
  final VoidCallback onTap;

  const _SchemeToggleCard({
    required this.scheme,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryBlueSoft : AppColors.scaffoldBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.primaryBlue : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    scheme.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: selected
                          ? AppColors.primaryBlue
                          : AppColors.textPrimary,
                    ),
                  ),
                ),
                Icon(
                  selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  size: 17,
                  color: selected ? AppColors.primaryBlue : AppColors.textMuted,
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              scheme.subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
                color: selected
                    ? AppColors.primaryBlueDark
                    : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

