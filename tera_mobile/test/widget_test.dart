import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tera_mobile/main.dart';
import 'package:tera_mobile/models/app_state.dart';
import 'package:tera_mobile/models/cart_models.dart';
import 'package:tera_mobile/screens/cart_screen.dart';
import 'package:tera_mobile/screens/unit_catalog_screen.dart';

void main() {
  setUp(() {
    AppState.instance.resetCatalogCartDefaults();
  });

  testWidgets('App shell renders 5 tabs and navigates to Unit & Keranjang', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Unit'), findsOneWidget);
    expect(find.text('Keranjang'), findsOneWidget);
    expect(find.text('Angsuran'), findsOneWidget);
    expect(find.text('Riwayat'), findsOneWidget);

    // Pindah ke Tab 1 (Unit / Katalog)
    await tester.tap(find.text('Unit'));
    await tester.pumpAndSettle();
    expect(find.text('2 model (7 unit) di keranjang'), findsOneWidget);
    expect(find.text('Radio HT Motorola CP1660 UHF'), findsOneWidget);

    // Pindah ke Tab 2 (Keranjang Sewa)
    await tester.tap(find.text('Keranjang'));
    await tester.pumpAndSettle();
    expect(find.text('Keranjang Sewa (2 Model)'), findsOneWidget);
    expect(find.text('Rp 71.400.000'), findsOneWidget);
  });

  testWidgets('Catalog supports search, category filter, and adding to cart', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: UnitCatalogScreen(onSwitchTab: (_) {}),
      ),
    );

    // Default menampilkan 12 model siap sewa
    expect(find.textContaining('12 model'), findsOneWidget);

    // Filter kategori Repeater (3 model)
    await tester.tap(find.text('Repeater').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('3 model'), findsOneWidget);
    expect(find.text('Repeater Hytera RD988S UHF'), findsOneWidget);

    // Kembali ke Semua lalu cari "Icom"
    await tester.tap(find.text('Semua').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Icom');
    await tester.pumpAndSettle();
    expect(find.textContaining('Menampilkan 2 model'), findsOneWidget);
    expect(find.text('Radio Rig Icom IC-2300H VHF'), findsOneWidget);

    // Tambah unit Icom ke keranjang -> jumlah model jadi 3
    final beforeModels = AppState.instance.cartCount;
    await tester.tap(find.byIcon(Icons.add_shopping_cart_rounded).first);
    await tester.pump();
    expect(AppState.instance.cartCount, beforeModels + 1);

    // Biarkan timer toast selesai agar tidak ada pending timer
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('Cart calculates total, toggles Beli Lepas, and submits RFQ', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: CartScreen(onSwitchTab: (_) {}),
      ),
    );

    // Default: 5x 450.000 + 2x 1.850.000 = 5.950.000/bln * 12 = Rp 71.400.000
    expect(find.text('Rp 71.400.000'), findsOneWidget);
    expect(find.text('B2B Verified'), findsOneWidget);

    // Ubah ke Beli Lepas: 5x 4.250.000 + 2x 28.500.000 = 78.250.000
    await tester.ensureVisible(find.text('Beli Lepas'));
    await tester.tap(find.text('Beli Lepas'));
    await tester.pumpAndSettle();
    expect(find.text('Rp 78.250.000'), findsOneWidget);

    // Kembali ke Kontrak Sewa
    await tester.tap(find.text('Kontrak Sewa'));
    await tester.pumpAndSettle();
    expect(find.text('Rp 71.400.000'), findsOneWidget);

    // Submit pengajuan
    await tester.tap(find.text('Kirim Pengajuan'));
    await tester.pumpAndSettle();

    // Keranjang kosong dan record pengajuan tersimpan
    expect(AppState.instance.cartCount, 0);
    expect(AppState.instance.submittedRequests.length, 1);
    expect(
      AppState.instance.submittedRequests.first.scheme,
      TransactionScheme.kontrakSewa,
    );
    expect(find.text('Pengajuan Berhasil Dikirim!'), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('Cart blocks submission when active B2B company is incomplete', (
    WidgetTester tester,
  ) async {
    AppState.instance.switchCompany('PLG-002'); // CV Nusantara (NPWP kosong)

    await tester.pumpWidget(
      MaterialApp(
        home: CartScreen(onSwitchTab: (_) {}),
      ),
    );

    expect(find.text('Kelengkapan Profil B2B Dibutuhkan'), findsOneWidget);

    await tester.tap(find.text('Kirim Pengajuan'));
    await tester.pumpAndSettle();

    expect(find.text('Profil Perusahaan Belum Lengkap'), findsOneWidget);
    expect(AppState.instance.submittedRequests, isEmpty);
    expect(AppState.instance.cartCount, 2);
  });

  testWidgets('Catalog & Cart render cleanly on narrow 360x780 viewport', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var switchedToTab = -1;
    await tester.pumpWidget(
      MaterialApp(
        home: UnitCatalogScreen(onSwitchTab: (i) => switchedToTab = i),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Unit Siap Deploy & Terkalibrasi'), findsOneWidget);

    // Buka detail bottom sheet & scroll ke Simulasi Estimasi Sewa
    await tester.tap(find.text('Radio HT Motorola CP1660 UHF'));
    await tester.pumpAndSettle();
    expect(find.text('Tarif Kontrak Sewa'), findsOneWidget);

    final sheetList = find.descendant(
      of: find.byType(DraggableScrollableSheet),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.text('Simulasi Estimasi Sewa'),
      180,
      scrollable: sheetList.first,
    );
    expect(find.text('Simulasi Estimasi Sewa'), findsOneWidget);

    await tester.tap(find.text('Sewa Sekarang'));
    await tester.pumpAndSettle();
    expect(switchedToTab, 2);

    // Uji render CartScreen pada viewport sempit 360x780 tanpa overflow
    // CP1660 bertambah +1 (menjadi 6x 450rb + 2x 1.85jt = 6.4jt/bln * 12 = 76.8jt)
    await tester.pumpWidget(
      MaterialApp(
        home: CartScreen(onSwitchTab: (_) {}),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Kirim Pengajuan'), findsOneWidget);
    expect(find.text('Rp 76.800.000'), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
  });
}
