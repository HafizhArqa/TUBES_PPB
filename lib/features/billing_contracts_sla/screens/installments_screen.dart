import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/tera_theme.dart';
import '../data/billing_repository.dart';
import '../data/mock_billing_repository.dart';
import '../models/billing_api_models.dart';
import '../models/invoice_model.dart';
import '../widgets/billing_state_views.dart';
import '../widgets/installment_cards.dart';
import '../widgets/payment_confirmation_sheet.dart';

enum _InvoiceFilter {
  all('all', 'Semua'),
  unpaid('unpaid', 'Belum Lunas'),
  verify('verify', 'Verifikasi'),
  paid('paid', 'Lunas');

  const _InvoiceFilter(this.apiValue, this.label);
  final String apiValue;
  final String label;
}

class InstallmentsScreen extends StatefulWidget {
  const InstallmentsScreen({
    super.key,
    this.activePelangganId = MockBillingRepository.defaultPelangganId,
    this.isProfileComplete = true,
    this.initialPayInvoiceId,
  });

  final String activePelangganId;
  final bool isProfileComplete;
  final String? initialPayInvoiceId;

  @override
  State<InstallmentsScreen> createState() => _InstallmentsScreenState();
}

class _InstallmentsScreenState extends State<InstallmentsScreen> {
  final BillingRepository _repo = BillingRepository.instance;
  final TextEditingController _searchController = TextEditingController();

  Timer? _debounce;
  String _query = '';
  _InvoiceFilter _filter = _InvoiceFilter.all;
  String? _handledInitialId;

  bool _isLoading = true;
  String? _errorMessage;
  InstallmentsPayload? _payload;

  @override
  void initState() {
    super.initState();
    _repo.addListener(_onRepoChanged);
    _loadData();
  }

  @override
  void didUpdateWidget(covariant InstallmentsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.activePelangganId != oldWidget.activePelangganId ||
        widget.isProfileComplete != oldWidget.isProfileComplete) {
      _loadData();
    }
    if (widget.initialPayInvoiceId != oldWidget.initialPayInvoiceId) {
      _tryOpenInitialPay();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _repo.removeListener(_onRepoChanged);
    _searchController.dispose();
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
      final result = await _repo.fetchInstallments(
        activePelangganId: widget.activePelangganId,
        status: _filter.apiValue,
        search: _query,
        fallbackProfileComplete: widget.isProfileComplete,
      );
      if (!mounted) return;
      setState(() {
        _payload = result;
        _isLoading = false;
        _errorMessage = null;
      });
      _tryOpenInitialPay();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString();
      });
    }
  }

  void _tryOpenInitialPay() {
    final id = widget.initialPayInvoiceId;
    final data = _payload;
    if (id == null || id == _handledInitialId || data == null) return;

    for (final inv in data.invoices) {
      if ((inv.idInvoice == id || inv.nomorInvoice == id) &&
          inv.status == InvoiceStatus.unpaid) {
        _handledInitialId = id;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _openPaymentSheet(inv);
        });
        return;
      }
    }
  }

  Future<void> _openPaymentSheet(InvoiceModel inv) async {
    final submitted = await PaymentConfirmationSheet.show(
      context,
      invoice: inv,
      recommendedCode: _payload?.rekomendasiKodeTransfer,
    );
    if (submitted == true && mounted) {
      _loadData(silent: true);
    }
  }

  void _onSearchChanged(String value) {
    setState(() => _query = value);
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) _loadData(silent: true);
    });
  }

  void _onFilterChanged(_InvoiceFilter next) {
    if (_filter == next) return;
    setState(() => _filter = next);
    _loadData(silent: true);
  }

  void _resetFilters() {
    _debounce?.cancel();
    _searchController.clear();
    setState(() {
      _query = '';
      _filter = _InvoiceFilter.all;
    });
    _loadData(silent: true);
  }

  Future<void> _copyAccount(OfficialBankAccount account) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: account.nomorRekeningRaw));
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: TeraColors.navy,
          duration: const Duration(seconds: 2),
          content: Text('${account.bank} (${account.nomorRekening}) disalin'),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: TeraColors.blue,
      onRefresh: () => _loadData(silent: true),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Angsuran & Tagihan',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: TeraColors.navy,
                  ),
                ),
                const SizedBox(height: 16),
                _buildBody(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading && _payload == null) {
      return const BillingLoadingSkeleton(showKpiGrid: true, cardCount: 3);
    }

    if (_errorMessage != null && _payload == null) {
      return BillingErrorState(
        message: _errorMessage!,
        onRetry: _loadData,
      );
    }

    final data = _payload!;
    final showBankStrip =
        data.profilB2b.lengkap && data.rekeningResmi.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InstallmentKpiGrid(kpi: data.kpi),
        if (showBankStrip) ...[
          const SizedBox(height: 16),
          OfficialBankStrip(
            accounts: data.rekeningResmi,
            onCopy: _copyAccount,
          ),
        ],
        const SizedBox(height: 16),
        _buildSearchAndFilters(),
        const SizedBox(height: 14),
        if (data.invoices.isEmpty)
          BillingEmptyState(
            icon: Icons.receipt_long_outlined,
            message: 'Belum ada tagihan',
            actionLabel:
                (_query.isNotEmpty || _filter != _InvoiceFilter.all)
                    ? 'Reset Filter'
                    : null,
            onAction:
                (_query.isNotEmpty || _filter != _InvoiceFilter.all)
                    ? _resetFilters
                    : null,
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: data.invoices.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (_, index) {
              final inv = data.invoices[index];
              return InvoiceListCard(
                invoice: inv,
                onPayTap: () => _openPaymentSheet(inv),
              );
            },
          ),
      ],
    );
  }

  Widget _buildSearchAndFilters() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _searchController,
          onChanged: _onSearchChanged,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Cari invoice / kontrak',
            hintStyle: const TextStyle(
              fontSize: 13,
              color: TeraColors.textMuted,
            ),
            prefixIcon: const Icon(Icons.search, size: 20),
            suffixIcon: _query.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Hapus',
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () {
                      _searchController.clear();
                      _onSearchChanged('');
                    },
                  ),
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final f in _InvoiceFilter.values) ...[
                BillingFilterPill(
                  label: f.label,
                  selected: _filter == f,
                  onTap: () => _onFilterChanged(f),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
