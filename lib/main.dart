import 'package:flutter/material.dart';

import 'core/theme/tera_theme.dart';
import 'features/billing_contracts_sla/data/mock_billing_repository.dart';
import 'features/billing_contracts_sla/screens/contract_detail_screen.dart';
import 'features/billing_contracts_sla/screens/history_sla_screen.dart';
import 'features/billing_contracts_sla/screens/installments_screen.dart';

void main() {
  runApp(const TeraSandboxApp());
}

class TeraSandboxApp extends StatelessWidget {
  const TeraSandboxApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TERA Mobile — Billing Sandbox',
      debugShowCheckedModeBanner: false,
      theme: TeraTheme.lightTheme,
      home: const SandboxShell(),
    );
  }
}

class SandboxShell extends StatefulWidget {
  const SandboxShell({super.key});

  @override
  State<SandboxShell> createState() => _SandboxShellState();
}

class _SandboxShellState extends State<SandboxShell> {
  int _index = 0;
  String? _pendingPayInvoiceId;
  int _installmentsKeyVersion = 0;

  void _openContractDetail(String idRequest) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (routeContext) => ContractDetailScreen(
          idRequest: idRequest,
          onNavigateToInstallments: (payInvoiceId) {
            Navigator.of(routeContext).pop();
            if (!mounted) return;
            setState(() {
              _index = 0;
              _pendingPayInvoiceId = payInvoiceId;
              if (payInvoiceId != null) {
                _installmentsKeyVersion++;
              }
            });
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: TeraColors.navy,
        foregroundColor: Colors.white,
        title: const Text(
          'PORTAL KLIEN • PT Utama Telekomindo',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      body: IndexedStack(
        index: _index,
        children: [
          InstallmentsScreen(
            key: ValueKey('installments_$_installmentsKeyVersion'),
            initialPayInvoiceId: _pendingPayInvoiceId,
          ),
          HistorySlaScreen(
            onOpenContractDetail: _openContractDetail,
          ),
        ],
      ),
      bottomNavigationBar: ListenableBuilder(
        listenable: MockBillingRepository.instance,
        builder: (context, _) {
          final unpaid = MockBillingRepository.instance.unpaidInvoiceCount;
          return BottomNavigationBar(
            currentIndex: _index,
            onTap: (i) => setState(() => _index = i),
            backgroundColor: TeraColors.surface,
            selectedItemColor: TeraColors.blue,
            unselectedItemColor: TeraColors.textMuted,
            type: BottomNavigationBarType.fixed,
            items: [
              BottomNavigationBarItem(
                icon: Badge(
                  isLabelVisible: unpaid > 0,
                  label: Text(
                    '$unpaid',
                    style: TeraTheme.tabularNumber.copyWith(fontSize: 10),
                  ),
                  child: const Icon(Icons.receipt_long_outlined),
                ),
                label: 'Angsuran',
              ),
              const BottomNavigationBarItem(
                icon: Icon(Icons.history),
                label: 'Riwayat & SLA',
              ),
            ],
          );
        },
      ),
    );
  }
}
