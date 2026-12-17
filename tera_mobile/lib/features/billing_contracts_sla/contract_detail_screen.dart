import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_models.dart';
import '../../core/api/tera_repository.dart';
import '../../core/router/app_router.dart';
import '../../core/state/badge_store.dart';
import '../../core/state/company_store.dart';
import '../../core/state/toast_store.dart';
import '../../core/theme/tera_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../shared/components/bottom_sheet_frame.dart';
import '../../shared/components/status_pill.dart';
import '../../shared/overlays/help_sheet.dart';
import '../../shared/widgets/detail_top_app_bar.dart';
import 'payment_confirm_sheet.dart';
import 'sla_claim_sheet.dart';

/// Module 4 (Kuning) — Screen 13: Detail Tracking Kontrak (`/contracts/:id`).
///
/// Supports query `?action=extend|addendum|sla`, 5-Step Lifecycle Stepper,
/// SLA penalty cost breakdown, Offer approval, Document Upload workflow,
/// Project invoice payment shortcut, Addendum history, Activity log, and
/// pinned Sticky Bottom Bar (`Perpanjang Sewa` & `Ajukan Addendum`).
class ContractDetailScreen extends StatefulWidget {
  const ContractDetailScreen({
    super.key,
    required this.contractId,
    this.initialAction,
  });

  final int contractId;
  final String? initialAction;

  @override
  State<ContractDetailScreen> createState() => _ContractDetailScreenState();
}

class _ContractDetailScreenState extends State<ContractDetailScreen> {
  static const int _maxDocBytes = 5 * 1024 * 1024; // 5 MB
  static const Set<String> _allowedDocExtensions = <String>{
    'pdf',
    'jpg',
    'jpeg',
    'png',
  };

  KontrakSewaDto? _contract;
  List<PembayaranInvoiceDto> _projectInvoices = const <PembayaranInvoiceDto>[];
  List<SlaTicketDto> _projectSlaTickets = const <SlaTicketDto>[];

  bool _isLoading = true;
  bool _isApprovingOffer = false;
  bool _isUploadingDoc = false;
  String? _errorMessage;
  bool _handledInitialAction = false;

  @override
  void initState() {
    super.initState();
    _loadContractData();
  }

  Future<void> _loadContractData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final repo = context.read<TeraRepository>();
    try {
      final contract = await repo.getContractDetail(widget.contractId);
      final allInvoices = await repo.getInstallments(contract.idPelanggan);
      final allTickets = await repo.getSlaTickets(contract.idPelanggan);

      if (!mounted) return;
      setState(() {
        _contract = contract;
        _projectInvoices = allInvoices
            .where((i) => i.idRequest == contract.idRequest)
            .toList();
        _projectSlaTickets = allTickets
            .where((t) => t.idRequest == contract.idRequest)
            .toList();
        _isLoading = false;
      });
      _maybeRunInitialAction(contract);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal memuat detail kontrak #${widget.contractId}.';
        _isLoading = false;
      });
    }
  }

  void _maybeRunInitialAction(KontrakSewaDto contract) {
    final action = widget.initialAction?.toLowerCase().trim();
    if (action == null || action.isEmpty || _handledInitialAction) return;
    _handledInitialAction = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      switch (action) {
        case 'extend':
          _openExtendSheet(contract);
        case 'addendum':
          _openAddendumSheet(contract);
        case 'sla':
          _openSlaClaim(contract);
        default:
          break;
      }
    });
  }

  Future<void> _approveOffer(KontrakSewaDto contract) async {
    if (_isApprovingOffer) return;
    setState(() => _isApprovingOffer = true);

    final repo = context.read<TeraRepository>();
    final badgeStore = context.read<BadgeStore>();

    try {
      await repo.approveOffer(contract.idRequest);

      // Mark penawaran notification read & refresh badges
      final notifs = await repo.getNotifications(contract.idPelanggan);
      for (final n in notifs) {
        if (!n.isRead && n.contractId == contract.idRequest) {
          await repo.markNotificationRead(n.id);
        }
      }
      await badgeStore.syncForCompany(contract.idPelanggan);

      if (!mounted) return;
      ToastStore.showSuccess(
        context,
        'Penawaran ${contract.nomorKontrak} disetujui. Lanjut ke tahap penerbitan Kontrak SPK.',
      );
      await _loadContractData();
    } on ApiException catch (e) {
      if (!mounted) return;
      ToastStore.showError(context, e.message);
    } finally {
      if (mounted) {
        setState(() => _isApprovingOffer = false);
      }
    }
  }

  String _extractExtension(String name) {
    final dotIdx = name.lastIndexOf('.');
    if (dotIdx == -1 || dotIdx == name.length - 1) return '';
    return name.substring(dotIdx + 1);
  }

  Future<void> _pickAndUploadDocument(KontrakSewaDto contract) async {
    if (_isUploadingDoc) return;
    final repo = context.read<TeraRepository>();

    try {
      final file = await FilePicker.pickFile(
        dialogTitle: 'Pilih Dokumen Kontrak (PDF, JPG, PNG maks. 5 MB)',
        type: FileType.custom,
        allowedExtensions: _allowedDocExtensions.toList(),
      );
      if (file == null || !mounted) return;

      final ext = (file.extension ?? _extractExtension(file.name))
          .toLowerCase()
          .trim();
      if (!_allowedDocExtensions.contains(ext)) {
        ToastStore.showError(context, 'Gunakan format PDF, JPG, atau PNG.');
        return;
      }

      final fileSize = file.lengthSync() ?? await file.length();
      if (!mounted) return;
      if (fileSize != null && fileSize > _maxDocBytes) {
        ToastStore.showError(context, 'Ukuran file melebihi batas 5 MB.');
        return;
      }

      setState(() => _isUploadingDoc = true);
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      final updated = await repo.uploadContractDocument(
        idRequest: contract.idRequest,
        fileName: file.name,
        filePath: file.path ?? file.name,
        fileSizeBytes: fileSize ?? bytes.length,
        fileBytes: bytes,
      );
      if (!mounted) return;
      setState(() {
        _contract = updated;
        _isUploadingDoc = false;
      });
      ToastStore.showSuccess(context, 'Dokumen ${file.name} berhasil diunggah.');
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _isUploadingDoc = false);
      ToastStore.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isUploadingDoc = false);
      ToastStore.showError(context, 'Tidak dapat membuka pemilih dokumen.');
    }
  }

  Future<void> _uploadMockSampleDocument(KontrakSewaDto contract) async {
    if (_isUploadingDoc) return;
    setState(() => _isUploadingDoc = true);
    final repo = context.read<TeraRepository>();
    final cleanCode = contract.nomorKontrak.replaceAll('/', '_');
    final sampleName = 'Dokumen_${cleanCode}_Signed.pdf';

    try {
      final updated = await repo.uploadContractDocument(
        idRequest: contract.idRequest,
        fileName: sampleName,
        filePath: '/mock/documents/$sampleName',
        fileSizeBytes: 486 * 1024,
      );
      if (!mounted) return;
      setState(() {
        _contract = updated;
        _isUploadingDoc = false;
      });
      ToastStore.showSuccess(
        context,
        'Dokumen $sampleName berhasil diunggah.',
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _isUploadingDoc = false);
      ToastStore.showError(context, e.message);
    }
  }

  Future<void> _removeUploadedDocument(KontrakSewaDto contract) async {
    if (_isUploadingDoc) return;
    setState(() => _isUploadingDoc = true);
    final repo = context.read<TeraRepository>();

    try {
      final updated = await repo.removeContractDocument(contract.idRequest);
      if (!mounted) return;
      setState(() {
        _contract = updated;
        _isUploadingDoc = false;
      });
      ToastStore.showInfo(context, 'Dokumen unggahan berhasil dihapus.');
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _isUploadingDoc = false);
      ToastStore.showError(context, e.message);
    }
  }

  Future<void> _openSlaClaim(KontrakSewaDto contract) async {
    if (!contract.canClaimSla) {
      ToastStore.showInfo(
        context,
        'Klaim SLA hanya aktif untuk kontrak dengan status Aktif.',
      );
      return;
    }

    final created = await showSlaClaimSheet(
      context,
      activeContracts: <KontrakSewaDto>[contract],
      initialContractId: contract.idRequest,
    );
    if (created == true && mounted) {
      await _loadContractData();
    }
  }

  Future<void> _openExtendSheet(KontrakSewaDto contract) async {
    final updated = await showTeraBottomSheet<bool>(
      context: context,
      builder: (_) => _ExtendContractBottomSheet(contract: contract),
    );
    if (updated == true && mounted) {
      await _loadContractData();
    }
  }

  Future<void> _openAddendumSheet(KontrakSewaDto contract) async {
    final updated = await showTeraBottomSheet<bool>(
      context: context,
      builder: (_) => _AddendumRequestBottomSheet(contract: contract),
    );
    if (updated == true && mounted) {
      await _loadContractData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final contract = _contract;
    final activeCompany = context.watch<CompanyStore>().activePelanggan;

    return Scaffold(
      backgroundColor: TeraColors.pageBackground,
      appBar: DetailTopAppBar(
        title: 'Detail Kontrak',
        subtitle: contract?.nomorKontrak ?? '#${widget.contractId}',
        actions: <Widget>[
          Semantics(
            button: true,
            label: 'Hubungi admin via WhatsApp',
            child: Center(
              child: InkWell(
                onTap: () => showPusatBantuanSheet(context),
                borderRadius: TeraRadius.pillBorder,
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: Center(
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: TeraColors.successSoft,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: TeraColors.success.withValues(alpha: 0.25),
                        ),
                        boxShadow: TeraShadows.soft,
                      ),
                      child: const Icon(
                        Icons.chat_rounded,
                        size: 18,
                        color: TeraColors.successDark,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(strokeWidth: 2.2))
          : contract == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const Icon(
                      Icons.description_outlined,
                      size: 40,
                      color: TeraColors.textMuted,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _errorMessage ?? 'Detail kontrak tidak ditemukan.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 14),
                    ElevatedButton(
                      onPressed: () {
                        final nav = Navigator.of(context);
                        if (nav.canPop()) {
                          nav.pop();
                        } else {
                          nav.pushNamedAndRemoveUntil(
                            AppRoutes.history,
                            (_) => false,
                          );
                        }
                      },
                      child: const Text('Kembali ke Riwayat'),
                    ),
                  ],
                ),
              ),
            )
          : LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 720;
                final horizontalPadding = isWide ? 24.0 : 16.0;
                final companyName =
                    activeCompany?.namaPerusahaan ??
                    'PT Karya Nusantara Mandiri';

                return Column(
                  children: <Widget>[
                    // Scrollable detail sections cleanly constrained via Expanded
                    Expanded(
                      child: RefreshIndicator(
                        color: TeraColors.actionBlue,
                        onRefresh: _loadContractData,
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: EdgeInsets.fromLTRB(
                            horizontalPadding,
                            16,
                            horizontalPadding,
                            28,
                          ),
                          children: <Widget>[
                            Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 740,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: <Widget>[
                                    // 1. Header & 5-Step Lifecycle Stepper
                                    _ContractProgressCard(
                                      contract: contract,
                                      companyName: companyName,
                                    ),
                                    const SizedBox(height: 16),

                                    // 2. Daftar Perangkat & Rincian Biaya (+ Potongan SLA)
                                    _CostBreakdownCard(contract: contract),
                                    const SizedBox(height: 16),

                                    // 3. Penawaran & Upload Dokumen Kontrak (Upload PDF/JPG/PNG + Setujui Penawaran)
                                    _OfferAndDocumentsCard(
                                      contract: contract,
                                      isApproving: _isApprovingOffer,
                                      isUploading: _isUploadingDoc,
                                      onUploadTap: () =>
                                          _pickAndUploadDocument(contract),
                                      onUploadSampleTap: () =>
                                          _uploadMockSampleDocument(contract),
                                      onRemoveDocTap: () =>
                                          _removeUploadedDocument(contract),
                                      onApproveOfferTap:
                                          contract.status ==
                                              ContractStatus.penawaran
                                          ? () => _approveOffer(contract)
                                          : null,
                                    ),
                                    const SizedBox(height: 16),

                                    // 4. Performa & Jaminan SLA
                                    _ContractSlaCard(
                                      contract: contract,
                                      tickets: _projectSlaTickets,
                                      onClaimSlaTap: () =>
                                          _openSlaClaim(contract),
                                      onRateTicketTap: (ticket) async {
                                        final done = await showSlaRatingDialog(
                                          context,
                                          ticket: ticket,
                                        );
                                        if (done == true && mounted) {
                                          await _loadContractData();
                                        }
                                      },
                                    ),
                                    const SizedBox(height: 16),

                                    // 5. Tagihan Angsuran Proyek (direct payment sheet + view all)
                                    _ProjectInvoicesCard(
                                      invoices: _projectInvoices,
                                      onPayInvoice: (inv) async {
                                        final paid =
                                            await showPaymentConfirmSheet(
                                              context,
                                              invoice: inv,
                                            );
                                        if (paid == true && mounted) {
                                          await _loadContractData();
                                        }
                                      },
                                      onViewAllInvoices: () =>
                                          Navigator.of(context)
                                              .pushNamedAndRemoveUntil(
                                                AppRoutes.installments,
                                                (_) => false,
                                              ),
                                    ),
                                    const SizedBox(height: 16),

                                    // 6. Riwayat Addendum
                                    _AddendumHistoryCard(
                                      addendums: contract.addendums,
                                    ),
                                    const SizedBox(height: 16),

                                    // 7. Log Aktivitas Proyek
                                    _ActivityLogCard(
                                      logs: contract.activityLogs,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Pinned Sticky Bottom Bar: Perpanjang Sewa & Ajukan Addendum
                    _StickyContractActionsBar(
                      canMutate:
                          contract.status != ContractStatus.dibatalkan,
                      onExtendTap: () => _openExtendSheet(contract),
                      onAddendumTap: () => _openAddendumSheet(contract),
                    ),
                  ],
                );
              },
            ),
    );
  }
}

class _ContractProgressCard extends StatelessWidget {
  const _ContractProgressCard({
    required this.contract,
    required this.companyName,
  });

  final KontrakSewaDto contract;
  final String companyName;

  static const List<String> _steps = <String>[
    'Masuk',
    'Tawar',
    'Kontrak',
    'Instalasi',
    'Aktif',
  ];

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final activeStep = contract.currentStep; // 1..5

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: TeraColors.cardSurface,
        borderRadius: TeraRadius.cardBorder,
        border: Border.all(color: TeraColors.border),
        boxShadow: TeraShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Text(
                  contract.judulProyek,
                  style: textTheme.titleMedium?.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              StatusPill.fromContractStatus(contract.status),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '$companyName • ${contract.lokasiSite} • ${DateFormatter.formatShort(contract.tanggalMulai ?? contract.tanggalPengajuan)}',
            style: textTheme.bodySmall?.copyWith(
              color: TeraColors.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),

          // 5-Step Progress Stepper (aligned connector lines + dots + FittedBox labels)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              for (var i = 0; i < _steps.length; i++)
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      SizedBox(
                        height: 24,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: <Widget>[
                            Expanded(
                              child: i == 0
                                  ? const SizedBox.shrink()
                                  : Container(
                                      height: 2,
                                      color: (i + 1) <= activeStep
                                          ? TeraColors.actionBlue
                                          : TeraColors.border,
                                    ),
                            ),
                            _StepCircle(
                              stepNumber: i + 1,
                              activeStep: activeStep,
                              isFinishedContract:
                                  contract.status == ContractStatus.selesai,
                            ),
                            Expanded(
                              child: i == _steps.length - 1
                                  ? const SizedBox.shrink()
                                  : Container(
                                      height: 2,
                                      color: (i + 2) <= activeStep
                                          ? TeraColors.actionBlue
                                          : TeraColors.border,
                                    ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            _steps[i],
                            maxLines: 1,
                            softWrap: false,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: (i + 1) == activeStep
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: (i + 1) <= activeStep
                                  ? TeraColors.primaryNavy
                                  : TeraColors.textMuted,
                            ),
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

class _StepCircle extends StatelessWidget {
  const _StepCircle({
    required this.stepNumber,
    required this.activeStep,
    required this.isFinishedContract,
  });

  final int stepNumber;
  final int activeStep;
  final bool isFinishedContract;

  @override
  Widget build(BuildContext context) {
    final isCompleted =
        isFinishedContract || stepNumber < activeStep;
    final isCurrent = !isFinishedContract && stepNumber == activeStep;

    if (isCompleted) {
      return Container(
        width: 24,
        height: 24,
        decoration: const BoxDecoration(
          color: TeraColors.actionBlue,
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.check_rounded, size: 14, color: Colors.white),
      );
    }

    if (isCurrent) {
      return Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: TeraColors.cardSurface,
          shape: BoxShape.circle,
          border: Border.all(color: TeraColors.actionBlue, width: 2.2),
        ),
        alignment: Alignment.center,
        child: Container(
          width: 8,
          height: 8,
          decoration: const BoxDecoration(
            color: TeraColors.actionBlue,
            shape: BoxShape.circle,
          ),
        ),
      );
    }

    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: TeraColors.pageBackground,
        shape: BoxShape.circle,
        border: Border.all(color: TeraColors.border, width: 1.5),
      ),
      alignment: Alignment.center,
      child: Text(
        '$stepNumber',
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: TeraColors.textMuted,
        ),
      ),
    );
  }
}

class _CostBreakdownCard extends StatelessWidget {
  const _CostBreakdownCard({required this.contract});

  final KontrakSewaDto contract;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final hasSlaPenalty = contract.potonganSlaPersen > 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: TeraColors.cardSurface,
        borderRadius: TeraRadius.cardBorder,
        border: Border.all(color: TeraColors.border),
        boxShadow: TeraShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'Daftar Perangkat & Rincian Biaya',
            style: textTheme.titleMedium?.copyWith(
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),

          // Device items
          for (var i = 0; i < contract.items.length; i++) ...<Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    color: TeraColors.infoSoft,
                    borderRadius: TeraRadius.inputBorder,
                  ),
                  child: const Icon(
                    Icons.cell_tower_rounded,
                    size: 20,
                    color: TeraColors.actionBlue,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        contract.items[i].namaUnit,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall?.copyWith(fontSize: 13.5),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${contract.items[i].kodeUnit} • ${contract.items[i].qty} Unit × ${CurrencyFormatter.format(contract.items[i].hargaSatuanBulanan)}/bln',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TeraTextStyles.code(
                          fontSize: 11,
                          color: TeraColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  CurrencyFormatter.format(contract.items[i].subtotalBulanan),
                  style: TeraTextStyles.currency(fontSize: 13.5),
                ),
              ],
            ),
            if (i < contract.items.length - 1) const SizedBox(height: 10),
          ],

          // Clean Divider-separated Financial Breakdown (left label + right tabular Rupiah)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(height: 1),
          ),
          _CostRow(
            label: 'Tarif Sewa Dasar / Bln',
            value: CurrencyFormatter.format(contract.tarifDasarBulanan),
          ),
          const SizedBox(height: 10),
          _CostRow(
            label: hasSlaPenalty
                ? 'Potongan Penalti SLA (-${contract.potonganSlaPersen.toStringAsFixed(0)}%)'
                : 'Potongan Penalti SLA (0%)',
            value: hasSlaPenalty
                ? CurrencyFormatter.formatDeduction(
                    contract.potonganSlaNominalBulanan,
                  )
                : 'Rp 0',
            valueColor: hasSlaPenalty
                ? TeraColors.danger
                : TeraColors.textSecondary,
          ),
          const SizedBox(height: 10),
          _CostRow(
            label: 'Sewa Efektif / Bln',
            value: CurrencyFormatter.format(contract.sewaEfektifBulanan),
            bold: true,
          ),
          const SizedBox(height: 10),
          _CostRow(
            label: 'Biaya Instalasi Awal (OTC)',
            value: CurrencyFormatter.format(contract.biayaOtc),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1),
          ),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Total Nilai Kontrak',
                  style: TeraTextStyles.cardTitle(),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    CurrencyFormatter.format(
                      contract.totalNilaiKontrakEfektif,
                    ),
                    maxLines: 1,
                    style: TeraTextStyles.currency(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: TeraColors.actionBlue,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              'Termin ${contract.durasiBulan} bulan × ${CurrencyFormatter.format(contract.sewaEfektifBulanan)} + ${CurrencyFormatter.format(contract.biayaOtc)} OTC',
              textAlign: TextAlign.right,
              style: TeraTextStyles.secondaryLabel(),
            ),
          ),
        ],
      ),
    );
  }
}

class _CostRow extends StatelessWidget {
  const _CostRow({
    required this.label,
    required this.value,
    this.valueColor = TeraColors.textPrimary,
    this.bold = false,
  });

  final String label;
  final String value;
  final Color valueColor;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 12.5,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
              color: bold ? TeraColors.textPrimary : TeraColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: TeraTextStyles.currency(
            fontSize: 13,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}

class _OfferAndDocumentsCard extends StatelessWidget {
  const _OfferAndDocumentsCard({
    required this.contract,
    required this.isApproving,
    required this.isUploading,
    required this.onUploadTap,
    required this.onUploadSampleTap,
    required this.onRemoveDocTap,
    this.onApproveOfferTap,
  });

  final KontrakSewaDto contract;
  final bool isApproving;
  final bool isUploading;
  final VoidCallback onUploadTap;
  final VoidCallback onUploadSampleTap;
  final VoidCallback onRemoveDocTap;
  final VoidCallback? onApproveOfferTap;

  String _formatSize(int bytes) {
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
    }
    return '${(bytes / 1024).clamp(1, 9999).toStringAsFixed(0)} KB';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isOfferPending = contract.status == ContractStatus.penawaran;
    final uploadedDoc = contract.uploadedDocument;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: TeraColors.cardSurface,
        borderRadius: TeraRadius.cardBorder,
        border: Border.all(color: TeraColors.cardBorder),
        boxShadow: TeraShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                Icons.upload_file_rounded,
                size: 19,
                color: TeraColors.actionBlue,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Penawaran & Upload Dokumen',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              StatusPill(
                label: isOfferPending
                    ? 'MENUNGGU PERSETUJUAN'
                    : contract.status == ContractStatus.pengajuan
                    ? 'PROSES ADMIN'
                    : 'DISETUJUI',
                variant: isOfferPending
                    ? StatusPillVariant.outlinedWarning
                    : contract.status == ContractStatus.pengajuan
                    ? StatusPillVariant.outlinedInfo
                    : StatusPillVariant.outlinedSuccess,
                compact: true,
              ),
            ],
          ),
          if (contract.penawaran?.catatanAdmin.isNotEmpty ?? false) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              contract.penawaran!.catatanAdmin,
              style: textTheme.bodySmall?.copyWith(
                color: TeraColors.textSecondary,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 12),

          // Upload Dokumen Area (replaces Download Document section)
          if (uploadedDoc != null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: TeraColors.successSoft,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: TeraColors.successBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: TeraColors.cardSurface,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.description_rounded,
                          size: 19,
                          color: TeraColors.successDark,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              uploadedDoc.fileName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: TeraColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${_formatSize(uploadedDoc.fileSizeBytes)} • ${DateFormatter.formatShort(uploadedDoc.uploadedAt)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: TeraColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      StatusPill(
                        label: uploadedDoc.status,
                        icon: Icons.check_circle_outline_rounded,
                        variant: StatusPillVariant.success,
                        compact: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Container(
                          height: 36,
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
                            onPressed: isUploading ? null : onUploadTap,
                            style: TextButton.styleFrom(
                              minimumSize: const Size(0, 36),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              backgroundColor: Colors.white,
                              foregroundColor: TeraColors.actionBlue,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            icon: const Icon(Icons.swap_horiz_rounded, size: 16),
                            label: const Text(
                              'Ganti File',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Container(
                          height: 36,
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
                            onPressed: isUploading ? null : onRemoveDocTap,
                            style: TextButton.styleFrom(
                              minimumSize: const Size(0, 36),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              backgroundColor: Colors.white,
                              foregroundColor: TeraColors.danger,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              size: 16,
                            ),
                            label: const Text(
                              'Hapus',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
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
            )
          else
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: TeraColors.subtleSurface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: TeraColors.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: TeraColors.infoSoft,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(
                          Icons.cloud_upload_outlined,
                          size: 20,
                          color: TeraColors.actionBlue,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Upload Dokumen Kontrak / PO / BAST',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: TeraColors.primaryNavy,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Format PDF, JPG, atau PNG • Maks. 5 MB',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: TeraColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Container(
                          height: 40,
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
                            onPressed: isUploading ? null : onUploadTap,
                            style: TextButton.styleFrom(
                              minimumSize: const Size(0, 40),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              backgroundColor: Colors.white,
                              foregroundColor: TeraColors.actionBlue,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(11),
                              ),
                            ),
                            icon: isUploading
                                ? const SizedBox(
                                    width: 15,
                                    height: 15,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(
                                    Icons.upload_file_rounded,
                                    size: 17,
                                  ),
                            label: const Text(
                              'Upload Dokumen',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        height: 40,
                        child: TextButton(
                          onPressed: isUploading ? null : onUploadSampleTap,
                          style: TextButton.styleFrom(
                            minimumSize: const Size(0, 40),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                          ),
                          child: const Text(
                            'Contoh PDF',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

          if (onApproveOfferTap != null) ...<Widget>[
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: isApproving ? null : onApproveOfferTap,
              icon: isApproving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check_circle_outline_rounded, size: 18),
              label: const Text('Setujui Penawaran'),
            ),
          ],
        ],
      ),
    );
  }
}

class _ContractSlaCard extends StatelessWidget {
  const _ContractSlaCard({
    required this.contract,
    required this.tickets,
    required this.onClaimSlaTap,
    required this.onRateTicketTap,
  });

  final KontrakSewaDto contract;
  final List<SlaTicketDto> tickets;
  final VoidCallback onClaimSlaTap;
  final ValueChanged<SlaTicketDto> onRateTicketTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: TeraColors.cardSurface,
        borderRadius: TeraRadius.cardBorder,
        border: Border.all(color: TeraColors.border),
        boxShadow: TeraShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                Icons.shield_outlined,
                size: 19,
                color: TeraColors.actionBlue,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Performa & Jaminan SLA',
                  style: textTheme.titleMedium?.copyWith(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          Row(
            children: <Widget>[
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: const BoxDecoration(
                    color: TeraColors.pageBackground,
                    borderRadius: TeraRadius.inputBorder,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Row(
                        children: <Widget>[
                          Icon(
                            Icons.circle,
                            size: 7,
                            color: TeraColors.success,
                          ),
                          SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              'SLA Compliance',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: TeraColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${contract.slaCompliancePersen.toStringAsFixed(1)}%',
                        style: TeraTextStyles.kpiValue(
                          fontSize: 20,
                          color: TeraColors.successDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: const BoxDecoration(
                    color: TeraColors.pageBackground,
                    borderRadius: TeraRadius.inputBorder,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Row(
                        children: <Widget>[
                          Icon(
                            Icons.circle,
                            size: 7,
                            color: TeraColors.actionBlue,
                          ),
                          SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              'Network Uptime',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: TeraColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '99.1%',
                        style: TeraTextStyles.kpiValue(
                          fontSize: 20,
                          color: TeraColors.actionBlue,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          if (tickets.isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            for (final ticket in tickets) ...<Widget>[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: const BoxDecoration(
                  color: TeraColors.warningSoft,
                  borderRadius: TeraRadius.inputBorder,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            ticket.kodeTicket,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TeraTextStyles.code(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: TeraColors.primaryNavy,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        StatusPill.fromSlaStatus(ticket.status),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      ticket.ringkasanKendala,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: TeraColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (ticket.status != SlaTicketStatus.selesai) ...<Widget>[
                      const SizedBox(height: 8),
                      Container(
                        height: 34,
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
                          onPressed: () => onRateTicketTap(ticket),
                          style: TextButton.styleFrom(
                            minimumSize: const Size(0, 34),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            backgroundColor: Colors.white,
                            foregroundColor: TeraColors.actionBlue,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          icon: const Icon(
                            Icons.star_outline_rounded,
                            size: 15,
                          ),
                          label: const Text(
                            'Beri Rating',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
          ],
          const SizedBox(height: 12),

          // Golden Rule #4: SLA claim CTA is ONLY active when contract status == aktif
          SizedBox(
            height: 44,
            child: ElevatedButton.icon(
              onPressed: contract.canClaimSla ? onClaimSlaTap : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: TeraColors.actionBlue,
                foregroundColor: Colors.white,
                disabledBackgroundColor: TeraColors.actionBlue,
                disabledForegroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
              icon: const Icon(Icons.shield_outlined, size: 18),
              label: Text(
                contract.canClaimSla
                    ? 'Laporkan Gangguan / Klaim SLA'
                    : 'Klaim SLA Hanya untuk Kontrak Aktif',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProjectInvoicesCard extends StatelessWidget {
  const _ProjectInvoicesCard({
    required this.invoices,
    required this.onPayInvoice,
    required this.onViewAllInvoices,
  });

  final List<PembayaranInvoiceDto> invoices;
  final ValueChanged<PembayaranInvoiceDto> onPayInvoice;
  final VoidCallback onViewAllInvoices;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: TeraColors.cardSurface,
        borderRadius: TeraRadius.cardBorder,
        border: Border.all(color: TeraColors.border),
        boxShadow: TeraShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Tagihan Proyek',
                  style: textTheme.titleMedium?.copyWith(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              StatusPill(
                label: '${invoices.length} Faktur',
                variant: StatusPillVariant.neutral,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (invoices.isEmpty)
            Text(
              'Belum ada tagihan proyek.',
              style: textTheme.bodySmall,
            )
          else
            for (var i = 0; i < invoices.take(2).length; i++) ...<Widget>[
              if (i > 0)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Divider(height: 1),
                ),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          invoices[i].nomorInvoice,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TeraTextStyles.code(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: TeraColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          CurrencyFormatter.format(invoices[i].totalKewajiban),
                          style: TeraTextStyles.currency(
                            fontSize: 15.5,
                            color: TeraColors.actionBlue,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  if (invoices[i].status == InvoiceStatus.belumLunas)
                    SizedBox(
                      height: 38,
                      child: ElevatedButton(
                        onPressed: () => onPayInvoice(invoices[i]),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(0, 38),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          shape: const RoundedRectangleBorder(
                            borderRadius: TeraRadius.pillBorder,
                          ),
                        ),
                        child: const Text('Bayar'),
                      ),
                    )
                  else
                    StatusPill.fromInvoiceStatus(invoices[i].status),
                ],
              ),
            ],
          const SizedBox(height: 6),

          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: onViewAllInvoices,
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 36),
                padding: const EdgeInsets.symmetric(horizontal: 6),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Flexible(
                    child: Text(
                      'Lihat Semua Faktur Proyek',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  SizedBox(width: 4),
                  Icon(Icons.arrow_forward_rounded, size: 15),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddendumHistoryCard extends StatelessWidget {
  const _AddendumHistoryCard({required this.addendums});

  final List<KontrakAddendumDto> addendums;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: TeraColors.cardSurface,
        borderRadius: TeraRadius.cardBorder,
        border: Border.all(color: TeraColors.border),
        boxShadow: TeraShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Riwayat Addendum',
                  style: textTheme.titleMedium?.copyWith(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              StatusPill(
                label: '${addendums.length} Addendum',
                variant: StatusPillVariant.neutral,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (addendums.isEmpty)
            Text('Belum ada addendum.', style: textTheme.bodySmall)
          else
            for (var i = 0; i < addendums.length; i++) ...<Widget>[
              if (i > 0)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Divider(height: 1),
                ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          addendums[i].nomorAddendum,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TeraTextStyles.code(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: TeraColors.primaryNavy,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      StatusPill(
                        label: addendums[i].status.toUpperCase(),
                        variant: addendums[i].status.toLowerCase() ==
                                'disetujui'
                            ? StatusPillVariant.outlinedSuccess
                            : StatusPillVariant.outlinedInfo,
                        compact: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    addendums[i].judul,
                    style: TeraTextStyles.cardTitle(),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    addendums[i].deskripsi,
                    style: TeraTextStyles.secondaryLabel(
                      color: TeraColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
        ],
      ),
    );
  }
}

class _ActivityLogCard extends StatelessWidget {
  const _ActivityLogCard({required this.logs});

  final List<KontrakActivityLogDto> logs;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: TeraColors.cardSurface,
        borderRadius: TeraRadius.cardBorder,
        border: Border.all(color: TeraColors.border),
        boxShadow: TeraShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                Icons.history_rounded,
                size: 19,
                color: TeraColors.primaryNavy,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Log Aktivitas Proyek',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (logs.isEmpty)
            Text('Belum ada log aktivitas tercatat.', style: textTheme.bodySmall)
          else
            for (var i = 0; i < logs.length; i++)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Column(
                    children: <Widget>[
                      Container(
                        width: 10,
                        height: 10,
                        margin: const EdgeInsets.only(top: 4),
                        decoration: BoxDecoration(
                          color: i == 0
                              ? TeraColors.success
                              : TeraColors.actionBlue,
                          shape: BoxShape.circle,
                        ),
                      ),
                      if (i < logs.length - 1)
                        Container(
                          width: 1.5,
                          height: 44,
                          color: TeraColors.border,
                        ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        bottom: i < logs.length - 1 ? 14 : 0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            DateFormatter.formatShort(logs[i].tanggal)
                                .toUpperCase(),
                            style: TeraTextStyles.code(
                              fontSize: 10.5,
                              color: TeraColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            logs[i].judul,
                            style: textTheme.titleSmall?.copyWith(fontSize: 13),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            logs[i].deskripsi,
                            style: textTheme.bodySmall?.copyWith(
                              color: TeraColors.textSecondary,
                              height: 1.35,
                            ),
                          ),
                        ],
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

class _StickyContractActionsBar extends StatelessWidget {
  const _StickyContractActionsBar({
    required this.canMutate,
    required this.onExtendTap,
    required this.onAddendumTap,
  });

  final bool canMutate;
  final VoidCallback onExtendTap;
  final VoidCallback onAddendumTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: TeraColors.cardSurface,
        border: Border(top: BorderSide(color: TeraColors.border, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 740),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: SizedBox(
                      height: 46,
                      child: OutlinedButton(
                        onPressed: canMutate ? onExtendTap : null,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                        ),
                        child: const Text(
                          'Perpanjang Sewa',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 46,
                      child: ElevatedButton(
                        onPressed: canMutate ? onAddendumTap : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: TeraColors.primaryNavy,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                        ),
                        child: const Text(
                          'Ajukan Addendum',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ExtendContractBottomSheet extends StatefulWidget {
  const _ExtendContractBottomSheet({required this.contract});

  final KontrakSewaDto contract;

  @override
  State<_ExtendContractBottomSheet> createState() =>
      _ExtendContractBottomSheetState();
}

class _ExtendContractBottomSheetState
    extends State<_ExtendContractBottomSheet> {
  static const List<int> _options = <int>[6, 12, 24, 36];
  final _notesController = TextEditingController();
  int _selectedMonths = 12;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);

    final repo = context.read<TeraRepository>();
    final rootNav = Navigator.of(context, rootNavigator: true);
    final navigator = Navigator.of(context);

    try {
      await repo.extendContract(
        idRequest: widget.contract.idRequest,
        tambahanBulan: _selectedMonths,
        catatan: _notesController.text.trim(),
      );
      if (navigator.canPop()) {
        navigator.pop(true);
      }
      if (rootNav.mounted) {
        ToastStore.showSuccess(
          rootNav.context,
          'Pengajuan perpanjangan +$_selectedMonths bulan berhasil dikirim.',
        );
      }
    } on ApiException catch (e) {
      if (rootNav.mounted) {
        ToastStore.showError(rootNav.context, e.message);
      }
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final estimatedAddition =
        widget.contract.sewaEfektifBulanan * _selectedMonths;

    return BottomSheetFrame(
      title: 'Perpanjang Sewa Kontrak',
      subtitle: widget.contract.nomorKontrak,
      titleIcon: Icons.update_rounded,
      footer: Row(
        children: <Widget>[
          Expanded(
            child: OutlinedButton(
              onPressed: _isSubmitting
                  ? null
                  : () => Navigator.of(context).pop(false),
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
                  : const Text('Kirim Perpanjangan'),
            ),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'Pilih Tambahan Durasi Sewa',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final months in _options)
                ChoiceChip(
                  label: Text('+$months Bulan'),
                  selected: _selectedMonths == months,
                  showCheckmark: false,
                  onSelected: _isSubmitting
                      ? null
                      : (_) => setState(() => _selectedMonths = months),
                  selectedColor: TeraColors.actionBlue,
                  backgroundColor: TeraColors.cardSurface,
                  side: BorderSide(
                    color: _selectedMonths == months
                        ? TeraColors.actionBlue
                        : TeraColors.border,
                  ),
                  labelStyle: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: _selectedMonths == months
                        ? Colors.white
                        : TeraColors.textPrimary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: const BoxDecoration(
              color: TeraColors.infoSoft,
              borderRadius: TeraRadius.inputBorder,
            ),
            child: Row(
              children: <Widget>[
                const Expanded(
                  child: Text(
                    'Estimasi Nilai Tambahan',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: TeraColors.primaryNavy,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  flex: 0,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      CurrencyFormatter.format(estimatedAddition),
                      maxLines: 1,
                      style: TeraTextStyles.currency(
                        fontSize: 15,
                        color: TeraColors.actionBlue,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _notesController,
            enabled: !_isSubmitting,
            minLines: 2,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'Catatan tambahan untuk Admin (opsional)...',
              fillColor: TeraColors.pageBackground,
            ),
          ),
        ],
      ),
    );
  }
}

class _AddendumRequestBottomSheet extends StatefulWidget {
  const _AddendumRequestBottomSheet({required this.contract});

  final KontrakSewaDto contract;

  @override
  State<_AddendumRequestBottomSheet> createState() =>
      _AddendumRequestBottomSheetState();
}

class _AddendumRequestBottomSheetState
    extends State<_AddendumRequestBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    setState(() => _isSubmitting = true);

    final repo = context.read<TeraRepository>();
    final rootNav = Navigator.of(context, rootNavigator: true);
    final navigator = Navigator.of(context);

    try {
      await repo.requestAddendum(
        idRequest: widget.contract.idRequest,
        judul: _titleController.text.trim(),
        deskripsi: _descController.text.trim(),
      );
      if (navigator.canPop()) {
        navigator.pop(true);
      }
      if (rootNav.mounted) {
        ToastStore.showSuccess(
          rootNav.context,
          'Pengajuan addendum kontrak ${widget.contract.nomorKontrak} berhasil dikirim.',
        );
      }
    } on ApiException catch (e) {
      if (rootNav.mounted) {
        ToastStore.showError(rootNav.context, e.message);
      }
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BottomSheetFrame(
      title: 'Ajukan Addendum Kontrak',
      subtitle: widget.contract.nomorKontrak,
      titleIcon: Icons.post_add_rounded,
      footer: Row(
        children: <Widget>[
          Expanded(
            child: OutlinedButton(
              onPressed: _isSubmitting
                  ? null
                  : () => Navigator.of(context).pop(false),
              child: const Text('Batal'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: ElevatedButton(
              onPressed: _isSubmitting ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: TeraColors.primaryNavy,
                foregroundColor: Colors.white,
              ),
              child: _isSubmitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'Kirim Pengajuan Addendum',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
            ),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              'Judul Perubahan Addendum *',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: TeraColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _titleController,
              enabled: !_isSubmitting,
              validator: (v) => (v == null || v.trim().length < 4)
                  ? 'Judul perubahan addendum wajib diisi.'
                  : null,
              decoration: const InputDecoration(
                hintText: 'Contoh: +3 Unit HT Motorola CP1660 Site Timur',
                fillColor: TeraColors.pageBackground,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Rincian Kebutuhan Perubahan *',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: TeraColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _descController,
              enabled: !_isSubmitting,
              minLines: 3,
              maxLines: 4,
              validator: (v) => (v == null || v.trim().length < 8)
                  ? 'Rincian perubahan wajib diisi minimal 8 karakter.'
                  : null,
              decoration: const InputDecoration(
                hintText:
                    'Jelaskan penambahan/pengurangan unit, perubahan lokasi site, atau penyesuaian frekuensi...',
                fillColor: TeraColors.pageBackground,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
