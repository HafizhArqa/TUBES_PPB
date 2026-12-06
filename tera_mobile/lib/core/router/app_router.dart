import 'package:flutter/material.dart';
import '../../features/auth/models/auth_models.dart';
import '../../features/auth/screens/forgot_password_screen.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/mock_home_placeholder_screen.dart';
import '../../features/auth/screens/register_screen.dart';
import '../../features/auth/screens/reset_password_screen.dart';
import '../../features/auth/screens/splash_screen.dart';
import '../../features/auth/screens/verify_otp_screen.dart';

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
}

/// Central route generator for Modul 1 screens + temporary `/home` placeholder.
class AppRouter {
  AppRouter._();

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final rawName = settings.name ?? AppRoutes.splash;
    final uri = Uri.tryParse(rawName);
    final path = uri?.path.isNotEmpty == true ? uri!.path : rawName;
    final query = uri?.queryParameters ?? const <String, String>{};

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
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const MockHomePlaceholderScreen(),
        );

      default:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const LoginScreen(),
        );
    }
  }
}

