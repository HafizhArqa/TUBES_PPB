import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/router/app_router.dart';
import '../../../core/state/auth_store.dart';
import '../../../core/theme/tera_theme.dart';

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

  void _handleNavigation() {
    if (!mounted) return;
    final isCurrent = ModalRoute.of(context)?.isCurrent ?? false;
    if (!isCurrent) return;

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
    return Scaffold(
      backgroundColor: TeraColors.navy,
      body: Stack(
        children: [
          // Top-right subtle decorative circular outline arc
          Positioned(
            top: -55,
            right: -75,
            child: IgnorePointer(
              child: Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.12),
                    width: 1.2,
                  ),
                ),
              ),
            ),
          ),
          // Bottom-left subtle decorative circular outline arc
          Positioned(
            bottom: -75,
            left: -85,
            child: IgnorePointer(
              child: Container(
                width: 260,
                height: 260,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.12),
                    width: 1.2,
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 132,
                            height: 132,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: TeraColors.splashRing,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.14),
                                width: 1.2,
                              ),
                            ),
                            child: Center(
                              child: Container(
                                width: 102,
                                height: 102,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white,
                                ),
                                child: Center(
                                  child: Image.asset(
                                    'assets/images/tera_logo.png',
                                    width: 56,
                                    height: 56,
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 26),
                          const Text(
                            'TERA',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.4,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'PT Utama Telekomindo',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: TeraColors.heroSubtitleAccent,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 22),
                          Text(
                            'Penyewaan Perangkat Radio &\nJaringan Enterprise',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 14,
                              fontWeight: FontWeight.w400,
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
        ],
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
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.40),
              ),
            );
          }),
        );
      },
    );
  }
}
