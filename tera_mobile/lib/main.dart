import 'package:flutter/material.dart';
import 'constants/app_colors.dart';
import 'core/router/app_router.dart';
import 'models/app_state.dart';
import 'models/catalog_cart_state.dart';
import 'screens/cart_screen.dart';
import 'screens/home_screen.dart';
import 'screens/unit_catalog_screen.dart';
import 'widgets/app_dialogs.dart';

void main() {
  runApp(const TeraApp());
}

/// Root aplikasi gabungan TERA Mobile Client Portal.
/// Alur: Splash & Auth (Modul 1) -> MainNavigationShell (Modul 2 + Modul 3 + Placeholder Modul 4).
class TeraApp extends StatelessWidget {
  const TeraApp({
    super.key,
    this.initialRoute = AppRoutes.splash,
  });

  final String initialRoute;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TERA Client Portal',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primaryBlue),
        scaffoldBackgroundColor: AppColors.scaffoldBg,
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.scaffoldBg,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
          scrolledUnderElevation: 0,
        ),
      ),
      initialRoute: initialRoute,
      onGenerateRoute: AppRouter.onGenerateRoute,
    );
  }
}

/// Navigasi utama 5 tab Portal Klien TERA.
class MainNavigationShell extends StatefulWidget {
  const MainNavigationShell({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  void _switchTab(int index) {
    if (_currentIndex == index) return;
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        AppState.instance,
        CatalogCartState.instance,
      ]),
      builder: (context, _) {
        final cartCount = CatalogCartState.instance.cartCount;

        return Scaffold(
          body: IndexedStack(
            index: _currentIndex,
            children: [
              // Tab 0: Beranda (Modul 2 — Marta)
              HomeScreen(onSwitchTab: _switchTab),

              // Tab 1: Unit / Katalog (Modul 3 — Hafizh)
              UnitCatalogScreen(onOpenCart: () => _switchTab(2)),

              // Tab 2: Keranjang Sewa (Modul 3 — Hafizh)
              CartScreen(onExploreCatalog: () => _switchTab(1)),

              // Tab 3: Angsuran (Placeholder — Modul 4)
              _buildModulePlaceholder(
                title: 'Tagihan & Angsuran',
                subtitle:
                    'Modul daftar invoice aktif dan konfirmasi pembayaran sedang diselesaikan.',
                icon: Icons.account_balance_wallet_outlined,
              ),

              // Tab 4: Riwayat (Placeholder — Modul 4)
              _buildModulePlaceholder(
                title: 'Riwayat Kontrak & Transaksi',
                subtitle:
                    'Modul riwayat penyewaan selesai dan arsip kontrak sedang diselesaikan.',
                icon: Icons.history_rounded,
              ),
            ],
          ),
          bottomNavigationBar: _buildBottomNavBar(cartCount),
        );
      },
    );
  }

  Widget _buildBottomNavBar(int cartCount) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _switchTab,
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        elevation: 0,
        selectedItemColor: AppColors.primaryBlue,
        unselectedItemColor: AppColors.textMuted,
        selectedFontSize: 11,
        unselectedFontSize: 11,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold),
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.cell_tower_rounded),
            label: 'Unit',
          ),
          BottomNavigationBarItem(
            icon: _buildCartNavIcon(cartCount, active: false),
            activeIcon: _buildCartNavIcon(cartCount, active: true),
            label: 'Keranjang',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.account_balance_wallet_outlined),
            activeIcon: Icon(Icons.account_balance_wallet_rounded),
            label: 'Angsuran',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.history_rounded),
            label: 'Riwayat',
          ),
        ],
      ),
    );
  }

  Widget _buildCartNavIcon(int cartCount, {required bool active}) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Icon(
          active ? Icons.shopping_cart_rounded : Icons.shopping_cart_outlined,
        ),
        if (cartCount > 0)
          Positioned(
            top: -5,
            right: -9,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
              decoration: BoxDecoration(
                color: AppColors.redDanger,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              child: Text(
                '$cartCount',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildModulePlaceholder({
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: AppBar(
        backgroundColor: AppColors.scaffoldBg,
        foregroundColor: AppColors.textPrimary,
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            letterSpacing: -0.3,
          ),
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.border),
              boxShadow: AppColors.cardShadow,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueSoft,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Icon(icon, size: 36, color: AppColors.primaryBlue),
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 44,
                  child: ElevatedButton(
                    onPressed: () {
                      _switchTab(0);
                      showFlashToast(context, 'Kembali ke Beranda');
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Kembali ke Beranda',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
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
