import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../constants/app_colors.dart';
import '../core/api/api_models.dart';
import '../core/api/tera_repository.dart';
import '../core/state/company_store.dart';
import '../core/state/tera_sync_service.dart';
import '../models/cart_models.dart';
import '../models/catalog_cart_state.dart';
import '../utils/currency_formatter.dart';
import '../widgets/catalog_device_illustrations.dart';
import '../widgets/flash_toast.dart';
import '../widgets/quick_add_unit_sheet.dart';
import '../widgets/submission_success_sheet.dart';
import '../widgets/tera_brand_header.dart';
import 'edit_company_screen.dart';

class CartScreen extends StatefulWidget {
  final VoidCallback onExploreCatalog;

  const CartScreen({super.key, required this.onExploreCatalog});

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
  bool _isSubmitting = false;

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

  static const Color _pageBg = AppColors.scaffoldBg;

  String get _activePaymentPlan => _scheme == TransactionScheme.kontrakSewa
      ? _rentalPaymentPlan
      : _buyPaymentPlan;

  @override
  void dispose() {
    _siteCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _confirmClearCart(CatalogCartState state) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Kosongkan Keranjang?',
          style: TextStyle(
            fontSize: AppFontSize.title,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Text(
          'Semua ${state.cartCount} model (${state.totalCartUnits} unit) akan dihapus dari daftar pengajuan.',
          style: const TextStyle(
            fontSize: AppFontSize.description,
            color: AppColors.textSecondary,
          ),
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
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Kosongkan'),
          ),
        ],
      ),
    );
  }

  void _showIncompleteB2bDialog(CatalogCartState state) {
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
                  fontSize: AppFontSize.title,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Pengajuan B2B membutuhkan kelengkapan profil akun: $missing. Silakan lengkapi di halaman Profil Akun & NPWP.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: AppFontSize.description,
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    TeraRepository? repo;
                    try {
                      repo = Provider.of<TeraRepository>(
                        context,
                        listen: false,
                      );
                    } catch (_) {
                      repo = null;
                    }
                    if (repo != null && repo.isLiveBackend) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const EditCompanyScreen(),
                        ),
                      );
                    } else {
                      showFlashToast(
                        context,
                        'Lengkapi data perusahaan pada menu Profil Akun (Modul 2).',
                        isSuccess: false,
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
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
        ),
      ),
    );
  }

  Future<void> _handleSubmitRequest(CatalogCartState state) async {
    if (_isSubmitting) return;
    if (state.cartItems.isEmpty) {
      showFlashToast(
        context,
        'Tambahkan minimal satu perangkat sebelum mengajukan.',
        isSuccess: false,
      );
      return;
    }

    if (!state.isProfileComplete) {
      _showIncompleteB2bDialog(state);
      return;
    }

    if (!(_formKey.currentState?.validate() ?? false)) {
      showFlashToast(
        context,
        'Lokasi site pemasangan wajib diisi.',
        isSuccess: false,
      );
      return;
    }

    TeraRepository? repo;
    try {
      repo = Provider.of<TeraRepository>(context, listen: false);
    } catch (_) {
      repo = null;
    }

    if (repo != null && repo.isLiveBackend) {
      setState(() => _isSubmitting = true);
      try {
        final companyId =
            context.read<CompanyStore>().activePelanggan?.idPelanggan ??
            state.activeRemotePelangganId ??
            0;
        if (companyId <= 0) {
          throw const ApiException(
            message: 'Data perusahaan belum ditemukan. Muat ulang profil Anda.',
            statusCode: 422,
          );
        }

        final createdContract = await repo.submitRentalRequest(
          idPelanggan: companyId,
          jenisTransaksi: _scheme == TransactionScheme.beliLepas
              ? 'beli'
              : 'sewa',
          durasiBulan: _durationMonths,
          skemaBayar: _activePaymentPlan,
          lokasiSite: _siteCtrl.text.trim(),
          catatanTeknis: _notesCtrl.text.trim(),
          items: state.toCartItemDtos(),
        );

        final record = state.recordRemoteSubmission(
          requestCode: createdContract.nomorKontrak,
          scheme: _scheme,
          durationMonths: _durationMonths,
          paymentPlan: _activePaymentPlan,
          siteLocation: _siteCtrl.text,
          technicalNotes: _notesCtrl.text,
        );

        if (mounted) {
          await TeraSyncService.refreshActiveCompany(context);
        }
        if (!mounted) return;
        setState(() => _isSubmitting = false);

        showFlashToast(
          context,
          'Pengajuan ${record.requestCode} berhasil tersimpan ke server TERA.',
        );
        SubmissionSuccessBottomSheet.show(
          context,
          record: record,
          onBackToCatalog: widget.onExploreCatalog,
        );
      } on ApiException catch (e) {
        if (!mounted) return;
        setState(() => _isSubmitting = false);
        showFlashToast(context, e.message, isSuccess: false);
      } catch (_) {
        if (!mounted) return;
        setState(() => _isSubmitting = false);
        showFlashToast(
          context,
          'Gagal mengirim pengajuan ke server Backend TERA. Coba lagi.',
          isSuccess: false,
        );
      }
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
      onBackToCatalog: widget.onExploreCatalog,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: CatalogCartState.instance,
      builder: (context, _) {
        final state = CatalogCartState.instance;
        final isRent = _scheme == TransactionScheme.kontrakSewa;
        final estimatedTotal = isRent
            ? state.cartMonthlySubtotal * _durationMonths
            : state.cartBuySubtotal;

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: Scaffold(
            backgroundColor: TeraBrandHeader.headerColor,
            body: Column(
              children: [
                // 1. Sticky solid blue header
                const TeraBrandHeader(),

                // 2. Curved rounded-top content sheet + pinned bottom checkout dock
                Expanded(
                  child: TeraCurvedContentSheet(
                    backgroundColor: _pageBg,
                    child: Column(
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            padding: EdgeInsets.fromLTRB(
                              16,
                              16,
                              16,
                              state.cartItems.isEmpty ? 104 : 24,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Header: tombol ← Kembali di KIRI, judul Keranjang Sewa RATA TENGAH, tombol hapus di kanan
                                ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minHeight: 38,
                                  ),
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 88,
                                        ),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.center,
                                          children: [
                                            const Text(
                                              'Keranjang Sewa',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                fontSize: AppFontSize.title,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: -0.3,
                                                color: AppColors.textPrimary,
                                              ),
                                            ),
                                            if (state.cartItems.isNotEmpty)
                                              Text(
                                                '${state.cartCount} model • ${state.totalCartUnits} unit siap diajukan',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                textAlign: TextAlign.center,
                                                style: const TextStyle(
                                                  fontSize:
                                                      AppFontSize.description,
                                                  color:
                                                      AppColors.textSecondary,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                      Align(
                                        alignment: Alignment.centerLeft,
                                        child: InkWell(
                                          onTap: widget.onExploreCatalog,
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 6.5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius:
                                                  BorderRadius.circular(20),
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
                                            child: const Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.arrow_back_rounded,
                                                  size: 14.5,
                                                  color: AppColors.primaryBlue,
                                                ),
                                                SizedBox(width: 3),
                                                Text(
                                                  'Kembali',
                                                  style: TextStyle(
                                                    fontSize:
                                                        AppFontSize.description,
                                                    fontWeight: FontWeight.bold,
                                                    color:
                                                        AppColors.primaryBlue,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      if (state.cartItems.isNotEmpty)
                                        Align(
                                          alignment: Alignment.centerRight,
                                          child: Tooltip(
                                            message: 'Kosongkan Keranjang',
                                            child: InkWell(
                                              onTap: () =>
                                                  _confirmClearCart(state),
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                              child: Container(
                                                width: 34,
                                                height: 34,
                                                decoration: BoxDecoration(
                                                  color: Colors.white,
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                  border: Border.all(
                                                    color: const Color(
                                                      0xFFE2E8F0,
                                                    ),
                                                  ),
                                                  boxShadow: [
                                                    BoxShadow(
                                                      color: const Color(
                                                        0xFF0F172A,
                                                      ).withValues(alpha: 0.08),
                                                      blurRadius: 10,
                                                      offset: const Offset(
                                                        0,
                                                        3,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                child: const Icon(
                                                  Icons.delete_sweep_outlined,
                                                  size: 19,
                                                  color: AppColors.redDanger,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),

                                if (state.cartItems.isEmpty)
                                  _buildEmptyCartCard()
                                else ...[
                                  // Kartu Item Keranjang Pure Putih (aksi -, qty, +, hapus SEJAJAR HORIZONTAL)
                                  ...state.cartItems.map(
                                    (item) => Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: 11,
                                      ),
                                      child: _HorizontalCartItemCard(
                                        item: item,
                                        isRentalScheme: isRent,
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
                                  const SizedBox(height: 4),

                                  // Banner B2B jika profil akun belum lengkap
                                  if (!state.isProfileComplete) ...[
                                    _buildIncompleteB2bBanner(state),
                                    const SizedBox(height: 12),
                                  ],

                                  // Card Skema & Detail Pengajuan B2B Pure Putih
                                  Form(
                                    key: _formKey,
                                    child: _buildB2bFormCard(state, isRent),
                                  ),
                                  const SizedBox(height: 12),

                                  // Accordion Preview Pesan WhatsApp Admin Pure Putih
                                  _buildWhatsappAccordion(state),
                                  const SizedBox(height: 8),
                                ],
                              ],
                            ),
                          ),
                        ),

                        // 3. Pinned Bottom Checkout Dock Pure Putih
                        if (state.cartItems.isNotEmpty)
                          _buildBottomCheckoutPanel(
                            state: state,
                            isRent: isRent,
                            estimatedTotal: estimatedTotal,
                          ),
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

  Widget _buildEmptyCartCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 34, 22, 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primaryBlueSoft,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.shopping_cart_outlined,
              size: 32,
              color: AppColors.primaryBlue,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Keranjang Sewa Masih Kosong',
            style: TextStyle(
              fontSize: AppFontSize.title,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Pilih perangkat Handy Talky, Radio Rig, Repeater, atau Antena dari katalog untuk menyusun pengajuan B2B.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: AppFontSize.description,
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0F172A).withValues(alpha: 0.08),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: TextButton(
                    onPressed: () => QuickAddUnitBottomSheet.show(context),
                    style: TextButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.primaryBlue,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      '+ Tambah Cepat',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: widget.onExploreCatalog,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Lihat Katalog',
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

  Widget _buildIncompleteB2bBanner(CatalogCartState state) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.amberSoft,
        borderRadius: BorderRadius.circular(16),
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
                    fontSize: AppFontSize.subtitle,
                    fontWeight: FontWeight.w800,
                    color: AppColors.amberDark,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Belum lengkap pada Profil Akun: ${state.missingProfileFields.join(", ")}.',
                  style: const TextStyle(
                    fontSize: AppFontSize.description,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildB2bFormCard(CatalogCartState state, bool isRent) {
    final company = state.activeCompany;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'Skema & Detail Pengajuan',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: AppFontSize.title,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withValues(alpha: 0.05),
                      blurRadius: 5,
                      offset: const Offset(0, 1.5),
                    ),
                  ],
                ),
                child: Text(
                  state.isProfileComplete ? 'B2B Verified' : 'Lengkapi Profil',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: state.isProfileComplete
                        ? AppColors.greenDark
                        : const Color(0xFFD97706),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: _SchemeCard(
                  scheme: TransactionScheme.kontrakSewa,
                  selected: _scheme == TransactionScheme.kontrakSewa,
                  onTap: () =>
                      setState(() => _scheme = TransactionScheme.kontrakSewa),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SchemeCard(
                  scheme: TransactionScheme.beliLepas,
                  selected: _scheme == TransactionScheme.beliLepas,
                  onTap: () =>
                      setState(() => _scheme = TransactionScheme.beliLepas),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          if (isRent)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _buildDropdown<int>(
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
                  child: _buildDropdown<String>(
                    label: 'Skema Bayar *',
                    value: _rentalPaymentPlan,
                    items: _rentalPaymentPlans
                        .map(
                          (p) => DropdownMenuItem<String>(
                            value: p,
                            child: Text(p, overflow: TextOverflow.ellipsis),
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
            _buildDropdown<String>(
              label: 'Skema Pembayaran Beli Lepas *',
              value: _buyPaymentPlan,
              items: _buyPaymentPlans
                  .map(
                    (p) => DropdownMenuItem<String>(value: p, child: Text(p)),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _buyPaymentPlan = v);
              },
            ),
          const SizedBox(height: 12),

          // Read-only Info Biaya Pemasangan Awal (OTC)
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.07),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.construction_rounded,
                  size: 16,
                  color: AppColors.primaryBlue,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Biaya Pemasangan Awal (OTC)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: AppFontSize.description,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3.5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0F172A).withValues(alpha: 0.07),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Text(
                    'Ditentukan Admin',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryBlue,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Perusahaan Mitra — READ-ONLY terdaftar otomatis dari Profil Akun (bukan dropdown!)
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Perusahaan Mitra',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: AppFontSize.subtitle,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              SizedBox(width: 8),
              Text(
                'Otomatis dari Profil Akun',
                style: TextStyle(
                  fontSize: AppFontSize.description,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.07),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0F172A).withValues(alpha: 0.07),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.apartment_rounded,
                    size: 18,
                    color: AppColors.primaryBlue,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        company.namaPerusahaan,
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
                        company.npwp.isNotEmpty
                            ? 'NPWP ${company.npwp}'
                            : 'NPWP belum dilengkapi di Profil Akun',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: AppFontSize.description,
                          color: company.npwp.isNotEmpty
                              ? AppColors.textSecondary
                              : AppColors.amberDark,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  company.isProfileComplete
                      ? Icons.verified_rounded
                      : Icons.info_outline_rounded,
                  size: 18,
                  color: company.isProfileComplete
                      ? AppColors.greenSuccess
                      : AppColors.amberWarning,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          const Text(
            'Lokasi Site Pemasangan *',
            style: TextStyle(
              fontSize: AppFontSize.subtitle,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.07),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: TextFormField(
              controller: _siteCtrl,
              onChanged: (_) => setState(() {}),
              validator: (val) => (val == null || val.trim().isEmpty)
                  ? 'Lokasi site pemasangan wajib diisi'
                  : null,
              style: const TextStyle(
                fontSize: AppFontSize.subtitle,
                color: AppColors.textPrimary,
              ),
              decoration: InputDecoration(
                hintText: 'Contoh: Site Tambang Morowali & Jakarta',
                hintStyle: const TextStyle(
                  fontSize: AppFontSize.description,
                  color: AppColors.textMuted,
                ),
                suffixIcon: const Icon(
                  Icons.location_on_outlined,
                  size: 19,
                  color: AppColors.textSecondary,
                ),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 11,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: AppColors.primaryBlue,
                    width: 1.2,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),

          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Catatan Teknis',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: AppFontSize.subtitle,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              SizedBox(width: 8),
              Text(
                'Opsional',
                style: TextStyle(
                  fontSize: AppFontSize.description,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.07),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: TextFormField(
              controller: _notesCtrl,
              onChanged: (_) => setState(() {}),
              maxLines: 2,
              style: const TextStyle(
                fontSize: AppFontSize.subtitle,
                color: AppColors.textPrimary,
              ),
              decoration: InputDecoration(
                hintText: 'Contoh: Frekuensi UHF 400-470MHz, kebutuhan antenna omni...',
                hintStyle: const TextStyle(
                  fontSize: AppFontSize.description,
                  color: AppColors.textMuted,
                ),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.all(12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: AppColors.primaryBlue,
                    width: 1.2,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDropdown<T>({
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
            fontSize: AppFontSize.subtitle,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0F172A).withValues(alpha: 0.07),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              value: value,
              isExpanded: true,
              dropdownColor: Colors.white,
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

  Widget _buildWhatsappAccordion(CatalogCartState state) {
    final preview = state.buildWhatsappPreview(
      scheme: _scheme,
      durationMonths: _durationMonths,
      paymentPlan: _activePaymentPlan,
      siteLocation: _siteCtrl.text,
      technicalNotes: _notesCtrl.text,
    );

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () =>
                setState(() => _waPreviewExpanded = !_waPreviewExpanded),
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlueSoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.chat_outlined,
                      size: 18,
                      color: AppColors.primaryBlue,
                    ),
                  ),
                  const SizedBox(width: 11),
                  const Expanded(
                    child: Text(
                      'Preview Pesan WhatsApp Admin',
                      style: TextStyle(
                        fontSize: AppFontSize.subtitle,
                        fontWeight: FontWeight.bold,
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
            const Divider(
              height: 1,
              thickness: 1,
              indent: 14,
              endIndent: 14,
              color: Color(0xFFD4DCE8),
            ),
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
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      preview,
                      style: const TextStyle(
                        fontSize: AppFontSize.description,
                        color: AppColors.textPrimary,
                        height: 1.48,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: preview));
                        showFlashToast(
                          context,
                          'Preview pesan WhatsApp disalin.',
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

  /// Panel Checkout Bawah ringkas & pure putih (otomatis clear di atas floating bottom nav).
  Widget _buildBottomCheckoutPanel({
    required CatalogCartState state,
    required bool isRent,
    required int estimatedTotal,
  }) {
    final bottomNavClearance = (MediaQuery.of(context).padding.bottom - 34.0)
        .clamp(0.0, double.infinity);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(16, 12, 16, 14 + bottomNavClearance),
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: AppColors.border)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  isRent ? 'Subtotal / Bulan' : 'Total Unit Beli Lepas',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                isRent
                    ? '${TeraFormatter.rupiah(state.cartMonthlySubtotal)}/bln'
                    : '${state.totalCartUnits} unit',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: AppColors.navyDark,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: _DashedDivider(),
          ),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isRent
                          ? 'Estimasi Total ($_durationMonths Bln)'
                          : 'Estimasi Beli Lepas',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: AppFontSize.description,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      TeraFormatter.rupiah(estimatedTotal),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: AppFontSize.title,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryBlue,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                height: 44,
                child: ElevatedButton.icon(
                  onPressed: _isSubmitting
                      ? null
                      : () => _handleSubmitRequest(state),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: _isSubmitting
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send_rounded, size: 16),
                  label: Text(
                    _isSubmitting ? 'Mengirim...' : 'Kirim Pengajuan',
                    style: const TextStyle(
                      fontSize: AppFontSize.subtitle,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Kartu Item Keranjang Pure Putih dengan baris aksi sejajar horizontal: [Subtotal] ... [- qty +] [Hapus].
class _HorizontalCartItemCard extends StatelessWidget {
  final CartItem item;
  final bool isRentalScheme;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onRemove;

  const _HorizontalCartItemCard({
    required this.item,
    required this.isRentalScheme,
    required this.onIncrement,
    required this.onDecrement,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final unit = item.unit;
    final subtotal = isRentalScheme ? item.monthlySubtotal : item.buySubtotal;
    final rateNote = isRentalScheme
        ? '${TeraFormatter.rupiah(unit.monthlyPrice)}/bln'
        : '${TeraFormatter.rupiah(unit.buyPrice)}/unit';

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        children: [
          // Baris atas: Foto produk + nama, SKU, stok, tarif
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 60,
                height: 60,
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: AppColors.border),
                ),
                child: UnitStudioArtwork(unit: unit, size: 48),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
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
                    const SizedBox(height: 4),
                    Text(
                      '${unit.shortCode} • Stok ${unit.stock} • $rateNote',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: AppFontSize.description,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: AppColors.divider),
          const SizedBox(height: 10),

          // Baris bawah SEJAJAR HORIZONTAL: Subtotal kiri | [- qty +] + [Hapus] kanan
          Row(
            children: [
              Expanded(
                child: Text(
                  TeraFormatter.rupiah(subtotal),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: AppFontSize.subtitle,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navyDark,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(width: 10),

              // Horizontal Stepper: [ -  qty  + ] (pure white, border tipis, subtle shadow)
              Container(
                height: 32,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withValues(alpha: 0.08),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      onTap: onDecrement,
                      borderRadius: const BorderRadius.horizontal(
                        left: Radius.circular(9),
                      ),
                      child: const SizedBox(
                        width: 30,
                        height: 32,
                        child: Icon(
                          Icons.remove_rounded,
                          size: 16,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Container(
                      constraints: const BoxConstraints(minWidth: 28),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        '${item.quantity}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navyDark,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: onIncrement,
                      borderRadius: const BorderRadius.horizontal(
                        right: Radius.circular(9),
                      ),
                      child: const SizedBox(
                        width: 30,
                        height: 32,
                        child: Icon(
                          Icons.add_rounded,
                          size: 16,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),

              // Tombol Hapus sejajar sama tinggi (32x32, pure white, border tipis, icon merah + shadow)
              InkWell(
                onTap: onRemove,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0F172A).withValues(alpha: 0.08),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.delete_outline_rounded,
                    size: 17,
                    color: AppColors.redDanger,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SchemeCard extends StatelessWidget {
  final TransactionScheme scheme;
  final bool selected;
  final VoidCallback onTap;

  const _SchemeCard({
    required this.scheme,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primaryBlue : const Color(0xFFE2E8F0),
            width: selected ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: selected
                  ? AppColors.primaryBlue.withValues(alpha: 0.14)
                  : const Color(0xFF0F172A).withValues(alpha: 0.07),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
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
                      fontSize: AppFontSize.subtitle,
                      fontWeight: FontWeight.bold,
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
                  size: 16,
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
                fontSize: AppFontSize.description,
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

class _DashedDivider extends StatelessWidget {
  const _DashedDivider();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const dashWidth = 5.0;
        const dashSpace = 4.0;
        final count = (constraints.maxWidth / (dashWidth + dashSpace)).floor();
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(
            count.clamp(1, 80),
            (_) => Container(
              width: dashWidth,
              height: 1.2,
              color: const Color(0xFFD4DCE8),
            ),
          ),
        );
      },
    );
  }
}
