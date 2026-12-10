import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tera_mobile/main.dart';
import 'package:tera_mobile/models/cart_models.dart';
import 'package:tera_mobile/models/catalog_cart_state.dart';
import 'package:tera_mobile/screens/cart_screen.dart';
import 'package:tera_mobile/screens/unit_catalog_screen.dart';

void main() {
  setUp(() {
    CatalogCartState.instance.resetDefaults();
  });

  testWidgets('Modul 3 renders exact Marta AppBar & 5-tab navbar (default Unit)', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    // AppBar persis branch marta (nama PIC + bell notifikasi)
    expect(find.text('Jack Karabiner'), findsOneWidget);
    expect(find.byIcon(Icons.notifications_none_rounded), findsOneWidget);

    // Default terbuka di tab Unit (tanpa Favorit & tanpa Rekomendasi B2B)
    expect(find.text('Perangkat Siap Sewa'), findsOneWidget);
    expect(find.text('12 model'), findsOneWidget);
    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Unit'), findsOneWidget);
    expect(find.text('Keranjang'), findsOneWidget);
    expect(find.text('Angsuran'), findsOneWidget);
    expect(find.text('Riwayat'), findsOneWidget);
    expect(find.text('Favorit'), findsNothing);
    expect(find.text('Rekomendasi B2B'), findsNothing);

    // Pindah ke tab Keranjang
    await tester.tap(find.text('Keranjang'));
    await tester.pumpAndSettle();
    expect(find.text('Keranjang Sewa'), findsOneWidget);
    expect(find.text('Rp 71.400.000'), findsOneWidget);
    expect(find.text('Otomatis dari Profil Akun'), findsOneWidget);
    expect(find.text('+ Daftar PT Baru'), findsNothing);
  });

  testWidgets('Catalog supports search, category filter, and Detail Screen', (
    WidgetTester tester,
  ) async {
    var openedCart = false;
    await tester.pumpWidget(
      MaterialApp(
        home: UnitCatalogScreen(onOpenCart: () => openedCart = true),
      ),
    );

    expect(find.text('12 model'), findsOneWidget);

    // Filter kategori Repeater (3 model)
    await tester.tap(find.text('Repeater').first);
    await tester.pumpAndSettle();
    expect(find.text('3 model'), findsOneWidget);
    expect(find.text('Repeater Hytera RD988S UHF'), findsOneWidget);

    // Kembali ke Semua & cari "Icom"
    await tester.tap(find.text('Semua').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Icom');
    await tester.pumpAndSettle();
    expect(find.text('2 model'), findsOneWidget);

    // Buka halaman Detail Perangkat full-page
    await tester.tap(find.text('Radio Rig Icom IC-2300H VHF').first);
    await tester.pumpAndSettle();
    expect(find.text('Detail Perangkat'), findsOneWidget);
    expect(find.text('Tambah ke Keranjang'), findsOneWidget);

    // Tambah ke keranjang -> otomatis memicu callback ke Keranjang
    final beforeModels = CatalogCartState.instance.cartCount;
    await tester.tap(find.text('Tambah ke Keranjang'));
    await tester.pumpAndSettle();
    expect(CatalogCartState.instance.cartCount, beforeModels + 1);
    expect(openedCart, isTrue);

    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('Cart horizontal controls work & submits RFQ cleanly', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: CartScreen(onExploreCatalog: () {}),
      ),
    );

    // Default: 5x 450rb + 2x 1.85jt = 5.95jt/bln * 12 = Rp 71.400.000
    expect(find.text('Rp 71.400.000'), findsOneWidget);
    expect(find.text('PT Karya Nusantara Mandiri'), findsOneWidget);

    // Tambah +1 item pertama (CP1660 jadi 6 -> Rp 76.800.000)
    await tester.tap(find.byIcon(Icons.add_rounded).at(1));
    await tester.pumpAndSettle();
    expect(find.text('Rp 76.800.000'), findsOneWidget);

    // Kurangi -1 kembali ke 5 (Rp 71.400.000)
    await tester.tap(find.byIcon(Icons.remove_rounded).first);
    await tester.pumpAndSettle();
    expect(find.text('Rp 71.400.000'), findsOneWidget);

    // Ubah ke Beli Lepas: 5x 4.25jt + 2x 28.5jt = Rp 78.250.000
    await tester.ensureVisible(find.text('Beli Lepas'));
    await tester.tap(find.text('Beli Lepas'));
    await tester.pumpAndSettle();
    expect(find.text('Rp 78.250.000'), findsOneWidget);

    // Kembali ke Kontrak Sewa & submit
    await tester.tap(find.text('Kontrak Sewa'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kirim Pengajuan'));
    await tester.pumpAndSettle();

    expect(CatalogCartState.instance.cartCount, 0);
    expect(CatalogCartState.instance.submittedRequests.length, 1);
    expect(
      CatalogCartState.instance.submittedRequests.first.scheme,
      TransactionScheme.kontrakSewa,
    );
    expect(find.text('Pengajuan Berhasil Dikirim!'), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('Cart guards submission when registered B2B profile incomplete', (
    WidgetTester tester,
  ) async {
    CatalogCartState.instance.updateRegisteredCompany(
      namaPerusahaan: 'PT Karya Nusantara Mandiri',
      npwp: '',
      telepon: '(021) 5299-4400',
      alamat: '',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: CartScreen(onExploreCatalog: () {}),
      ),
    );

    expect(find.text('Kelengkapan Profil B2B Dibutuhkan'), findsOneWidget);

    await tester.tap(find.text('Kirim Pengajuan'));
    await tester.pumpAndSettle();
    expect(find.text('Profil Perusahaan Belum Lengkap'), findsOneWidget);
    expect(CatalogCartState.instance.submittedRequests, isEmpty);
  });

  testWidgets('Catalog & Cart render cleanly on 360x780 viewport', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    expect(find.text('Unit Siap Deploy & Terkalibrasi'), findsOneWidget);

    await tester.tap(find.text('Keranjang'));
    await tester.pumpAndSettle();
    expect(find.text('Kirim Pengajuan'), findsOneWidget);
  });
}
