import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tera_mobile/core/router/app_router.dart';
import 'package:tera_mobile/main.dart';
import 'package:tera_mobile/models/catalog_cart_state.dart';

void main() {
  setUp(() {
    CatalogCartState.instance.resetDefaults();
  });

  testWidgets('App launches LoginScreen cleanly', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const TeraApp(initialRoute: AppRoutes.login));
    await tester.pumpAndSettle();

    expect(find.byType(TextFormField), findsNWidgets(2));
  });

  testWidgets('MainNavigationShell switches Beranda, Unit, and Keranjang', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: MainNavigationShell()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Unit'), findsOneWidget);
    expect(find.text('Keranjang'), findsOneWidget);
    expect(find.text('Angsuran'), findsOneWidget);
    expect(find.text('Riwayat'), findsOneWidget);

    await tester.tap(find.text('Unit'));
    await tester.pumpAndSettle();
    expect(find.text('Perangkat Siap Sewa'), findsAtLeastNWidgets(1));

    await tester.tap(find.text('Keranjang'));
    await tester.pumpAndSettle();
    expect(find.text('Keranjang Sewa'), findsOneWidget);
    expect(find.text('Rp 71.400.000'), findsOneWidget);
  });
}
