import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_colors.dart';
import '../../core/api/api_models.dart';
import '../../core/api/tera_repository.dart';
import '../../core/router/app_router.dart';
import '../../core/state/company_store.dart';
import '../../core/state/toast_store.dart';
import '../../core/theme/tera_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../shared/components/bottom_sheet_frame.dart';
import '../../shared/components/status_pill.dart';
import '../../shared/components/swipe_summary_card.dart';
import '../../shared/overlays/help_sheet.dart';
import '../../shared/widgets/root_top_app_bar.dart';
import '../../widgets/tera_brand_header.dart';
import 'sla_claim_sheet.dart';

/// Module 4 — Screen 12: Riwayat & Layanan SLA (`/history`)
/// Unified Beranda header + swipeable KPI card + swipeable 4-level SLA card +
/// icon-rich compact contract & ticket cards, locked to original TERA colors.
class HistorySlaScreen extends StatefulWidget {
  const HistorySlaScreen({
    super.key,
    this.initialStatus,
    this.section,
    this.openSlaModal = false,
  });

  final String? initialStatus;
  final String? section;
  final bool openSlaModal;

  @override
  State<HistorySlaScreen> createState() => _HistorySlaScreenState();
}

class _HistorySlaScreenState extends State<HistorySlaScreen> {
  final GlobalKey _slaSectionKey = GlobalKey();
  final TextEditingController _ticketSearchController = TextEditingController();

  String _selectedFilter = 'all'; // all | aktif | pengajuan | selesai | dibatalkan
  String _selectedTicketFilter = 'all'; // all | terbuka | diproses | menunggu | selesai
  List<KontrakSewaDto> _contracts = const <KontrakSewaDto>[];
  List<SlaPolicyDto> _slaPolicies = const <SlaPolicyDto>[];
  List<SlaTicketDto> _slaTickets = const <SlaTicketDto>[];
  CompanyRatingDto? _companyRating;
  bool _isLoading = true;

  int? _loadedCompanyId;
  int _loadedContextVersion = -1;
  bool _handledSectionScroll = false;
  bool _handledAutoOpenSla = false;

  @override
  void initState() {
    super.initState();
    _applyInitialFilter(widget.initialStatus);
  }

  @override
  void dispose() {
    _ticketSearchController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant HistorySlaScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialStatus != oldWidget.initialStatus &&
        widget.initialStatus != null) {
      setState(() => _applyInitialFilter(widget.initialStatus));
    }
    if (widget.section == 'sla' && oldWidget.section != 'sla') {
      _handledSectionScroll = false;
      _maybeHandleDeepLinkActions();
    }
    if (widget.openSlaModal && !oldWidget.openSlaModal) {
      _handledAutoOpenSla = false;
      _maybeHandleDeepLinkActions();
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
      _loadData(companyId);
    }
  }

  void _applyInitialFilter(String? raw) {
    _selectedFilter = switch (raw?.toLowerCase().trim()) {
      'aktif' => 'aktif',
      'pengajuan' || 'penawaran' => 'pengajuan',
      'selesai' => 'selesai',
      'dibatalkan' => 'dibatalkan',
      _ => 'all',
    };
  }

  Future<void> _loadData(int companyId) async {
    setState(() => _isLoading = true);
    final repo = context.read<TeraRepository>();
    try {
      final contracts = await repo.getContracts(companyId);
      final policies = await repo.getSlaPolicies();
      final tickets = await repo.getSlaTickets(companyId);
      final companyRating = await repo.getCompanyPerformanceRating(companyId);

      if (!mounted) return;
      setState(() {
        _contracts = contracts;
        _slaPolicies = policies;
        _slaTickets = tickets;
        _companyRating = companyRating;
        _isLoading = false;
      });
      _maybeHandleDeepLinkActions();
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  void _maybeHandleDeepLinkActions() {
    if (widget.section == 'sla' && !_handledSectionScroll) {
      _handledSectionScroll = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final ctx = _slaSectionKey.currentContext;
        if (ctx != null) {
          Scrollable.ensureVisible(
            ctx,
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
          );
        }
      });
    }

    if (widget.openSlaModal && !_handledAutoOpenSla && !_isLoading) {
      _handledAutoOpenSla = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _openSlaClaimModal();
      });
    }
  }

  List<KontrakSewaDto> get _activeContracts =>
      _contracts.where((c) => c.canClaimSla).toList();

  List<KontrakSewaDto> get _filteredContracts {
    return switch (_selectedFilter) {
      'aktif' => _contracts
          .where((c) => c.status == ContractStatus.aktif)
          .toList(),
      'pengajuan' => _contracts
          .where(
            (c) =>
                c.status == ContractStatus.pengajuan ||
                c.status == ContractStatus.penawaran ||
                c.status == ContractStatus.kontrak ||
                c.status == ContractStatus.instalasi,
          )
          .toList(),
      'selesai' => _contracts
          .where((c) => c.status == ContractStatus.selesai)
          .toList(),
      'dibatalkan' => _contracts
          .where((c) => c.status == ContractStatus.dibatalkan)
          .toList(),
      _ => _contracts,
    };
  }

  List<SlaTicketDto> get _filteredSlaTickets {
    final query = _ticketSearchController.text.trim().toLowerCase();
    return _slaTickets.where((ticket) {
      final matchesStatus = switch (_selectedTicketFilter) {
        'terbuka' => ticket.status == SlaTicketStatus.terbuka,
        'diproses' => ticket.status == SlaTicketStatus.diproses,
        'menunggu' => ticket.status == SlaTicketStatus.menungguKonfirmasi,
        'selesai' => ticket.status == SlaTicketStatus.selesai,
        _ => true,
      };
      if (!matchesStatus) return false;
      if (query.isEmpty) return true;
      return ticket.kodeTicket.toLowerCase().contains(query) ||
          ticket.ringkasanKendala.toLowerCase().contains(query) ||
          ticket.namaUnit.toLowerCase().contains(query) ||
          ticket.kategoriGangguan.toLowerCase().contains(query) ||
          ticket.nomorKontrak.toLowerCase().contains(query);
    }).toList();
  }

  Future<void> _openCompanyRatingModal() async {
    final companyStore = context.read<CompanyStore>();
    final companyId = companyStore.activePelanggan?.idPelanggan ?? 101;
    final saved = await showDialog<CompanyRatingDto>(
      context: context,
      useRootNavigator: true,
      barrierColor: const Color(0x800F172A),
      builder: (_) => _CompanyRatingDialog(
        companyId: companyId,
        initialRating: _companyRating?.rating ?? 5,
        initialReview: _companyRating?.ulasan ?? '',
      ),
    );
    if (saved != null && mounted) {
      setState(() => _companyRating = saved);
    }
  }

  Future<void> _openSlaClaimModal({int? contractId}) async {
    final active = _activeContracts;
    if (active.isEmpty) {
      ToastStore.showInfo(
        context,
        'Klaim SLA hanya aktif untuk kontrak berstatus Aktif.',
      );
      return;
    }

    final created = await showSlaClaimSheet(
      context,
      activeContracts: active,
      initialContractId: contractId,
    );
    if (created == true && mounted) {
      final id =
          context.read<CompanyStore>().activePelanggan?.idPelanggan ?? 101;
      await _loadData(id);
    }
  }

  Future<void> _openRatingModal(SlaTicketDto ticket) async {
    final confirmed = await showSlaRatingDialog(context, ticket: ticket);
    if (confirmed == true && mounted) {
      final id =
          context.read<CompanyStore>().activePelanggan?.idPelanggan ?? 101;
      await _loadData(id);
    }
  }

  void _showSlaPolicyDetailSheet() {
    showTeraBottomSheet<void>(
      context: context,
      builder: (_) => _SlaPolicyDetailSheet(policies: _slaPolicies),
    );
  }

  List<SwipeSummaryItem> _buildSlaPolicySwipeItems() {
    return _slaPolicies.map((policy) {
      final (IconData icon, Color accent, Color softBg, Color dot) =
          switch (policy.prioritas) {
            SlaPriority.kritis => (
              Icons.warning_amber_rounded,
              TeraColors.danger,
              TeraColors.dangerSoft,
              const Color(0xFFFCA5A5),
            ),
            SlaPriority.tinggi => (
              Icons.bolt_rounded,
              TeraColors.warningDark,
              TeraColors.warningSoft,
              const Color(0xFFFDE68A),
            ),
            SlaPriority.normal => (
              Icons.verified_user_outlined,
              TeraColors.actionBlue,
              TeraColors.infoSoft,
              const Color(0xFF93C5FD),
            ),
            SlaPriority.rendah => (
              Icons.schedule_rounded,
              TeraColors.successDark,
              TeraColors.successSoft,
              const Color(0xFF86EFAC),
            ),
          };

      return SwipeSummaryItem(
        tabLabel: policy.prioritas.label,
        title: '${policy.prioritas.label} • Selesai ${policy.selesaiLabel}',
        value: 'Respon ${policy.responLabel}',
        subtitle: policy.judul,
        subtitleIcon: Icons.shield_outlined,
        badgeText: 'Potongan -${policy.penaltiPersen.toStringAsFixed(0)}%',
        badgeIcon: Icons.local_offer_outlined,
        dotColor: dot,
        icon: icon,
        tabAccentColor: accent,
        tabSoftBgColor: softBg,
        panelColor: policy.prioritas == SlaPriority.kritis
            ? TeraColors.primaryNavy
            : TeraColors.actionBlue,
        onTap: _showSlaPolicyDetailSheet,
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final companyStore = context.watch<CompanyStore>();

    final totalValue = _contracts.fold<int>(
      0,
      (sum, c) => sum + c.totalNilaiKontrakEfektif,
    );
    final activeUnits = _activeContracts.fold<int>(
      0,
      (sum, c) => sum + c.totalUnitQty,
    );
    final avgTenor = _contracts.isEmpty
        ? 0
        : (_contracts.fold<int>(0, (s, c) => s + c.durasiBulan) /
                  _contracts.length)
              .round();
    final avgSla = _contracts.isEmpty
        ? 100.0
        : _contracts.fold<double>(0, (s, c) => s + c.slaCompliancePersen) /
              _contracts.length;

    final filtered = _filteredContracts;
    final filteredTickets = _filteredSlaTickets;
    final hasActiveContract = _activeContracts.isNotEmpty;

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
              onRefresh: () => _loadData(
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
                          headerTitle: 'Ringkasan Riwayat',
                          headerIcon: Icons.history_rounded,
                          showTabRow: false,
                          items: <SwipeSummaryItem>[
                            SwipeSummaryItem(
                              tabLabel: 'Kontrak',
                              title: 'Total Kontrak',
                              value: '${_contracts.length} Kontrak',
                              subtitle:
                                  'Rata-rata SLA ${avgSla.toStringAsFixed(1)}%',
                              subtitleIcon: Icons.shield_outlined,
                              badgeText: '${_activeContracts.length} Aktif',
                              dotColor: const Color(0xFF34D399),
                              icon: Icons.description_outlined,
                              actionText: 'Semua',
                              onTap: () =>
                                  setState(() => _selectedFilter = 'all'),
                            ),
                            SwipeSummaryItem(
                              tabLabel: 'Nilai',
                              title: 'Total Nilai Kontrak',
                              value: CurrencyFormatter.format(totalValue),
                              subtitle: 'Akumulasi nilai efektif berjalan',
                              subtitleIcon: Icons.verified_outlined,
                              badgeText: 'Efektif',
                              dotColor: const Color(0xFF93C5FD),
                              icon: Icons.payments_outlined,
                              actionText: 'Aktif',
                              onTap: () =>
                                  setState(() => _selectedFilter = 'aktif'),
                            ),
                            SwipeSummaryItem(
                              tabLabel: 'Unit',
                              title: 'Unit Aktif Disewa',
                              value: '$activeUnits Unit',
                              subtitle: 'Perangkat beroperasi di site',
                              subtitleIcon: Icons.cell_tower_rounded,
                              badgeText: 'On-Site',
                              dotColor: const Color(0xFF34D399),
                              icon: Icons.router_rounded,
                              actionText: 'Kontrak Aktif',
                              onTap: () =>
                                  setState(() => _selectedFilter = 'aktif'),
                            ),
                            SwipeSummaryItem(
                              tabLabel: 'Tenor',
                              title: 'Rata-Rata Tenor',
                              value: '$avgTenor Bulan',
                              subtitle: 'Durasi sewa perangkat B2B',
                              subtitleIcon: Icons.calendar_month_outlined,
                              badgeText: 'Sewa B2B',
                              dotColor: const Color(0xFFFBBF24),
                              icon: Icons.schedule_rounded,
                              actionText: 'Semua',
                              onTap: () =>
                                  setState(() => _selectedFilter = 'all'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // 2. Icon-Enhanced Single-Row Filter Pills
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
                                ('aktif', 'Aktif', Icons.verified_rounded),
                                (
                                  'pengajuan',
                                  'Pengajuan',
                                  Icons.pending_outlined,
                                ),
                                ('selesai', 'Selesai', Icons.task_alt_rounded),
                                (
                                  'dibatalkan',
                                  'Dibatalkan',
                                  Icons.cancel_outlined,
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

                        // 3. Visual Icon-Rich Contract Cards
                        if (_isLoading)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 32),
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
                                  Icons.history_rounded,
                                  size: 34,
                                  color: TeraColors.textMuted,
                                ),
                                SizedBox(height: 8),
                                Text(
                                  'Belum ada kontrak',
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
                                _HistoryContractCard(
                                  contract: filtered[i],
                                  onDetailTap: () => Navigator.of(context)
                                      .pushNamed(
                                        AppRoutes.contractDetailPath(
                                          filtered[i].idRequest,
                                        ),
                                      ),
                                  onHelpTap: () =>
                                      showPusatBantuanSheet(context),
                                  onClaimSlaTap: filtered[i].canClaimSla
                                      ? () => _openSlaClaimModal(
                                          contractId: filtered[i].idRequest,
                                        )
                                      : null,
                                ),
                                if (i < filtered.length - 1)
                                  const SizedBox(height: 12),
                              ],
                            ],
                          ),
                        const SizedBox(height: 22),

                        // 4. Swipeable 4-Level Standar Jaminan SLA Card (same style as Beranda!)
                        Container(
                          key: _slaSectionKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              if (_slaPolicies.isNotEmpty) ...<Widget>[
                                SwipeSummaryCard(
                                  headerTitle: 'Standar Jaminan SLA',
                                  headerIcon: Icons.shield_outlined,
                                  headerActionLabel: 'Detail Aturan',
                                  onHeaderActionTap: _showSlaPolicyDetailSheet,
                                  showTabRow: false,
                                  items: _buildSlaPolicySwipeItems(),
                                ),
                                const SizedBox(height: 12),
                              ],

                              // Primary SLA Claim CTA (Golden Rule #4: Active contracts only)
                              SizedBox(
                                height: 46,
                                child: ElevatedButton.icon(
                                  onPressed: hasActiveContract
                                      ? _openSlaClaimModal
                                      : null,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: TeraColors.actionBlue,
                                    foregroundColor: Colors.white,
                                    disabledBackgroundColor:
                                        TeraColors.actionBlue,
                                    disabledForegroundColor: Colors.white,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.support_agent_rounded,
                                    size: 18,
                                  ),
                                  label: Text(
                                    hasActiveContract
                                        ? 'Laporkan Gangguan / Klaim SLA'
                                        : 'Klaim SLA • Butuh Kontrak Aktif',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),

                              // 4b. Evaluasi Kinerja PT (1-5 Star Rating Card)
                              _CompanyPerformanceCard(
                                rating: _companyRating,
                                onRateTap: _openCompanyRatingModal,
                              ),
                              const SizedBox(height: 20),

                              // 5. Daftar Tiket & Progres SLA Anda (Search + Status Filter + Compact List)
                              Row(
                                children: <Widget>[
                                  Container(
                                    width: 26,
                                    height: 26,
                                    decoration: BoxDecoration(
                                      color: TeraColors.infoSoft,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(
                                      Icons.confirmation_number_outlined,
                                      size: 15,
                                      color: TeraColors.actionBlue,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Expanded(
                                    child: Text(
                                      'Daftar Tiket & Progres SLA Anda',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: TeraFontSize.title,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.2,
                                        color: TeraColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  StatusPill(
                                    label: '${filteredTickets.length} Tiket',
                                    icon: Icons.support_agent_rounded,
                                    variant: StatusPillVariant.neutral,
                                    compact: true,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),

                              // Compact Ticket Search Field (matches Angsuran search style)
                              Container(
                                decoration: BoxDecoration(
                                  color: TeraColors.cardSurface,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: TeraColors.cardBorder,
                                  ),
                                  boxShadow: TeraShadows.soft,
                                ),
                                child: TextField(
                                  controller: _ticketSearchController,
                                  onChanged: (_) => setState(() {}),
                                  style: const TextStyle(
                                    fontSize: TeraFontSize.subtitle,
                                    color: TeraColors.textPrimary,
                                  ),
                                  decoration: InputDecoration(
                                    hintText:
                                        'Cari No. Tiket, kendala, unit...',
                                    hintStyle: const TextStyle(
                                      fontSize: TeraFontSize.description,
                                      color: TeraColors.textMuted,
                                    ),
                                    filled: false,
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 12,
                                    ),
                                    prefixIcon: const Icon(
                                      Icons.search_rounded,
                                      size: 19,
                                      color: TeraColors.textMuted,
                                    ),
                                    suffixIcon:
                                        _ticketSearchController.text.isNotEmpty
                                        ? IconButton(
                                            onPressed: () {
                                              _ticketSearchController.clear();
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
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),

                              // Compact Single-Row Status Filter Pills for SLA Tickets
                              SizedBox(
                                height: 36,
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
                                        'terbuka',
                                        'Terbuka',
                                        Icons.mark_email_unread_outlined,
                                      ),
                                      (
                                        'diproses',
                                        'Diproses',
                                        Icons.build_outlined,
                                      ),
                                      (
                                        'menunggu',
                                        'Menunggu',
                                        Icons.hourglass_top_rounded,
                                      ),
                                      (
                                        'selesai',
                                        'Selesai',
                                        Icons.task_alt_rounded,
                                      ),
                                    ]) ...<Widget>[
                                      _IconFilterPill(
                                        label: label,
                                        icon: icon,
                                        selected: _selectedTicketFilter == key,
                                        onTap: () => setState(
                                          () => _selectedTicketFilter = key,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),

                              if (_isLoading)
                                const SizedBox.shrink()
                              else if (filteredTickets.isEmpty)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 18,
                                  ),
                                  decoration: BoxDecoration(
                                    color: TeraColors.cardSurface,
                                    borderRadius: TeraRadius.cardBorder,
                                    border: Border.all(
                                      color: TeraColors.cardBorder,
                                    ),
                                    boxShadow: TeraShadows.card,
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: <Widget>[
                                      const Icon(
                                        Icons.verified_user_outlined,
                                        size: 18,
                                        color: TeraColors.success,
                                      ),
                                      const SizedBox(width: 8),
                                      Flexible(
                                        child: Text(
                                          _slaTickets.isEmpty
                                              ? 'Belum ada tiket gangguan SLA.'
                                              : 'Tidak ada tiket sesuai filter.',
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: TeraFontSize.description,
                                            color: TeraColors.textSecondary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              else
                                Column(
                                  children: <Widget>[
                                    for (
                                      var i = 0;
                                      i < filteredTickets.length;
                                      i++
                                    ) ...<Widget>[
                                      _CompactSlaTicketTile(
                                        ticket: filteredTickets[i],
                                        onRateTap:
                                            filteredTickets[i].status !=
                                                SlaTicketStatus.selesai
                                            ? () => _openRatingModal(
                                                filteredTickets[i],
                                              )
                                            : null,
                                      ),
                                      if (i < filteredTickets.length - 1)
                                        const SizedBox(height: 10),
                                    ],
                                  ],
                                ),
                            ],
                          ),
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
                    fontSize: 12,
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

class _HistoryContractCard extends StatelessWidget {
  const _HistoryContractCard({
    required this.contract,
    required this.onDetailTap,
    required this.onHelpTap,
    this.onClaimSlaTap,
  });

  final KontrakSewaDto contract;
  final VoidCallback onDetailTap;
  final VoidCallback onHelpTap;
  final VoidCallback? onClaimSlaTap;

  @override
  Widget build(BuildContext context) {
    final hasPenalty = contract.potonganSlaPersen > 0;
    final hasRepeater = contract.ringkasanPerangkat.toLowerCase().contains(
      'repeater',
    );
    final (Color iconBg, Color iconColor) = switch (contract.status) {
      ContractStatus.aktif || ContractStatus.selesai => (
        TeraColors.successSoft,
        TeraColors.successDark,
      ),
      ContractStatus.penawaran => (
        TeraColors.warningSoft,
        TeraColors.warningDark,
      ),
      ContractStatus.dibatalkan => (
        TeraColors.dangerSoft,
        TeraColors.danger,
      ),
      ContractStatus.pengajuan ||
      ContractStatus.kontrak ||
      ContractStatus.instalasi => (TeraColors.infoSoft, TeraColors.actionBlue),
    };

    return Container(
      decoration: BoxDecoration(
        color: TeraColors.cardSurface,
        borderRadius: TeraRadius.cardBorder,
        border: Border.all(color: TeraColors.cardBorder),
        boxShadow: TeraShadows.card,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: TeraRadius.cardBorder,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onDetailTap,
          borderRadius: TeraRadius.cardBorder,
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Row 1: Device Icon Tile + Bold Title & Contract Code + Status Pill
              // (mirrors Installments _InvoiceCard Row 1)
              Row(
                children: <Widget>[
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: iconBg,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      hasRepeater
                          ? Icons.router_rounded
                          : Icons.settings_input_antenna_rounded,
                      size: 19,
                      color: iconColor,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          contract.ringkasanPerangkat,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TeraTextStyles.cardTitle(),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          contract.nomorKontrak,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TeraTextStyles.code(
                            fontSize: TeraFontSize.description,
                            fontWeight: FontWeight.w600,
                            color: TeraColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusPill.fromContractStatus(contract.status),
                ],
              ),
              const SizedBox(height: 12),

              // Row 2: Bold Tabular Rupiah + Strikethrough + Compact SLA & Deduction Pills
              // (mirrors Installments _InvoiceCard Row 2)
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Text(
                    CurrencyFormatter.format(contract.totalNilaiKontrakEfektif),
                    style: TeraTextStyles.currency(
                      fontSize: TeraFontSize.title,
                      fontWeight: FontWeight.w800,
                      color: TeraColors.primaryNavy,
                    ),
                  ),
                  if (hasPenalty)
                    Text(
                      CurrencyFormatter.format(contract.totalNilaiKontrakDasar),
                      style: TeraTextStyles.currency(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: TeraColors.textMuted,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                  StatusPill(
                    label:
                        'SLA ${contract.slaCompliancePersen.toStringAsFixed(1)}%',
                    icon: Icons.shield_outlined,
                    variant: contract.slaCompliancePersen >= 98
                        ? StatusPillVariant.success
                        : StatusPillVariant.info,
                    compact: true,
                  ),
                  if (hasPenalty)
                    StatusPill(
                      label:
                          '-${contract.potonganSlaPersen.toStringAsFixed(0)}%',
                      icon: Icons.local_offer_outlined,
                      variant: StatusPillVariant.danger,
                      compact: true,
                    ),
                ],
              ),
              const SizedBox(height: 12),

              // Row 3: Clean Action Buttons (Detail Kontrak, SLA [active], Bantuan CS / WA)
              Row(
                children: <Widget>[
                  Expanded(
                    child: SizedBox(
                      height: 38,
                      child: ElevatedButton.icon(
                        onPressed: onDetailTap,
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(0, 38),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                        icon: const Icon(Icons.visibility_outlined, size: 15),
                        label: const Text(
                          'Detail Kontrak',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: TeraFontSize.description),
                        ),
                      ),
                    ),
                  ),
                  if (onClaimSlaTap != null) ...<Widget>[
                    const SizedBox(width: 8),
                    Container(
                      height: 38,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: const Color(0xFF0F172A).withValues(
                              alpha: 0.08,
                            ),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: TextButton.icon(
                        onPressed: onClaimSlaTap,
                        style: TextButton.styleFrom(
                          minimumSize: const Size(0, 38),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          foregroundColor: TeraColors.actionBlue,
                          backgroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                        icon: const Icon(Icons.shield_outlined, size: 15),
                        label: const Text(
                          'SLA',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(width: 8),
                  Semantics(
                    button: true,
                    label: 'Bantuan CS / WhatsApp',
                    child: Container(
                      height: 38,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: const Color(0xFF0F172A).withValues(
                              alpha: 0.08,
                            ),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: TextButton.icon(
                        onPressed: onHelpTap,
                        style: TextButton.styleFrom(
                          minimumSize: const Size(0, 38),
                          padding: const EdgeInsets.symmetric(horizontal: 11),
                          backgroundColor: Colors.white,
                          foregroundColor: TeraColors.actionBlue,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                        icon: const Icon(Icons.headset_mic_outlined, size: 15),
                        label: const Text(
                          'CS',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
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
    ),
  );
  }
}

/// Compact Evaluasi Kinerja PT card allowing clients to rate PT Utama Telekomindo (1-5 stars).
class _CompanyPerformanceCard extends StatelessWidget {
  const _CompanyPerformanceCard({
    required this.rating,
    required this.onRateTap,
  });

  final CompanyRatingDto? rating;
  final VoidCallback onRateTap;

  @override
  Widget build(BuildContext context) {
    final hasRating = rating != null;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: TeraColors.cardSurface,
        borderRadius: TeraRadius.cardBorder,
        border: Border.all(color: TeraColors.cardBorder),
        boxShadow: TeraShadows.card,
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.08),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: const Icon(
              Icons.star_rounded,
              size: 23,
              color: Color(0xFFF5B800),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const Flexible(
                      child: Text(
                        'Evaluasi Kinerja PT',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: TeraFontSize.subtitle,
                          fontWeight: FontWeight.w800,
                          color: TeraColors.primaryNavy,
                        ),
                      ),
                    ),
                    if (hasRating) ...<Widget>[
                      const SizedBox(width: 6),
                      StatusPill(
                        label: '${rating!.rating}/5',
                        icon: Icons.star_rounded,
                        variant: StatusPillVariant.warning,
                        compact: true,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  hasRating
                      ? (rating!.ulasan.isNotEmpty
                            ? rating!.ulasan
                            : 'Terima kasih atas penilaian layanan TERA.')
                      : 'Beri penilaian layanan PT Utama Telekomindo',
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
          Container(
            height: 36,
            decoration: BoxDecoration(
              color: TeraColors.actionBlue,
              borderRadius: BorderRadius.circular(10),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: TeraColors.actionBlue.withValues(alpha: 0.25),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: TextButton(
              onPressed: onRateTap,
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 36),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                foregroundColor: Colors.white,
                backgroundColor: TeraColors.actionBlue,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                hasRating ? 'Ubah Nilai' : 'Nilai Kinerja PT',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: TeraFontSize.description,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CompanyRatingDialog extends StatefulWidget {
  const _CompanyRatingDialog({
    required this.companyId,
    required this.initialRating,
    required this.initialReview,
  });

  final int companyId;
  final int initialRating;
  final String initialReview;

  @override
  State<_CompanyRatingDialog> createState() => _CompanyRatingDialogState();
}

class _CompanyRatingDialogState extends State<_CompanyRatingDialog> {
  late final TextEditingController _reviewController;
  late int _selectedRating;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _selectedRating = widget.initialRating.clamp(1, 5);
    _reviewController = TextEditingController(text: widget.initialReview);
  }

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }

  String get _ratingCaption => switch (_selectedRating) {
    1 => 'Sangat Kurang',
    2 => 'Kurang',
    3 => 'Cukup',
    4 => 'Memuaskan',
    _ => 'Sangat Memuaskan',
  };

  Future<void> _submit() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);

    final repo = context.read<TeraRepository>();
    final navigator = Navigator.of(context, rootNavigator: true);

    try {
      final saved = await repo.submitCompanyPerformanceRating(
        idPelanggan: widget.companyId,
        rating: _selectedRating,
        ulasan: _reviewController.text.trim(),
      );
      if (navigator.canPop()) {
        navigator.pop(saved);
      }
      if (navigator.mounted) {
        ToastStore.showSuccess(
          navigator.context,
          'Evaluasi kinerja PT Utama Telekomindo tersimpan (★ $_selectedRating/5).',
        );
      }
    } catch (_) {
      if (navigator.mounted) {
        ToastStore.showError(
          navigator.context,
          'Gagal menyimpan evaluasi kinerja.',
        );
      }
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20),
      backgroundColor: TeraColors.cardSurface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: TeraRadius.dialogBorder),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const Center(
              child: StatusPill(
                label: 'Evaluasi Layanan',
                icon: Icons.verified_outlined,
                variant: StatusPillVariant.info,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Nilai Kinerja PT',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: TeraFontSize.title,
                fontWeight: FontWeight.w800,
                color: TeraColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'PT Utama Telekomindo • Kualitas unit & respon teknisi SLA',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: TeraFontSize.description,
                color: TeraColors.textSecondary,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                for (var star = 1; star <= 5; star++)
                  Semantics(
                    button: true,
                    selected: star <= _selectedRating,
                    label: '$star bintang',
                    child: IconButton(
                      onPressed: _isSubmitting
                          ? null
                          : () => setState(() => _selectedRating = star),
                      constraints: const BoxConstraints(
                        minWidth: 42,
                        minHeight: 42,
                      ),
                      icon: Icon(
                        star <= _selectedRating
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        size: 30,
                        color: star <= _selectedRating
                            ? const Color(0xFFF5B800)
                            : TeraColors.handleGray,
                      ),
                    ),
                  ),
              ],
            ),
            Text(
              '$_selectedRating/5 • $_ratingCaption',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: TeraFontSize.subtitle,
                fontWeight: FontWeight.w700,
                color: TeraColors.primaryNavy,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _reviewController,
              enabled: !_isSubmitting,
              minLines: 2,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Tulis masukan atau apresiasi (opsional)...',
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton(
                    onPressed: _isSubmitting
                        ? null
                        : () => Navigator.of(context).pop(),
                    child: const Text('Batal'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : _submit,
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Kirim Penilaian'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Modal detail rules sheet opened via `Detail Aturan` (keeps main page super clean).
class _SlaPolicyDetailSheet extends StatelessWidget {
  const _SlaPolicyDetailSheet({required this.policies});

  final List<SlaPolicyDto> policies;

  @override
  Widget build(BuildContext context) {
    return BottomSheetFrame(
      title: 'Detail Aturan SLA',
      subtitle: 'Target respon, penyelesaian & potongan biaya sewa',
      titleIcon: Icons.shield_outlined,
      contentPadding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (var i = 0; i < policies.length; i++) ...<Widget>[
            _SlaPolicyRuleDetailItem(policy: policies[i]),
            if (i < policies.length - 1) const Divider(height: 20),
          ],
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: TeraColors.infoSoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(
                  Icons.swap_horiz_rounded,
                  size: 18,
                  color: TeraColors.actionBlue,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Garansi Tukar Unit 1×24 Jam berlaku aktif untuk kontrak sewa berjalan apabila perbaikan melewati estimasi.',
                    style: TextStyle(
                      fontSize: 12,
                      color: TeraColors.primaryNavy,
                      height: 1.4,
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
}

class _SlaPolicyRuleDetailItem extends StatelessWidget {
  const _SlaPolicyRuleDetailItem({required this.policy});

  final SlaPolicyDto policy;

  @override
  Widget build(BuildContext context) {
    final (StatusPillVariant variant, IconData icon) =
        switch (policy.prioritas) {
          SlaPriority.kritis => (
            StatusPillVariant.danger,
            Icons.warning_amber_rounded,
          ),
          SlaPriority.tinggi => (StatusPillVariant.warning, Icons.bolt_rounded),
          SlaPriority.normal => (
            StatusPillVariant.info,
            Icons.verified_user_outlined,
          ),
          SlaPriority.rendah => (
            StatusPillVariant.success,
            Icons.schedule_rounded,
          ),
        };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            StatusPill(
              label: policy.prioritas.label,
              icon: icon,
              variant: variant,
              compact: true,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Respon ${policy.responLabel} • Selesai ${policy.selesaiLabel}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: TeraFontSize.description,
                  fontWeight: FontWeight.w700,
                  color: TeraColors.textPrimary,
                ),
              ),
            ),
            Text(
              '-${policy.penaltiPersen.toStringAsFixed(0)}%',
              style: TeraTextStyles.code(
                fontSize: TeraFontSize.subtitle,
                fontWeight: FontWeight.w800,
                color: TeraColors.dangerDark,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          policy.judul,
          style: const TextStyle(
            fontSize: TeraFontSize.subtitle,
            fontWeight: FontWeight.w700,
            color: TeraColors.primaryNavy,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          policy.deskripsi,
          style: const TextStyle(
            fontSize: TeraFontSize.description,
            color: TeraColors.textSecondary,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}

/// Visual icon-rich compact SLA Ticket tile.
class _CompactSlaTicketTile extends StatelessWidget {
  const _CompactSlaTicketTile({required this.ticket, this.onRateTap});

  final SlaTicketDto ticket;
  final VoidCallback? onRateTap;

  @override
  Widget build(BuildContext context) {
    final isDone = ticket.status == SlaTicketStatus.selesai;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: TeraColors.cardSurface,
        borderRadius: TeraRadius.cardBorder,
        border: Border.all(color: TeraColors.cardBorder),
        boxShadow: TeraShadows.card,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: isDone ? TeraColors.successSoft : TeraColors.infoSoft,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              isDone
                  ? Icons.verified_user_outlined
                  : Icons.support_agent_rounded,
              size: 19,
              color: isDone ? TeraColors.successDark : TeraColors.actionBlue,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // Row 1: Ticket Code + Status Pill
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        ticket.kodeTicket,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TeraTextStyles.code(
                          fontSize: TeraFontSize.description,
                          fontWeight: FontWeight.w700,
                          color: TeraColors.primaryNavy,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusPill.fromSlaStatus(ticket.status),
                  ],
                ),
                const SizedBox(height: 5),

                // Row 2: 1-line Issue Summary
                Text(
                  ticket.ringkasanKendala,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TeraTextStyles.cardTitle(),
                ),
                const SizedBox(height: 8),

                // Row 3: Unit icon & name (left) + Stars or Rating CTA (right)
                Row(
                  children: <Widget>[
                    const Icon(
                      Icons.radio_outlined,
                      size: 13.5,
                      color: TeraColors.textMuted,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        '${ticket.jumlahUnit}× ${ticket.namaUnit}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: TeraFontSize.description,
                          color: TeraColors.textSecondary,
                        ),
                      ),
                    ),
                    if (ticket.buktiLampiranNama != null) ...<Widget>[
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.attach_file_rounded,
                        size: 14,
                        color: TeraColors.actionBlue,
                      ),
                    ],
                    const SizedBox(width: 8),
                    if (ticket.rating != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: TeraRadius.pillBorder,
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: const Color(0xFF0F172A).withValues(
                                alpha: 0.08,
                              ),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            const Icon(
                              Icons.star_rounded,
                              size: 15,
                              color: Color(0xFFF5B800),
                            ),
                            const SizedBox(width: 3),
                            Text(
                              '${ticket.rating}/5',
                              style: const TextStyle(
                                fontSize: TeraFontSize.description,
                                fontWeight: FontWeight.w700,
                                color: TeraColors.warningDark,
                              ),
                            ),
                          ],
                        ),
                      )
                    else if (onRateTap != null)
                      Container(
                        height: 32,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: const Color(0xFF0F172A).withValues(
                                alpha: 0.08,
                              ),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: TextButton.icon(
                          onPressed: onRateTap,
                          style: TextButton.styleFrom(
                            minimumSize: const Size(0, 32),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            foregroundColor: TeraColors.actionBlue,
                            backgroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          icon: const Icon(
                            Icons.star_outline_rounded,
                            size: 15,
                          ),
                          label: const Text(
                            'Rating',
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
          ),
        ],
      ),
    );
  }
}
