import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'constants/app_colors.dart';
import 'core/api/mock_tera_repository.dart';
import 'core/api/nestjs_tera_repository.dart';
import 'core/api/supabase_tera_repository.dart';
import 'core/api/tera_repository.dart';
import 'core/config/api_config.dart';
import 'core/config/supabase_config.dart';
import 'core/router/app_router.dart';
import 'core/state/auth_store.dart';
import 'core/state/badge_store.dart';
import 'core/state/company_store.dart';
import 'core/state/tera_sync_service.dart';
import 'core/theme/tera_theme.dart';
import 'features/billing_contracts_sla/history_sla_screen.dart';
import 'features/billing_contracts_sla/installments_screen.dart';
import 'models/app_state.dart';
import 'models/catalog_cart_state.dart';
import 'screens/cart_screen.dart';
import 'screens/home_screen.dart';
import 'screens/unit_catalog_screen.dart';
import 'shared/widgets/tera_curved_bottom_nav_bar.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final TeraRepository repository;
  if (ApiConfig.useSupabaseBackend) {
    await Supabase.initialize(
      url: SupabaseConfig.url,
      publishableKey: SupabaseConfig.publishableKey,
    );
    repository = SupabaseTeraRepository();
  } else {
    repository = NestJsTeraRepository();
  }

  runApp(TeraApp(repository: repository));
}

/// Alias preserved for compatibility with widget tests referencing `MyApp`.
typedef MyApp = TeraApp;

/// Unified root widget integrating Modul 1 (Auth), Modul 2 (Beranda & Profil),
/// Modul 3 (Katalog & Keranjang), and Modul 4 (Angsuran, Riwayat & SLA, Detail Kontrak).
class TeraApp extends StatefulWidget {
  const TeraApp({
    super.key,
    this.initialRoute = AppRoutes.splash,
    this.repository,
  });

  final String initialRoute;
  final TeraRepository? repository;

  @override
  State<TeraApp> createState() => _TeraAppState();
}

class _TeraAppState extends State<TeraApp> {
  late final TeraRepository _repository;
  late final CompanyStore _companyStore;
  late final BadgeStore _badgeStore;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? MockTeraRepository();
    _companyStore = CompanyStore(repository: _repository);
    _badgeStore = BadgeStore(repository: _repository);
    _bootstrapModule4Stores();
  }

  Future<void> _bootstrapModule4Stores() async {
    if (_repository.isLiveBackend) {
      final restored = await _repository.tryRestoreSession();
      if (!mounted || restored == null) return;
      await TeraSyncService.hydrateAll(
        repository: _repository,
        companyStore: _companyStore,
        badgeStore: _badgeStore,
        session: restored,
      );
      return;
    }

    final session = await _repository.getCurrentSession();
    if (!mounted) return;
    _companyStore.hydrateFromSession(session);
    final activeId = _companyStore.activePelanggan?.idPelanggan ?? 101;
    final summary = await _badgeStore.syncForCompany(activeId);
    if (!mounted) return;
    _companyStore.setHasActiveUnpaidBills(summary.unpaidInvoiceCount > 0);
  }

  @override
  void dispose() {
    _badgeStore.dispose();
    _companyStore.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: <SingleChildWidget>[
        // Modul 4 data & state providers alongside Modul 1-3 state singletons
        Provider<TeraRepository>.value(value: _repository),
        ChangeNotifierProvider<AuthStore>.value(value: AuthStore.instance),
        ChangeNotifierProvider<CompanyStore>.value(value: _companyStore),
        ChangeNotifierProvider<BadgeStore>.value(value: _badgeStore),
        ChangeNotifierProvider<AppState>.value(value: AppState.instance),
        ChangeNotifierProvider<CatalogCartState>.value(
          value: CatalogCartState.instance,
        ),
      ],
      child: MaterialApp(
        title: 'TERA Portal Klien',
        debugShowCheckedModeBanner: false,
        scrollBehavior: const _TeraScrollBehavior(),
        theme: TeraTheme.lightTheme,
        initialRoute: widget.initialRoute,
        onGenerateRoute: AppRouter.onGenerateRoute,
      ),
    );
  }
}

/// Enables mouse, trackpad, stylus, and touch dragging on every PageView &
/// horizontal carousel across Web, Desktop, and Mobile.
class _TeraScrollBehavior extends MaterialScrollBehavior {
  const _TeraScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => <PointerDeviceKind>{
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.stylus,
    PointerDeviceKind.unknown,
  };
}

/// Shell 5 tab utama: Beranda (Modul 2), Unit & Keranjang (Modul 3),
/// Angsuran & Riwayat/SLA (Modul 4).
class MainNavigationShell extends StatefulWidget {
  const MainNavigationShell({
    super.key,
    this.initialIndex = 0,
    this.initialInstallmentStatus,
    this.initialPayInvoiceId,
    this.initialHistoryStatus,
    this.initialHistorySection,
    this.initialOpenSlaModal = false,
  });

  final int initialIndex;
  final String? initialInstallmentStatus;
  final int? initialPayInvoiceId;
  final String? initialHistoryStatus;
  final String? initialHistorySection;
  final bool initialOpenSlaModal;

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, 4);
  }

  void _switchTab(int index) {
    final normalized = index.clamp(0, 4);
    if (_currentIndex == normalized) return;
    setState(() => _currentIndex = normalized);
  }

  @override
  Widget build(BuildContext context) {
    final badgeStore = context.watch<BadgeStore>();

    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[
        AppState.instance,
        CatalogCartState.instance,
      ]),
      builder: (context, _) {
        final cartCount = CatalogCartState.instance.cartCount;

        return Scaffold(
          backgroundColor: AppColors.scaffoldBg,
          extendBody: true,
          body: IndexedStack(
            index: _currentIndex,
            children: <Widget>[
              // Tab 0: Beranda (Modul 2)
              HomeScreen(onSwitchTab: _switchTab),

              // Tab 1: Unit / Katalog Perangkat (Modul 3)
              UnitCatalogScreen(onOpenCart: () => _switchTab(2)),

              // Tab 2: Keranjang Sewa & Pengajuan B2B (Modul 3)
              CartScreen(onExploreCatalog: () => _switchTab(1)),

              // Tab 3: Angsuran & Tagihan (Modul 4)
              InstallmentsScreen(
                initialStatus: widget.initialInstallmentStatus,
                initialPayInvoiceId: widget.initialPayInvoiceId,
              ),

              // Tab 4: Riwayat & Layanan SLA (Modul 4)
              HistorySlaScreen(
                initialStatus: widget.initialHistoryStatus,
                section: widget.initialHistorySection,
                openSlaModal: widget.initialOpenSlaModal,
              ),
            ],
          ),
          bottomNavigationBar: TeraCurvedBottomNavBar(
            currentIndex: _currentIndex,
            onTap: _switchTab,
            canvasBackgroundColor: Colors.transparent,
            items: <TeraNavBarItem>[
              const TeraNavBarItem(
                label: 'Beranda',
                icon: Icons.home_outlined,
                activeIcon: Icons.home_rounded,
              ),
              const TeraNavBarItem(
                label: 'Unit',
                icon: Icons.cell_tower_outlined,
                activeIcon: Icons.cell_tower_rounded,
              ),
              TeraNavBarItem(
                label: 'Keranjang',
                icon: Icons.shopping_cart_outlined,
                activeIcon: Icons.shopping_cart_rounded,
                badgeCount: cartCount,
              ),
              TeraNavBarItem(
                label: 'Angsuran',
                icon: Icons.account_balance_wallet_outlined,
                activeIcon: Icons.account_balance_wallet_rounded,
                badgeCount: badgeStore.unpaidInvoiceCount,
              ),
              const TeraNavBarItem(
                label: 'Riwayat',
                icon: Icons.history_rounded,
                activeIcon: Icons.history_rounded,
              ),
            ],
          ),
        );
      },
    );
  }
}
