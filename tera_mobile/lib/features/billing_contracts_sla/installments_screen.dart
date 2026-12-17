import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../constants/app_colors.dart';
import '../../core/api/api_models.dart';
import '../../core/api/tera_repository.dart';
import '../../core/router/app_router.dart';
import '../../core/state/company_store.dart';
import '../../core/state/toast_store.dart';
import '../../core/theme/tera_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../shared/components/status_pill.dart';
import '../../shared/components/swipe_summary_card.dart';
import '../../shared/widgets/root_top_app_bar.dart';
import '../../widgets/tera_brand_header.dart';
import 'payment_confirm_sheet.dart';

/// Module 4 — Screen 11: Angsuran & Tagihan (`/installments`)
/// Unified Beranda header + swipeable KPI summary card + icon-rich clean cards,
/// strictly locked to original TERA colors & B2B business rules.
class InstallmentsScreen extends StatefulWidget {
  const InstallmentsScreen({
    super.key,
    this.initialStatus,
    this.initialPayInvoiceId,
  });

  final String? initialStatus;
  final int? initialPayInvoiceId;

  @override
  State<InstallmentsScreen> createState() => _InstallmentsScreenState();
}

class _InstallmentsScreenState extends State<InstallmentsScreen> {
  final TextEditingController _searchController = TextEditingController();

  String _selectedFilter = 'all'; // 'all' | 'unpaid' | 'verify' | 'paid'
  List<PembayaranInvoiceDto> _allInvoices = const <PembayaranInvoiceDto>[];
  bool _isLoading = true;

  int? _loadedCompanyId;
  int _loadedContextVersion = -1;
  int? _handledPayInvoiceId;

  @override
  void initState() {
    super.initState();
    _applyInitialStatus(widget.initialStatus);
  }

  @override
  void didUpdateWidget(covariant InstallmentsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialStatus != oldWidget.initialStatus &&
        widget.initialStatus != null) {
      setState(() => _applyInitialStatus(widget.initialStatus));
    }
    if (widget.initialPayInvoiceId != null &&
        widget.initialPayInvoiceId != _handledPayInvoiceId) {
      _maybeOpenPaySheet(_allInvoices);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final companyStore = context.watch<CompanyStore>();
    final companyId = companyStore.activePelanggan?.idPelanggan ?? 101;
    final version = companyStore.contextVersion;

    if (_loadedCompanyId != companyId || _loadedContextVersion != version) {
      _loadedCompanyId = companyId;
      _loadedContextVersion = version;
      _loadInvoices(companyId);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _applyInitialStatus(String? raw) {
    _selectedFilter = switch (raw?.toLowerCase().trim()) {
      'unpaid' || 'belum_lunas' => 'unpaid',
      'verify' || 'verifikasi' => 'verify',
      'paid' || 'lunas' => 'paid',
      _ => 'all',
    };
  }

  Future<void> _loadInvoices(int companyId) async {
    setState(() => _isLoading = true);
    final repo = context.read<TeraRepository>();
    try {
      final data = await repo.getInstallments(companyId);
      if (!mounted) return;
      setState(() {
        _allInvoices = data;
        _isLoading = false;
      });
      _maybeOpenPaySheet(data);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  void _maybeOpenPaySheet(List<PembayaranInvoiceDto> invoices) {
    final targetId = widget.initialPayInvoiceId;
    if (targetId == null || _handledPayInvoiceId == targetId) return;
    final match = invoices
        .where(
          (inv) =>
              inv.idInvoice == targetId &&
              inv.status == InvoiceStatus.belumLunas,
        )
        .firstOrNull;
    if (match == null) return;

    _handledPayInvoiceId = targetId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _openPaymentSheet(match);
    });
  }

  Future<void> _openPaymentSheet(PembayaranInvoiceDto invoice) async {
    final submitted = await showPaymentConfirmSheet(context, invoice: invoice);
    if (submitted == true && mounted) {
      final companyId =
          context.read<CompanyStore>().activePelanggan?.idPelanggan ?? 101;
      await _loadInvoices(companyId);
    }
  }

  Future<void> _copyBankAccount(BankAccountDto account) async {
    await Clipboard.setData(ClipboardData(text: account.accountNumber));
    if (!mounted) return;
    ToastStore.showSuccess(context, 'Rekening ${account.bankCode} disalin.');
  }

  List<PembayaranInvoiceDto> get _filteredInvoices {
    Iterable<PembayaranInvoiceDto> list = _allInvoices;
    switch (_selectedFilter) {
      case 'unpaid':
        list = list.where((i) => i.status == InvoiceStatus.belumLunas);
      case 'verify':
        list = list.where((i) => i.status == InvoiceStatus.verifikasi);
      case 'paid':
        list = list.where((i) => i.status == InvoiceStatus.lunas);
      default:
        break;
    }

    final q = _searchController.text.trim().toLowerCase();
    if (q.isNotEmpty) {
      list = list.where(
        (i) =>
            i.nomorInvoice.toLowerCase().contains(q) ||
            i.nomorKontrak.toLowerCase().contains(q) ||
            i.periodeLabel.toLowerCase().contains(q),
      );
    }
    return list.toList();
  }

  @override
  Widget build(BuildContext context) {
    final companyStore = context.watch<CompanyStore>();
    final bankAccounts = context.read<TeraRepository>().getOfficialBankAccounts();

    final totalTagihan = _allInvoices.fold<int>(
      0,
      (sum, i) => sum + i.totalKewajiban,
    );
    final paidInvoices = _allInvoices
        .where((i) => i.status == InvoiceStatus.lunas)
        .toList();
    final sudahDibayar = paidInvoices.fold<int>(
      0,
      (sum, i) => sum + i.totalKewajiban,
    );
    final unpaidInvoices = _allInvoices
        .where((i) => i.status == InvoiceStatus.belumLunas)
        .toList();
    final sisaTagihan = unpaidInvoices.fold<int>(
      0,
      (sum, i) => sum + i.totalKewajiban,
    );
    final now = DateTime.now();
    final dueSoonCount = unpaidInvoices.where((i) {
      final days = i.jatuhTempo.difference(now).inDays;
      return days <= 7;
    }).length;

    final showOfficialBanks =
        companyStore.isProfileComplete && unpaidInvoices.isNotEmpty;
    final filtered = _filteredInvoices;

    return Scaffold(
      backgroundColor: TeraBrandHeader.headerColor,
      body: Column(
        children: <Widget>[
          // Sticky solid-blue unified top header with status-bar span
          const RootTopAppBar(),
          Expanded(
            child: TeraCurvedContentSheet(
              backgroundColor: AppColors.scaffoldBg,
              child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 680;
            final horizontalPadding = isWide ? 24.0 : 16.0;

            return RefreshIndicator(
              color: TeraColors.actionBlue,
              onRefresh: () => _loadInvoices(
                companyStore.activePelanggan?.idPelanggan ?? 101,
              ),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  16,
                  horizontalPadding,
                  104,
                ),
              children: <Widget>[
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 780),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        // 1. Swipeable 4-KPI Summary Card (direct swiper + dot indicator, no 4 small boxes)
                        SwipeSummaryCard(
                          headerTitle: 'Ringkasan Angsuran',
                          headerIcon: Icons.receipt_long_rounded,
                          showTabRow: false,
                          items: <SwipeSummaryItem>[
                            SwipeSummaryItem(
                              tabLabel: 'Tagihan',
                              title: 'Total Tagihan',
                              value: CurrencyFormatter.format(totalTagihan),
                              subtitle: '${_allInvoices.length} faktur aktif',
                              subtitleIcon: Icons.receipt_outlined,
                              badgeText: '${_allInvoices.length} Faktur',
                              dotColor: const Color(0xFF93C5FD),
                              icon: Icons.receipt_long_rounded,
                              actionText: 'Semua',
                              onTap: () =>
                                  setState(() => _selectedFilter = 'all'),
                            ),
                            SwipeSummaryItem(
                              tabLabel: 'Lunas',
                              title: 'Sudah Dibayar',
                              value: CurrencyFormatter.format(sudahDibayar),
                              subtitle: '${paidInvoices.length} faktur terbayar',
                              subtitleIcon: Icons.check_circle_outline_rounded,
                              badgeText: 'Lunas',
                              dotColor: const Color(0xFF34D399),
                              icon: Icons.check_circle_outline_rounded,
                              actionText: 'Lihat Lunas',
                              onTap: () =>
                                  setState(() => _selectedFilter = 'paid'),
                            ),
                            SwipeSummaryItem(
                              tabLabel: 'Sisa',
                              title: 'Sisa Tagihan',
                              value: CurrencyFormatter.format(sisaTagihan),
                              subtitle:
                                  '${unpaidInvoices.length} faktur belum lunas',
                              subtitleIcon:
                                  Icons.account_balance_wallet_outlined,
                              badgeText: unpaidInvoices.isNotEmpty
                                  ? '${unpaidInvoices.length} Aktif'
                                  : 'Lunas',
                              dotColor: const Color(0xFFFBBF24),
                              icon: Icons.account_balance_wallet_outlined,
                              actionText: 'Belum Lunas',
                              onTap: () =>
                                  setState(() => _selectedFilter = 'unpaid'),
                            ),
                            SwipeSummaryItem(
                              tabLabel: 'Tempo',
                              title: 'Jatuh Tempo H-7',
                              value: '$dueSoonCount Faktur',
                              subtitle: dueSoonCount > 0
                                  ? 'Perlu segera konfirmasi bayar'
                                  : 'Tidak ada tagihan mendesak',
                              subtitleIcon: Icons.event_rounded,
                              badgeText: dueSoonCount > 0 ? 'Segera' : 'Aman',
                              dotColor: dueSoonCount > 0
                                  ? const Color(0xFFFCA5A5)
                                  : const Color(0xFF34D399),
                              icon: Icons.event_rounded,
                              actionText: 'Cek Tempo',
                              onTap: () =>
                                  setState(() => _selectedFilter = 'unpaid'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // 2. Compact Official Bank Strip (Golden Rule #2 Gate)
                        if (showOfficialBanks) ...<Widget>[
                          _OfficialBankStripCard(
                            accounts: bankAccounts,
                            onCopy: _copyBankAccount,
                          ),
                          const SizedBox(height: 16),
                        ] else if (!companyStore.isProfileComplete) ...<Widget>[
                          _LockedBankNoticeRow(
                            completedCount: companyStore.completedFieldCount,
                            onCompleteTap: () => Navigator.of(
                              context,
                            ).pushNamed(AppRoutes.profilePath(from: 'dashboard')),
                          ),
                          const SizedBox(height: 16),
                        ],

                        // 3. Pill Search Bar
                        Container(
                          height: 46,
                          decoration: BoxDecoration(
                            color: TeraColors.cardSurface,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: TeraColors.cardBorder),
                            boxShadow: TeraShadows.card,
                          ),
                          child: TextField(
                            controller: _searchController,
                            onChanged: (_) => setState(() {}),
                            style: const TextStyle(
                              fontSize: TeraFontSize.subtitle,
                              color: TeraColors.textPrimary,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Cari no. invoice / kontrak...',
                              hintStyle: const TextStyle(
                                fontSize: TeraFontSize.description,
                                color: TeraColors.textMuted,
                              ),
                              filled: false,
                              prefixIcon: const Padding(
                                padding: EdgeInsets.only(left: 14, right: 8),
                                child: Icon(
                                  Icons.search_rounded,
                                  size: 20,
                                  color: TeraColors.textMuted,
                                ),
                              ),
                              prefixIconConstraints: const BoxConstraints(
                                minWidth: 40,
                                minHeight: 40,
                              ),
                              suffixIcon: _searchController.text.isNotEmpty
                                  ? IconButton(
                                      onPressed: () {
                                        _searchController.clear();
                                        setState(() {});
                                      },
                                      tooltip: 'Hapus pencarian',
                                      icon: const Icon(
                                        Icons.close_rounded,
                                        size: 18,
                                        color: TeraColors.textMuted,
                                      ),
                                    )
                                  : null,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 13,
                                horizontal: 4,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // 4. Icon-Enhanced Single-Row Filter Pills
                        SizedBox(
                          height: 38,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            children: <Widget>[
                              for (final (key, label, icon) in const <(
                                String,
                                String,
                                IconData,
                              )>[
                                ('all', 'Semua', Icons.apps_rounded),
                                (
                                  'unpaid',
                                  'Belum Lunas',
                                  Icons.pending_actions_rounded,
                                ),
                                (
                                  'verify',
                                  'Verifikasi',
                                  Icons.hourglass_top_rounded,
                                ),
                                (
                                  'paid',
                                  'Lunas',
                                  Icons.check_circle_outline_rounded,
                                ),
                              ]) ...<Widget>[
                                _IconFilterPill(
                                  label: label,
                                  icon: icon,
                                  selected: _selectedFilter == key,
                                  onTap: () =>
                                      setState(() => _selectedFilter = key),
                                ),
                                const SizedBox(width: 8),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // 5. Visual Icon-Rich 3-Row Invoice Cards
                        if (_isLoading)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 40),
                            child: Center(
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                              ),
                            ),
                          )
                        else if (filtered.isEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 26,
                            ),
                            decoration: BoxDecoration(
                              color: TeraColors.cardSurface,
                              borderRadius: TeraRadius.cardBorder,
                              border: Border.all(color: TeraColors.cardBorder),
                              boxShadow: TeraShadows.card,
                            ),
                            child: Column(
                              children: const <Widget>[
                                Icon(
                                  Icons.receipt_long_outlined,
                                  size: 34,
                                  color: TeraColors.textMuted,
                                ),
                                SizedBox(height: 8),
                                Text(
                                  'Tidak ada tagihan',
                                  style: TextStyle(
                                    fontSize: TeraFontSize.subtitle,
                                    fontWeight: FontWeight.w700,
                                    color: TeraColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          Column(
                            children: <Widget>[
                              for (var i = 0; i < filtered.length; i++) ...<Widget>[
                                _InvoiceCard(
                                  invoice: filtered[i],
                                  onPayTap: () =>
                                      _openPaymentSheet(filtered[i]),
                                  onContractTap: () => Navigator.of(context)
                                      .pushNamed(
                                        AppRoutes.contractDetailPath(
                                          filtered[i].idRequest,
                                        ),
                                      ),
                                  onReceiptTap: () => ToastStore.showInfo(
                                    context,
                                    'Kwitansi ${filtered[i].nomorInvoice} diunduh.',
                                  ),
                                ),
                                if (i < filtered.length - 1)
                                  const SizedBox(height: 12),
                              ],
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ],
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
}

class _IconFilterPill extends StatelessWidget {
  const _IconFilterPill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: selected ? TeraColors.actionBlue : TeraColors.cardSurface,
        borderRadius: TeraRadius.pillBorder,
        border: Border.all(
          color: selected ? TeraColors.actionBlue : TeraColors.cardBorder,
        ),
        boxShadow: selected ? null : TeraShadows.soft,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: TeraRadius.pillBorder,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: TeraRadius.pillBorder,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  icon,
                  size: 14,
                  color: selected ? Colors.white : TeraColors.actionBlue,
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: TeraFontSize.description,
                    fontWeight: FontWeight.w600,
                    color: selected ? Colors.white : TeraColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LockedBankNoticeRow extends StatelessWidget {
  const _LockedBankNoticeRow({
    required this.completedCount,
    required this.onCompleteTap,
  });

  final int completedCount;
  final VoidCallback onCompleteTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: TeraColors.warningSoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: <Widget>[
          const Icon(
            Icons.lock_outline_rounded,
            size: 18,
            color: TeraColors.warningDark,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Rekening terkunci • Profil B2B $completedCount/4',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: TeraFontSize.description,
                fontWeight: FontWeight.w600,
                color: TeraColors.warningDark,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.08),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: TextButton(
              onPressed: onCompleteTap,
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 32),
                padding: const EdgeInsets.symmetric(horizontal: 11),
                backgroundColor: Colors.white,
                foregroundColor: TeraColors.actionBlue,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'Lengkapi',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OfficialBankStripCard extends StatelessWidget {
  const _OfficialBankStripCard({
    required this.accounts,
    required this.onCopy,
  });

  final List<BankAccountDto> accounts;
  final ValueChanged<BankAccountDto> onCopy;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: TeraColors.cardSurface,
        borderRadius: TeraRadius.cardBorder,
        border: Border.all(color: TeraColors.cardBorder),
        boxShadow: TeraShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            child: Row(
              children: <Widget>[
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: TeraColors.infoSoft,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Icon(
                    Icons.account_balance_rounded,
                    size: 16,
                    color: TeraColors.actionBlue,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Rekening Resmi TERA',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: TeraFontSize.subtitle,
                      fontWeight: FontWeight.w700,
                      color: TeraColors.primaryNavy,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const StatusPill(
                  label: 'Verified',
                  icon: Icons.verified_outlined,
                  variant: StatusPillVariant.success,
                  compact: true,
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth >= 460 && accounts.length == 2) {
                return IntrinsicHeight(
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: _BankAccountTile(
                          account: accounts[0],
                          onTap: () => onCopy(accounts[0]),
                        ),
                      ),
                      const VerticalDivider(width: 1),
                      Expanded(
                        child: _BankAccountTile(
                          account: accounts[1],
                          onTap: () => onCopy(accounts[1]),
                        ),
                      ),
                    ],
                  ),
                );
              }
              return Column(
                children: <Widget>[
                  for (var i = 0; i < accounts.length; i++) ...<Widget>[
                    _BankAccountTile(
                      account: accounts[i],
                      onTap: () => onCopy(accounts[i]),
                    ),
                    if (i < accounts.length - 1)
                      const Divider(height: 1, indent: 14, endIndent: 14),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _BankAccountTile extends StatelessWidget {
  const _BankAccountTile({required this.account, required this.onTap});

  final BankAccountDto account;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: <Widget>[
            StatusPill(
              label: account.bankCode,
              icon: Icons.account_balance_outlined,
              variant: StatusPillVariant.info,
              compact: true,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                account.accountNumber,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TeraTextStyles.code(
                  fontSize: TeraFontSize.subtitle,
                  fontWeight: FontWeight.w700,
                  color: TeraColors.primaryNavy,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: const Color(0xFFE2E8F0)),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: const Color(0xFF0F172A).withValues(alpha: 0.08),
                    blurRadius: 8,
                    offset: const Offset(0, 2.5),
                  ),
                ],
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    Icons.copy_rounded,
                    size: 13,
                    color: TeraColors.actionBlue,
                  ),
                  SizedBox(width: 4),
                  Text(
                    'Salin',
                    style: TextStyle(
                      fontSize: TeraFontSize.description,
                      fontWeight: FontWeight.w700,
                      color: TeraColors.actionBlue,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Visual icon-rich 3-row Invoice Card:
/// Row 1: Invoice icon tile + Nomor invoice & `#termin` + Status Pill
/// Row 2: Bold tabular Rupiah + strikethrough + SLA tag icon pill
/// Row 3: Calendar icon due-date strip + Icon action button (`Bayar` / `Kwitansi`)
class _InvoiceCard extends StatelessWidget {
  const _InvoiceCard({
    required this.invoice,
    required this.onPayTap,
    required this.onContractTap,
    required this.onReceiptTap,
  });

  final PembayaranInvoiceDto invoice;
  final VoidCallback onPayTap;
  final VoidCallback onContractTap;
  final VoidCallback onReceiptTap;

  @override
  Widget build(BuildContext context) {
    final countdown = DateFormatter.formatDueCountdown(invoice.jatuhTempo);
    final isUnpaid = invoice.status == InvoiceStatus.belumLunas;
    final statusIconBg = switch (invoice.status) {
      InvoiceStatus.belumLunas => TeraColors.dangerSoft,
      InvoiceStatus.verifikasi => TeraColors.warningSoft,
      InvoiceStatus.lunas => TeraColors.successSoft,
    };
    final statusIconColor = switch (invoice.status) {
      InvoiceStatus.belumLunas => TeraColors.danger,
      InvoiceStatus.verifikasi => TeraColors.warningDark,
      InvoiceStatus.lunas => TeraColors.successDark,
    };

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: TeraColors.cardSurface,
        borderRadius: TeraRadius.cardBorder,
        border: Border.all(color: TeraColors.cardBorder),
        boxShadow: TeraShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // Row 1: Visual Invoice Icon + Number + Termin + Status Pill
          InkWell(
            onTap: onContractTap,
            borderRadius: BorderRadius.circular(10),
            child: Row(
              children: <Widget>[
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: statusIconBg,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    Icons.receipt_long_rounded,
                    size: 19,
                    color: statusIconColor,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        invoice.nomorInvoice,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TeraTextStyles.code(
                          fontSize: TeraFontSize.subtitle,
                          fontWeight: FontWeight.w700,
                          color: TeraColors.primaryNavy,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        'Termin #${invoice.terminKe} • ${invoice.periodeLabel}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: TeraFontSize.description,
                          color: TeraColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                StatusPill.fromInvoiceStatus(invoice.status),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Row 2: Bold Tabular Rupiah + Strikethrough & SLA Deduction Tag Icon
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text(
                CurrencyFormatter.format(invoice.totalKewajiban),
                style: TeraTextStyles.currency(
                  fontSize: TeraFontSize.title,
                  fontWeight: FontWeight.w800,
                  color: TeraColors.primaryNavy,
                ),
              ),
              if (invoice.hasSlaDeduction) ...<Widget>[
                Text(
                  CurrencyFormatter.format(invoice.nominalTagihan),
                  style: TeraTextStyles.currency(
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: TeraColors.textMuted,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
                StatusPill(
                  label:
                      'SLA -${invoice.potonganSlaPersen.toStringAsFixed(0)}%',
                  icon: Icons.local_offer_outlined,
                  variant: StatusPillVariant.info,
                  compact: true,
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),

          // Row 3: Due Date with Calendar Icon + Icon Action Button
          Row(
            children: <Widget>[
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: TeraColors.subtleSurface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: TeraColors.border),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.calendar_today_outlined,
                        size: 14,
                        color: isUnpaid
                            ? TeraColors.warningDark
                            : TeraColors.textMuted,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '${DateFormatter.formatShort(invoice.jatuhTempo)} • $countdown',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: TeraFontSize.description,
                            fontWeight: FontWeight.w600,
                            color: isUnpaid
                                ? TeraColors.warningDark
                                : TeraColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              if (isUnpaid)
                SizedBox(
                  height: 38,
                  child: ElevatedButton.icon(
                    onPressed: onPayTap,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 38),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                    icon: const Icon(Icons.payments_outlined, size: 16),
                    label: const Text(
                      'Bayar',
                      style: TextStyle(fontSize: TeraFontSize.description),
                    ),
                  ),
                )
              else if (invoice.status == InvoiceStatus.verifikasi)
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 150),
                  child: StatusPill(
                    label:
                        invoice.detailPembayaran?.kodeTransfer ?? 'Verifikasi',
                    variant: StatusPillVariant.warning,
                    icon: Icons.hourglass_top_rounded,
                    compact: true,
                  ),
                )
              else
                Container(
                  height: 36,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: const Color(0xFF0F172A).withValues(alpha: 0.08),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: TextButton.icon(
                    onPressed: onReceiptTap,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      backgroundColor: Colors.white,
                      foregroundColor: TeraColors.actionBlue,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                    icon: const Icon(Icons.download_outlined, size: 15),
                    label: const Text(
                      'Kwitansi',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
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
