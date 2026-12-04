import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/tera_theme.dart';
import '../data/billing_repository.dart';
import '../data/mock_billing_repository.dart';
import '../models/billing_api_models.dart';
import '../models/contract_model.dart';
import '../models/sla_ticket_model.dart';
import '../widgets/billing_state_views.dart';
import '../widgets/history_sla_cards.dart';
import '../widgets/sla_claim_sheet.dart';
import '../widgets/sla_rating_sheet.dart';

class HistorySlaScreen extends StatefulWidget {
  final String activePelangganId;
  final bool initialOpenSlaModal;
  final void Function(String idRequest)? onOpenContractDetail;

  const HistorySlaScreen({
    super.key,
    this.activePelangganId = MockBillingRepository.defaultPelangganId,
    this.initialOpenSlaModal = false,
    this.onOpenContractDetail,
  });

  @override
  State<HistorySlaScreen> createState() => _HistorySlaScreenState();
}

class _HistorySlaScreenState extends State<HistorySlaScreen> {
  static final Uri _csWhatsappUri = Uri.parse('https://wa.me/628159507569');

  final BillingRepository _repo = BillingRepository.instance;

  ContractStatus? _selectedFilter;
  bool _isLoading = true;
  String? _errorMessage;
  HistoryPayload? _history;
  SlaOverviewPayload? _slaOverview;
  List<ContractModel> _allActiveContracts = const [];
  bool _handledInitialModal = false;

  @override
  void initState() {
    super.initState();
    _repo.addListener(_onRepoChanged);
    _loadData();
  }

  @override
  void didUpdateWidget(covariant HistorySlaScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.activePelangganId != oldWidget.activePelangganId) {
      _loadData();
    }
  }

  @override
  void dispose() {
    _repo.removeListener(_onRepoChanged);
    super.dispose();
  }

  void _onRepoChanged() {
    if (mounted) _loadData(silent: true);
  }

  Future<void> _loadData({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final statusQuery = _selectedFilter?.name ?? 'all';
      final results = await Future.wait<dynamic>([
        _repo.fetchHistory(
          activePelangganId: widget.activePelangganId,
          status: statusQuery,
        ),
        _repo.fetchSlaOverview(activePelangganId: widget.activePelangganId),
        if (_selectedFilter != null)
          _repo.fetchHistory(
            activePelangganId: widget.activePelangganId,
            status: 'aktif',
          ),
      ]);

      final history = results[0] as HistoryPayload;
      final sla = results[1] as SlaOverviewPayload;
      final activeContracts = _selectedFilter != null
          ? (results[2] as HistoryPayload).contracts
          : history.contracts
              .where((c) => c.status == ContractStatus.aktif)
              .toList();

      if (!mounted) return;
      setState(() {
        _history = history;
        _slaOverview = sla;
        _allActiveContracts = activeContracts;
        _isLoading = false;
        _errorMessage = null;
      });

      _maybeOpenInitialSlaModal();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString();
      });
    }
  }

  void _maybeOpenInitialSlaModal() {
    if (!widget.initialOpenSlaModal || _handledInitialModal) return;
    _handledInitialModal = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_allActiveContracts.isNotEmpty) {
        _openSlaClaimSheet();
      } else {
        _showSnack('Butuh minimal 1 kontrak Aktif untuk klaim SLA.', isError: true);
      }
    });
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? TeraColors.danger : TeraColors.navy,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _openWhatsAppCs() async {
    try {
      final launched = await launchUrl(
        _csWhatsappUri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        _showSnack('Gagal membuka WhatsApp CS.', isError: true);
      }
    } catch (_) {
      _showSnack('Gagal membuka WhatsApp CS.', isError: true);
    }
  }

  Future<void> _openSlaClaimSheet() async {
    final created = await SlaClaimSheet.show(
      context,
      activeContracts: _allActiveContracts,
      activePelangganId: widget.activePelangganId,
      policies: _slaOverview?.policies,
      categories: _slaOverview?.kategoriList,
    );
    if (created != null && mounted) {
      _showSnack('Tiket ${created.nomorTiket} berhasil dikirim.');
      _loadData(silent: true);
    }
  }

  Future<void> _openSlaRatingSheet(SlaTicketModel ticket) async {
    final rating = await SlaRatingSheet.show(context, ticket: ticket);
    if (rating != null && mounted) {
      _showSnack('Tiket ${ticket.nomorTiket} selesai ($rating/5 bintang).');
      _loadData(silent: true);
    }
  }

  void _onFilterTap(ContractStatus? next) {
    if (_selectedFilter == next) return;
    setState(() => _selectedFilter = next);
    _loadData(silent: true);
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: TeraColors.blue,
      onRefresh: () => _loadData(silent: true),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),
                const SizedBox(height: 16),
                _buildBody(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final compliance = _slaOverview?.compliancePersen;
    return Row(
      children: [
        const Expanded(
          child: Text(
            'Riwayat & SLA',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: TeraColors.navy,
            ),
          ),
        ),
        if (compliance != null) ...[
          const SizedBox(width: 8),
          BillingStatusBadge(
            label: 'SLA ${compliance.toStringAsFixed(1)}%',
            color: TeraColors.success,
            background: TeraColors.successBg,
            bordered: true,
          ),
        ],
      ],
    );
  }

  Widget _buildBody() {
    if (_isLoading && _history == null) {
      return const BillingLoadingSkeleton(showKpiGrid: true, cardCount: 3);
    }

    if (_errorMessage != null && _history == null) {
      return BillingErrorState(
        message: _errorMessage!,
        onRetry: _loadData,
      );
    }

    final history = _history!;
    final sla = _slaOverview;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HistoryKpiGrid(kpi: history.kpi),
        const SizedBox(height: 16),
        _buildFilterPills(),
        const SizedBox(height: 14),
        if (history.contracts.isEmpty)
          BillingEmptyState(
            icon: Icons.folder_off_outlined,
            message: 'Belum ada kontrak',
            actionLabel: _selectedFilter != null ? 'Tampilkan Semua' : null,
            onAction: _selectedFilter != null ? () => _onFilterTap(null) : null,
          )
        else
          ...history.contracts.map(
            (contract) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ContractHistoryCard(
                contract: contract,
                onOpenDetail: () =>
                    widget.onOpenContractDetail?.call(contract.idRequest),
                onOpenCs: _openWhatsAppCs,
              ),
            ),
          ),
        if (sla != null) ...[
          const SizedBox(height: 8),
          _buildSlaSection(sla),
        ],
      ],
    );
  }

  Widget _buildFilterPills() {
    const filters = <(ContractStatus?, String)>[
      (null, 'Semua'),
      (ContractStatus.aktif, 'Aktif'),
      (ContractStatus.pengajuan, 'Pengajuan'),
      (ContractStatus.selesai, 'Selesai'),
      (ContractStatus.dibatalkan, 'Dibatalkan'),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final (status, label) in filters) ...[
            BillingFilterPill(
              label: label,
              selected: _selectedFilter == status,
              onTap: () => _onFilterTap(status),
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }

  Widget _buildSlaSection(SlaOverviewPayload sla) {
    final hasActive = _allActiveContracts.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.verified_user_outlined, size: 18, color: TeraColors.navy),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Standar Jaminan SLA',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: TeraColors.navy,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SlaPolicyGrid(policies: sla.policies),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: hasActive ? _openSlaClaimSheet : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: TeraColors.navy,
              foregroundColor: Colors.white,
              disabledBackgroundColor: TeraColors.border,
              disabledForegroundColor: TeraColors.textMuted,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            ),
            icon: const Icon(Icons.report_problem_outlined, size: 18),
            label: const Text(
              'Laporkan Gangguan / Klaim SLA',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ),
        ),
        if (!hasActive) ...[
          const SizedBox(height: 8),
          const BillingStatusBadge(
            icon: Icons.info_outline_rounded,
            label: 'Khusus kontrak Aktif',
            color: TeraColors.warning,
            background: TeraColors.warningBg,
          ),
        ],
        const SizedBox(height: 18),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Tiket SLA',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: TeraColors.navy,
                ),
              ),
            ),
            BillingStatusBadge(
              label: '${sla.tickets.length} Tiket',
              color: TeraColors.blue,
              background: TeraColors.blueSoft,
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (sla.tickets.isEmpty)
          const BillingEmptyState(
            icon: Icons.support_agent_outlined,
            message: 'Belum ada tiket SLA',
          )
        else
          ...sla.tickets.map(
            (ticket) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SlaTicketCard(
                ticket: ticket,
                onConfirmAndRate: () => _openSlaRatingSheet(ticket),
              ),
            ),
          ),
      ],
    );
  }
}
