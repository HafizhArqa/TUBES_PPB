import 'package:flutter/material.dart';
import 'constants/app_colors.dart';
import 'models/catalog_cart_state.dart';
import 'screens/cart_screen.dart';
import 'screens/unit_catalog_screen.dart';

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
      home: const CatalogCartShell(),
    );
  }
}

/// Navigasi utama khusus Modul 3 (Unit / Katalog dan Keranjang Sewa)
/// dengan gaya BottomNavigationBar seragam branch `marta`.
class CatalogCartShell extends StatefulWidget {
  const CatalogCartShell({super.key});

  @override
  State<CatalogCartShell> createState() => _CatalogCartShellState();
}

class _CatalogCartShellState extends State<CatalogCartShell> {
  int _currentIndex = 0;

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
              // 0: Unit / Katalog Perangkat
              UnitCatalogScreen(onOpenCart: () => _switchTab(1)),

              // 1: Keranjang Sewa & Pengajuan B2B
              CartScreen(onExploreCatalog: () => _switchTab(0)),
            ],
          ),
          bottomNavigationBar: _buildBottomNavBar(state),
        );
      },
    );
  }

  // Gaya BottomNavigationBar identik dengan branch `marta`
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
            icon: Icon(Icons.cell_tower_rounded),
            label: 'Unit',
          ),
          BottomNavigationBarItem(
            icon: _buildCartNavIcon(state.cartCount, active: false),
            activeIcon: _buildCartNavIcon(state.cartCount, active: true),
            label: 'Keranjang',
          ),
        ],
      ),
    );
  }

  // Ikon keranjang + badge merah identik dengan branch `marta`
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
}
