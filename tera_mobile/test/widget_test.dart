import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tera_mobile/core/router/app_router.dart';
import 'package:tera_mobile/core/state/auth_store.dart';
import 'package:tera_mobile/core/state/toast_store.dart';
import 'package:tera_mobile/core/theme/tera_theme.dart';
import 'package:tera_mobile/features/auth/screens/splash_screen.dart';
import 'package:tera_mobile/main.dart';
import 'package:tera_mobile/models/cart_models.dart';
import 'package:tera_mobile/models/catalog_cart_state.dart';
import 'package:tera_mobile/screens/cart_screen.dart';
import 'package:tera_mobile/screens/unit_catalog_screen.dart';

void main() {
  setUp(() {
    ToastStore.dismiss();
    AuthStore.instance.logout();
    CatalogCartState.instance.resetDefaults();
  });

  tearDown(() {
    ToastStore.dismiss();
  });

  // ---- Modul 1: Auth & Onboarding Tests ----
  testWidgets('Splash screen renders brand and navigates to Login', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: TeraTheme.lightTheme,
        onGenerateRoute: AppRouter.onGenerateRoute,
        home: const SplashScreen(
          splashDuration: Duration(milliseconds: 300),
        ),
      ),
    );

    expect(find.text('TERA'), findsOneWidget);
    expect(find.text('PT Utama Telekomindo'), findsOneWidget);
    expect(
      find.text('Penyewaan Perangkat Radio &\nJaringan Enterprise'),
      findsOneWidget,
    );

    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(find.text('Masuk Akun'), findsOneWidget);
    expect(find.text('Masuk Sekarang'), findsOneWidget);
  });

  testWidgets('Login validates empty fields and navigates to Register & Forgot', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const TeraApp(initialRoute: AppRoutes.login),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Masuk Sekarang'));
    await tester.tap(find.text('Masuk Sekarang'));
    await tester.pumpAndSettle();

    expect(find.text('Email perusahaan wajib diisi'), findsOneWidget);
    expect(find.text('Kata sandi wajib diisi'), findsOneWidget);

    await tester.ensureVisible(find.text('Lupa Kata Sandi?'));
    await tester.tap(find.text('Lupa Kata Sandi?'));
    await tester.pumpAndSettle();

    expect(find.text('Lupa Kata Sandi?'), findsOneWidget);
    expect(find.text('Atur ulang kata sandi akun Anda.'), findsOneWidget);

    await tester.ensureVisible(find.text('Kembali ke Halaman Masuk'));
    await tester.tap(find.text('Kembali ke Halaman Masuk'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Daftar Akun Baru'));
    await tester.tap(find.text('Daftar Akun Baru'));
    await tester.pumpAndSettle();

    expect(find.text('Daftar Akun'), findsOneWidget);
    expect(find.text('Buat akun mitra resmi TERA'), findsOneWidget);
  });

  testWidgets('Register -> Verify OTP -> Unified Home Shell end-to-end flow', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const TeraApp(initialRoute: AppRoutes.register),
    );
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(6));

    await tester.enterText(fields.at(0), 'Jack Karabiner');
    await tester.enterText(fields.at(1), 'PT Karya Nusantara Mandiri');
    await tester.enterText(fields.at(2), 'jack.karabiner@karyanusantara.co.id');
    await tester.enterText(fields.at(3), '81234567890');
    await tester.enterText(fields.at(4), 'TeraAman2025');
    await tester.enterText(fields.at(5), 'TeraAman2025');

    final checkbox = find.byType(Checkbox);
    await tester.ensureVisible(checkbox);
    await tester.tap(checkbox);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Daftar Sekarang'));
    await tester.tap(find.text('Daftar Sekarang'));
    await tester.pump(const Duration(milliseconds: 650));
    await tester.pumpAndSettle();

    expect(find.text('Verifikasi Kode OTP'), findsOneWidget);
    expect(find.text('jack.karabiner@karyanusantara.co.id'), findsOneWidget);

    final otpBoxes = find.byType(TextField);
    expect(otpBoxes, findsNWidgets(8));
    const digits = ['8', '4', '2', '9', '1', '0', '5', '7'];
    for (var i = 0; i < 8; i++) {
      await tester.enterText(otpBoxes.at(i), digits[i]);
    }
    await tester.pumpAndSettle();

    ScaffoldMessenger.of(
      tester.element(find.byType(Scaffold)),
    ).hideCurrentSnackBar();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Verifikasi & Masuk'));
    await tester.tap(find.text('Verifikasi & Masuk'));
    await tester.pump(const Duration(milliseconds: 650));
    await tester.pumpAndSettle();

    expect(AuthStore.instance.isAuthenticated, isTrue);
    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Angsuran'), findsOneWidget);
    expect(find.text('Riwayat'), findsOneWidget);
  });

  testWidgets('Forgot Password -> OTP Reset -> Reset Password -> Login flow', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const TeraApp(initialRoute: AppRoutes.forgotPassword),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).first,
      'jack.karabiner@karyanusantara.co.id',
    );
    await tester.ensureVisible(find.text('Kirim Tautan Atur Ulang'));
    await tester.tap(find.text('Kirim Tautan Atur Ulang'));
    await tester.pump(const Duration(milliseconds: 650));
    await tester.pumpAndSettle();

    expect(find.text('Verifikasi Kode OTP'), findsOneWidget);
    expect(find.text('Verifikasi & Atur Sandi'), findsOneWidget);

    final otpBoxes = find.byType(TextField);
    for (var i = 0; i < 8; i++) {
      await tester.enterText(otpBoxes.at(i), '${i + 1}');
    }
    await tester.pumpAndSettle();

    ScaffoldMessenger.of(
      tester.element(find.byType(Scaffold)),
    ).hideCurrentSnackBar();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Verifikasi & Atur Sandi'));
    await tester.tap(find.text('Verifikasi & Atur Sandi'));
    await tester.pump(const Duration(milliseconds: 650));
    await tester.pumpAndSettle();

    expect(find.text('Atur Sandi Baru'), findsOneWidget);

    final passwordFields = find.byType(TextFormField);
    await tester.enterText(passwordFields.at(0), 'SandiBaru2025');
    await tester.enterText(passwordFields.at(1), 'SandiBaru2025');
    await tester.pumpAndSettle();

    ScaffoldMessenger.of(
      tester.element(find.byType(Scaffold)),
    ).hideCurrentSnackBar();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Simpan Kata Sandi Baru'));
    await tester.tap(find.text('Simpan Kata Sandi Baru'));
    await tester.pump(const Duration(milliseconds: 650));
    await tester.pumpAndSettle();

    expect(find.text('Masuk Akun'), findsOneWidget);
  });

  // ---- Modul 3: Catalog & Cart Tests ----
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

    await tester.tap(find.text('Repeater').first);
    await tester.pumpAndSettle();
    expect(find.text('3 model'), findsOneWidget);
    expect(find.text('Repeater Hytera RD988S UHF'), findsOneWidget);

    await tester.tap(find.text('Semua').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Icom');
    await tester.pumpAndSettle();
    expect(find.text('2 model'), findsOneWidget);

    await tester.tap(find.text('Radio Rig Icom IC-2300H VHF').first);
    await tester.pumpAndSettle();
    expect(find.text('Detail Perangkat'), findsOneWidget);
    expect(find.text('Tambah ke Keranjang'), findsOneWidget);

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

    expect(find.text('Rp 71.400.000'), findsOneWidget);
    expect(find.text('PT Karya Nusantara Mandiri'), findsOneWidget);
    expect(find.text('Kembali'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.add_rounded).first);
    await tester.pumpAndSettle();
    expect(find.text('Rp 76.800.000'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.remove_rounded).first);
    await tester.pumpAndSettle();
    expect(find.text('Rp 71.400.000'), findsOneWidget);

    await tester.ensureVisible(find.text('Beli Lepas'));
    await tester.tap(find.text('Beli Lepas'));
    await tester.pumpAndSettle();
    expect(find.text('Rp 78.250.000'), findsOneWidget);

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

  // ---- Modul 4: Integrated 5-Tab Shell + Angsuran + Riwayat & SLA + Contract Detail ----
  testWidgets(
    'Integrated 5-tab shell connects Angsuran, Riwayat & SLA, Contract Detail & Upload',
    (WidgetTester tester) async {
      await tester.pumpWidget(const TeraApp(initialRoute: AppRoutes.home));
      await tester.pumpAndSettle();

      // Verify all 5 tabs exist on bottom nav
      expect(find.text('Beranda'), findsOneWidget);
      expect(find.text('Unit'), findsOneWidget);
      expect(find.text('Keranjang'), findsOneWidget);
      expect(find.text('Angsuran'), findsOneWidget);
      expect(find.text('Riwayat'), findsOneWidget);

      // Switch to Tab 3: Angsuran (Modul 4)
      await tester.tap(find.text('Angsuran'));
      await tester.pumpAndSettle();
      expect(find.text('Ringkasan Angsuran'), findsOneWidget);
      expect(find.text('Rekening Resmi TERA'), findsOneWidget);

      // Switch to Tab 4: Riwayat & SLA (Modul 4)
      await tester.tap(find.text('Riwayat'));
      await tester.pumpAndSettle();
      expect(find.text('Ringkasan Riwayat'), findsOneWidget);
      expect(find.text('Detail Kontrak'), findsWidgets);

      // Navigate to Contract Detail (/contracts/:id) & test Upload Dokumen
      await tester.tap(find.text('Detail Kontrak').first);
      await tester.pumpAndSettle();
      expect(find.text('Detail Kontrak'), findsOneWidget);
      expect(find.text('Unduh Dokumen Penawaran / Kontrak'), findsNothing);

      await tester.scrollUntilVisible(
        find.text('Penawaran & Upload Dokumen'),
        220,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Upload Dokumen'), findsOneWidget);

      await tester.tap(find.text('Contoh PDF'));
      await tester.pumpAndSettle();
      expect(find.text('Terunggah'), findsOneWidget);
      ToastStore.dismiss();
      await tester.pumpAndSettle();

      // Navigate back to Riwayat & open web-aligned SLA Claim Sheet
      await tester.tap(find.byIcon(Icons.arrow_back_rounded).first);
      await tester.pumpAndSettle();
      expect(find.text('Ringkasan Riwayat'), findsOneWidget);

      ScaffoldMessenger.of(
        tester.element(find.byType(Scaffold).first),
      ).hideCurrentSnackBar();
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('SLA').first);
      await tester.tap(find.text('SLA').first);
      await tester.pumpAndSettle();
      expect(find.text('Laporkan Gangguan / Klaim Garansi SLA'), findsOneWidget);
      expect(find.text('KONTRAK AKTIF & PERANGKAT TERDAMPAK'), findsOneWidget);
      expect(find.text('Kirim Tiket SLA'), findsOneWidget);
    },
  );
}
