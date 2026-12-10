import 'package:flutter/material.dart';
import 'constants/app_colors.dart';
import 'models/catalog_cart_state.dart';
import 'screens/cart_screen.dart';
import 'screens/unit_catalog_screen.dart';
import 'widgets/flash_toast.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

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
      home: const MainNavigationShell(),
    );
  }
}

/// Shell 5 tab identik dengan branch `origin/marta` (Beranda, Unit, Keranjang, Angsuran, Riwayat).
/// Di branch `hafizh`, tab default langsung dibuka ke Tab 1 (Unit) dan tab modul lain berupa placeholder ringan.
class MainNavigationShell extends StatefulWidget {
  const MainNavigationShell({super.key});

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  // Default langsung ke tab 1 (Unit / Katalog) agar fitur Modul 3 langsung tampil saat dijalankan
  int _currentIndex = 1;

  void _switchTab(int index) {
    if (_currentIndex == index) return;
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: CatalogCartState.instance,
      builder: (context, _) {
        final state = CatalogCartState.instance;

        return Scaffold(
          body: IndexedStack(
            index: _currentIndex,
            children: [
              // Tab 0: Beranda (placeholder — akan diisi HomeScreen dari branch marta saat merge)
              _buildModulePlaceholder(
                title: 'Beranda Pelanggan',
                subtitle:
                    'Halaman Beranda berasal dari branch marta dan akan tersambung otomatis saat merge.',
                icon: Icons.home_rounded,
              ),

              // Tab 1: Unit (Modul 3 — Hafizh)
              UnitCatalogScreen(onOpenCart: () => _switchTab(2)),

              // Tab 2: Keranjang (Modul 3 — Hafizh)
              CartScreen(onExploreCatalog: () => _switchTab(1)),

              // Tab 3: Angsuran (placeholder — modul anggota tim lain)
              _buildModulePlaceholder(
                title: 'Tagihan & Angsuran',
                subtitle:
                    'Modul daftar invoice aktif dan konfirmasi pembayaran dari anggota tim.',
                icon: Icons.account_balance_wallet_outlined,
              ),

              // Tab 4: Riwayat (placeholder — modul anggota tim lain)
              _buildModulePlaceholder(
                title: 'Riwayat Kontrak & Transaksi',
                subtitle:
                    'Modul riwayat penyewaan selesai dan arsip kontrak dari anggota tim.',
                icon: Icons.history_rounded,
              ),
            ],
          ),
          bottomNavigationBar: _buildBottomNavBar(state),
        );
      },
    );
  }

  // Menu navigasi bawah (5 tab utama identik branch marta)
  Widget _buildBottomNavBar(CatalogCartState state) {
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
            icon: _buildCartNavIcon(state.cartCount, active: false),
            activeIcon: _buildCartNavIcon(state.cartCount, active: true),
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

  // Ikon keranjang + badge merah identik branch marta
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

  // Tampilan placeholder ringan untuk tab modul anggota tim lain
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
                      _switchTab(1);
                      showFlashToast(context, 'Kembali ke Katalog Unit');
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
                      'Kembali ke Katalog Unit',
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
