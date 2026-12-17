import 'package:flutter/material.dart';

import '../../features/auth/models/auth_models.dart';
import '../../features/auth/screens/forgot_password_screen.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/register_screen.dart';
import '../../main.dart';
import '../../features/auth/screens/reset_password_screen.dart';
import '../../features/auth/screens/splash_screen.dart';
import '../../features/auth/screens/verify_otp_screen.dart';
import '../../features/billing_contracts_sla/contract_detail_screen.dart';
import '../../main.dart';
import '../../screens/profile_screen.dart';

/// Unified route path constants from Section 4 of the team specification.
class AppRoutes {
  AppRoutes._();

  static const String splash = '/splash';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
  static const String verifyOtp = '/verify-otp';
  static const String resetPassword = '/reset-password';
  static const String home = '/home';
  static const String profile = '/profile';
  static const String units = '/units';
  static const String cart = '/cart';
  static const String installments = '/installments';
  static const String history = '/history';
  static const String contractDetail = '/contracts/:id';

  static String profilePath({String? from}) {
    if (from == null || from.isEmpty) return profile;
    return Uri(
      path: profile,
      queryParameters: <String, String>{'from': from},
    ).toString();
  }

  static String installmentsPath({String? status, int? payInvoiceId}) {
    final query = <String, String>{
      if (status != null && status.isNotEmpty) 'status': status,
      if (payInvoiceId != null) 'payInvoiceId': '$payInvoiceId',
    };
    return query.isEmpty
        ? installments
        : Uri(path: installments, queryParameters: query).toString();
  }

  static String historyPath({
    String? status,
    String? section,
    bool openSlaModal = false,
  }) {
    final query = <String, String>{
      if (status != null && status.isNotEmpty) 'status': status,
      if (section != null && section.isNotEmpty) 'section': section,
      if (openSlaModal) 'openSlaModal': 'true',
    };
    return query.isEmpty
        ? history
        : Uri(path: history, queryParameters: query).toString();
  }

  static String contractDetailPath(int idRequest, {String? action}) {
    final path = '/contracts/$idRequest';
    if (action == null || action.isEmpty) return path;
    return Uri(
      path: path,
      queryParameters: <String, String>{'action': action},
    ).toString();
  }
}

/// Central route generator unifying Modul 1 (Auth), Modul 2-3 (Shell/Profile),
/// and Modul 4 (Installments, History & SLA, Contract Detail).
class AppRouter {
  AppRouter._();

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final rawName = settings.name ?? AppRoutes.splash;
    final uri = Uri.tryParse(rawName);
    final path = uri?.path.isNotEmpty == true ? uri!.path : rawName;
    final query = uri?.queryParameters ?? const <String, String>{};

    // Dynamic route: /contracts/:id(?action=extend|addendum|sla)
    if (path.startsWith('/contracts/')) {
      final rawId = path.substring('/contracts/'.length);
      final contractId = int.tryParse(rawId) ?? 0;
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => ContractDetailScreen(
          contractId: contractId,
          initialAction: query['action'],
        ),
      );
    }

    switch (path) {
      case '/':
      case AppRoutes.splash:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const SplashScreen(),
        );

      case AppRoutes.login:
        final args = settings.arguments is LoginArgs
            ? settings.arguments as LoginArgs
            : LoginArgs(expired: query['expired'] == 'true');
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => LoginScreen(args: args),
        );

      case AppRoutes.register:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const RegisterScreen(),
        );

      case AppRoutes.forgotPassword:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const ForgotPasswordScreen(),
        );

      case AppRoutes.verifyOtp:
        final args = settings.arguments is VerifyOtpArgs
            ? settings.arguments as VerifyOtpArgs
            : VerifyOtpArgs(
                mode: query['mode'] == 'reset'
                    ? OtpMode.reset
                    : OtpMode.register,
                email: query['email'] ?? 'jack.karabiner@karyanusantara.co.id',
              );
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => VerifyOtpScreen(args: args),
        );

      case AppRoutes.resetPassword:
        final args = settings.arguments is ResetPasswordArgs
            ? settings.arguments as ResetPasswordArgs
            : ResetPasswordArgs(
                email: query['email'] ?? 'jack.karabiner@karyanusantara.co.id',
                token: query['token'] ?? 'mock-otp-token',
              );
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => ResetPasswordScreen(args: args),
        );

      case AppRoutes.home:
        final tabIndex = int.tryParse(query['tab'] ?? '') ?? 0;
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => MainNavigationShell(initialIndex: tabIndex),
        );

      case AppRoutes.units:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const MainNavigationShell(initialIndex: 1),
        );

      case AppRoutes.cart:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const MainNavigationShell(initialIndex: 2),
        );

      case AppRoutes.installments:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => MainNavigationShell(
            initialIndex: 3,
            initialInstallmentStatus: query['status'],
            initialPayInvoiceId: int.tryParse(query['payInvoiceId'] ?? ''),
          ),
        );

      case AppRoutes.history:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => MainNavigationShell(
            initialIndex: 4,
            initialHistoryStatus: query['status'],
            initialHistorySection: query['section'],
            initialOpenSlaModal: query['openSlaModal'] == 'true',
          ),
        );

      case AppRoutes.profile:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const ProfileScreen(),
          builder: (_) => const MainNavigationShell(),
        );

      default:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const LoginScreen(),
        );
    }
  }
}
