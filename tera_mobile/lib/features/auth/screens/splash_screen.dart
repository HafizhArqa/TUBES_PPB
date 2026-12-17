import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/api/tera_repository.dart';
import '../../../core/router/app_router.dart';
import '../../../core/state/auth_store.dart';
import '../../../core/state/badge_store.dart';
import '../../../core/state/company_store.dart';
import '../../../core/state/tera_sync_service.dart';
import '../../../core/theme/tera_theme.dart';
import '../widgets/tera_auth_ambient_background.dart';

/// Screen 1 (Modul 1): Full cobalt-blue Splash Screen with TERA logo and pulsing dots.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    this.splashDuration = const Duration(milliseconds: 2400),
  });

  final Duration splashDuration;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _dotsController;
  Timer? _navigationTimer;

  @override
  void initState() {
    super.initState();
    _dotsController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();

    _navigationTimer = Timer(widget.splashDuration, _handleNavigation);
  }

  Future<void> _handleNavigation() async {
    if (!mounted) return;
    final isCurrent = ModalRoute.of(context)?.isCurrent ?? false;
    if (!isCurrent) return;

    TeraRepository? repo;
    try {
      repo = Provider.of<TeraRepository>(context, listen: false);
    } catch (_) {
      repo = null;
    }

    if (repo != null && repo.isLiveBackend && !AuthStore.instance.isAuthenticated) {
      final restored = await repo.tryRestoreSession();
      if (!mounted) return;
      if (restored != null) {
        final companyStore = context.read<CompanyStore>();
        final badgeStore = context.read<BadgeStore>();
        await TeraSyncService.hydrateAll(
          repository: repo,
          companyStore: companyStore,
          badgeStore: badgeStore,
          session: restored,
        );
      }
    }

    if (!mounted) return;
    final targetRoute = AuthStore.instance.isAuthenticated
        ? AppRoutes.home
        : AppRoutes.login;
    Navigator.of(context).pushReplacementNamed(targetRoute);
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _dotsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: TeraAuthAmbientBackground.bgColor,
        body: TeraAuthAmbientBackground(
          showMobileCornerChips: true,
          child: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const TeraFloatingBrandEmblem(
                            size: 86,
                            logoSize: 52,
                            borderRadius: 22,
                          ),
                          const SizedBox(height: 22),
                          const Text(
                            'TERA',
                            style: TextStyle(
                              color: TeraAuthAmbientBackground.brandNavy,
                              fontSize: 30,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 3.4,
                              height: 1.0,
                            ),
                          ),
                          Container(
                            width: 140,
                            height: 1,
                            margin: const EdgeInsets.symmetric(vertical: 12),
                            color: const Color(0xFFCBD5E1),
                          ),
                          const Text(
                            'PT Utama Telekomindo',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: TeraAuthAmbientBackground.brandPrimary,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.2,
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'Penyewaan Perangkat Radio &\nJaringan Enterprise',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 36),
                  child: _AnimatedSplashDots(controller: _dotsController),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AnimatedSplashDots extends StatelessWidget {
  const _AnimatedSplashDots({required this.controller});

  final AnimationController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(3, (index) {
            final phase = (controller.value - (index * 0.22)) % 1.0;
            final isBright = phase < 0.45;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 7,
              height: 7,
              margin: const EdgeInsets.symmetric(horizontal: 5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isBright
                    ? TeraColors.primaryBlue
                    : TeraColors.primaryBlue.withValues(alpha: 0.28),
              ),
            );
          }),
        );
      },
    );
  }
}
