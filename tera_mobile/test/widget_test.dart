import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tera_mobile/core/router/app_router.dart';
import 'package:tera_mobile/core/state/auth_store.dart';
import 'package:tera_mobile/core/theme/tera_theme.dart';
import 'package:tera_mobile/features/auth/screens/splash_screen.dart';
import 'package:tera_mobile/main.dart';

void main() {
  setUp(() {
    AuthStore.instance.logout();
  });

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

    // Empty submit shows validation messages.
    await tester.ensureVisible(find.text('Masuk Sekarang'));
    await tester.tap(find.text('Masuk Sekarang'));
    await tester.pumpAndSettle();

    expect(find.text('Email perusahaan wajib diisi'), findsOneWidget);
    expect(find.text('Kata sandi wajib diisi'), findsOneWidget);

    // Navigate to Forgot Password.
    await tester.ensureVisible(find.text('Lupa Kata Sandi?'));
    await tester.tap(find.text('Lupa Kata Sandi?'));
    await tester.pumpAndSettle();

    expect(find.text('Lupa Kata Sandi?'), findsOneWidget);
    expect(find.text('Atur ulang kata sandi akun Anda.'), findsOneWidget);

    // Return to Login and navigate to Register.
    await tester.ensureVisible(find.text('Kembali ke Halaman Masuk'));
    await tester.tap(find.text('Kembali ke Halaman Masuk'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Daftar Akun Baru'));
    await tester.tap(find.text('Daftar Akun Baru'));
    await tester.pumpAndSettle();

    expect(find.text('Daftar Akun'), findsOneWidget);
    expect(find.text('Buat akun mitra resmi TERA'), findsOneWidget);
  });

  testWidgets('Register -> Verify OTP -> Mock Home end-to-end UI flow', (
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

    // Accept terms checkbox.
    final checkbox = find.byType(Checkbox);
    await tester.ensureVisible(checkbox);
    await tester.tap(checkbox);
    await tester.pumpAndSettle();

    // Submit registration form.
    await tester.ensureVisible(find.text('Daftar Sekarang'));
    await tester.tap(find.text('Daftar Sekarang'));
    await tester.pump(const Duration(milliseconds: 650));
    await tester.pumpAndSettle();

    expect(find.text('Verifikasi Kode OTP'), findsOneWidget);
    expect(find.text('jack.karabiner@karyanusantara.co.id'), findsOneWidget);
    expect(find.text('Kirim Ulang Kode'), findsOneWidget);
    expect(find.text('Ubah Email Perusahaan'), findsOneWidget);
    expect(find.text('Verifikasi & Masuk'), findsOneWidget);

    // Enter 6-digit OTP across the 6 boxes.
    final otpBoxes = find.byType(TextField);
    expect(otpBoxes, findsNWidgets(6));
    const digits = ['8', '4', '2', '9', '1', '0'];
    for (var i = 0; i < 6; i++) {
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
    expect(find.text('Selamat datang, Jack Karabiner'), findsOneWidget);
    expect(find.text('PT Karya Nusantara Mandiri'), findsOneWidget);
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
    for (var i = 0; i < 6; i++) {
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
}
