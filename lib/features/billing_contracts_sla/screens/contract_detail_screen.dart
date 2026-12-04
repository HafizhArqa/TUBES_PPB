import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/tera_theme.dart';
import '../data/billing_repository.dart';
import '../data/mock_billing_repository.dart';
import '../models/billing_api_models.dart';
import '../models/contract_model.dart';
import '../models/invoice_model.dart';
import '../utils/billing_formatters.dart';
import '../widgets/addendum_request_sheet.dart';
import '../widgets/billing_state_views.dart';
import '../widgets/contract_detail_cards.dart';
import '../widgets/contract_detail_secondary_cards.dart';
import '../widgets/extend_contract_sheet.dart';
import '../widgets/payment_confirmation_sheet.dart';
import '../widgets/sla_claim_sheet.dart';

class ContractDetailScreen extends StatefulWidget {
  final String idRequest;
  final String activePelangganId;
  final String? initialAction;
  final void Function(String? payInvoiceId)? onNavigateToInstallments;

  const ContractDetailScreen({
    super.key,
    required this.idRequest,
    this.activePelangganId = MockBillingRepository.defaultPelangganId,
    this.initialAction,
    this.onNavigateToInstallments,
  });

  @override
  State<ContractDetailScreen> createState() => _ContractDetailScreenState();
}

class _ContractDetailScreenState extends State<ContractDetailScreen> {
  static final Uri _fallbackWaUri = Uri.parse('https://wa.me/628159507569');

  final BillingRepository _repo = BillingRepository.instance;

  bool _isLoading = true;
  String? _errorMessage;
  ContractDetailPayload? _detail;
  bool _handledInitialAction = false;

  @override
  void initState() {
    super.initState();
    _repo.addListener(_onRepoChanged);
    _loadDetail();
  }

  @override
  void dispose() {
    _repo.removeListener(_onRepoChanged);
    super.dispose();
  }

  void _onRepoChanged() {
    if (mounted) _loadDetail(silent: true);
  }

  Future<void> _loadDetail({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final result = await _repo.fetchContractDetail(
        idRequest: widget.idRequest,
        activePelangganId: widget.activePelangganId,
      );
      if (!mounted) return;
      setState(() {
        _detail = result;
        _isLoading = false;
        _errorMessage = null;
      });
      _maybeRunInitialAction(result.contract);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString();
      });
    }
  }

  void _maybeRunInitialAction(ContractModel contract) {
    if (_handledInitialAction || widget.initialAction == null) return;
    _handledInitialAction = true;
    if (contract.status != ContractStatus.aktif) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      switch (widget.initialAction) {
        case 'extend':
          ExtendContractSheet.show(context, contract: contract);
        case 'addendum':
          AddendumRequestSheet.show(context, contract: contract);
        case 'sla':
          _openSlaClaim(contract);
      }
    });
  }

  void _showSnack(
    String message, {
    bool isError = false,
    bool isSuccess = false,
  }) {
    if (!mounted) return;
    final bg = isError
        ? TeraColors.danger
        : (isSuccess ? TeraColors.success : TeraColors.navy);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: bg,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _openWhatsApp() async {
    final raw = _detail?.waOrderUrl;
    final uri = (raw != null && raw.isNotEmpty)
        ? (Uri.tryParse(raw) ?? _fallbackWaUri)
        : _fallbackWaUri;
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) _showSnack('Gagal membuka WhatsApp.', isError: true);
    } catch (_) {
      _showSnack('Gagal membuka WhatsApp.', isError: true);
    }
  }

  Future<void> _downloadDocument(String name, String url) async {
    if (url.trim().isEmpty) {
      _showSnack('Berkas $name belum tersedia.', isError: true);
      return;
    }
    final uri = Uri.tryParse(url);
    if (uri == null) {
      _showSnack('URL dokumen tidak valid.', isError: true);
      return;
    }
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        _showSnack('Mengunduh $name...');
      }
    } catch (_) {
      _showSnack('Gagal membuka dokumen $name.', isError: true);
    }
  }

  Future<void> _openSlaClaim(ContractModel contract) async {
    final created = await SlaClaimSheet.show(
      context,
      activeContracts: [contract],
      activePelangganId: contract.idPelanggan,
      initialContractId: contract.idRequest,
    );
    if (created != null && mounted) {
      _showSnack('Tiket ${created.nomorTiket} berhasil dikirim.', isSuccess: true);
      _loadDetail(silent: true);
    }
  }

  Future<void> _confirmApproveOffer(ContractModel contract) async {
    final approved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: TeraColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TeraRadius.card),
        ),
        title: const Text(
          'Setujui Penawaran?',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: TeraColors.navy,
          ),
        ),
        content: Text(
          '${contract.nomorKontrak} • ${formatRupiah(contract.totalKontrak)} (${contract.durasiBulan} bln)',
          style: TeraTheme.tabularNumber.copyWith(
            fontSize: 13,
            color: TeraColors.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Setujui'),
          ),
        ],
      ),
    );

    if (approved != true || !mounted) return;
    try {
      final msg = await _repo.approveOffer(contract: contract);
      _showSnack(msg, isSuccess: true);
      _loadDetail(silent: true);
    } catch (e) {
      _showSnack(e.toString(), isError: true);
    }
  }

  InvoiceModel? _pickNearestInvoice(List<InvoiceModel> invoices) {
    if (invoices.isEmpty) return null;
    final unpaid = invoices.where((i) => i.status == InvoiceStatus.unpaid).toList()
      ..sort((a, b) => a.jatuhTempo.compareTo(b.jatuhTempo));
    if (unpaid.isNotEmpty) return unpaid.first;

    final verify = invoices.where((i) => i.status == InvoiceStatus.verify).toList()
      ..sort((a, b) => a.jatuhTempo.compareTo(b.jatuhTempo));
    if (verify.isNotEmpty) return verify.first;

    final sorted = [...invoices]
      ..sort((a, b) => b.jatuhTempo.compareTo(a.jatuhTempo));
    return sorted.first;
  }

  @override
  Widget build(BuildContext context) {
    final contract = _detail?.contract;
    final isActive = contract?.status == ContractStatus.aktif;

    return Scaffold(
      backgroundColor: TeraColors.background,
      appBar: DetailTopAppBar(
        title: 'Detail Kontrak',
        subtitle: contract?.nomorKontrak ?? widget.idRequest,
        onWhatsAppTap: _openWhatsApp,
      ),
      body: _buildBody(),
      bottomNavigationBar:
          (contract != null && isActive) ? _buildStickyBottomBar(contract) : null,
    );
  }

  Widget _buildBody() {
    if (_isLoading && _detail == null) {
      return const SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: BillingLoadingSkeleton(showKpiGrid: false, cardCount: 4),
      );
    }

    if (_errorMessage != null && _detail == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: BillingErrorState(
            message: _errorMessage!,
            onRetry: _loadDetail,
          ),
        ),
      );
    }

    final detail = _detail;
    if (detail == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: BillingEmptyState(
            icon: Icons.description_outlined,
            message: 'Kontrak tidak ditemukan',
            actionLabel: 'Kembali',
            onAction: () => Navigator.of(context).pop(),
          ),
        ),
      );
    }

    final contract = detail.contract;
    final nearestInvoice = _pickNearestInvoice(detail.invoices);

    return RefreshIndicator(
      color: TeraColors.blue,
      onRefresh: () => _loadDetail(silent: true),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              children: [
                ContractHeaderStepperCard(contract: contract),
                const SizedBox(height: 12),
                ContractDevicesPricingCard(contract: contract),
                const SizedBox(height: 12),
                ContractDocumentsCard(
                  contract: contract,
                  onDownloadDocument: _downloadDocument,
                  onApproveOffer: () => _confirmApproveOffer(contract),
                ),
                const SizedBox(height: 12),
                ContractSlaPerformanceCard(
                  contract: contract,
                  tickets: detail.tickets,
                  onReportSla:
                      detail.canSubmitSla ? () => _openSlaClaim(contract) : null,
                ),
                const SizedBox(height: 12),
                ContractInstallmentsCard(
                  nearestInvoice: nearestInvoice,
                  totalInvoiceCount: detail.invoices.length,
                  onPayInvoice: nearestInvoice != null &&
                          nearestInvoice.status == InvoiceStatus.unpaid
                      ? () => PaymentConfirmationSheet.show(
                            context,
                            invoice: nearestInvoice,
                          )
                      : null,
                  onViewAllInvoices: () =>
                      widget.onNavigateToInstallments?.call(null),
                ),
                const SizedBox(height: 12),
                ContractAddendumHistoryCard(addendums: contract.addendums),
                const SizedBox(height: 12),
                ContractActivityLogCard(logs: contract.logs),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStickyBottomBar(ContractModel contract) {
    return Container(
      decoration: const BoxDecoration(
        color: TeraColors.surface,
        border: Border(top: BorderSide(color: TeraColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () =>
                      ExtendContractSheet.show(context, contract: contract),
                  child: const Text(
                    'Perpanjang Sewa',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: () =>
                      AddendumRequestSheet.show(context, contract: contract),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: TeraColors.navy,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text(
                    'Ajukan Addendum',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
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
