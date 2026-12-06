import 'package:flutter/material.dart';
import 'core/router/app_router.dart';
import 'core/theme/tera_theme.dart';

void main() {
  runApp(const TeraApp());
}

/// Root widget for TERA Mobile Client Portal (Modul 1 — Biru UI Frontend).
class TeraApp extends StatelessWidget {
  const TeraApp({
    super.key,
    this.initialRoute = AppRoutes.splash,
  });

  final String initialRoute;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TERA Portal Klien',
      debugShowCheckedModeBanner: false,
      theme: TeraTheme.lightTheme,
      initialRoute: initialRoute,
      onGenerateRoute: AppRouter.onGenerateRoute,
    );
  }
}
