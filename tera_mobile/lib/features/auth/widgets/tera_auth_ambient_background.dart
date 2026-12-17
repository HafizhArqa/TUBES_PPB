import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/tera_theme.dart';

/// Web-matched light ambient backdrop for Splash & Auth screens:
/// `#F8FAFC` base + `28px` dot grid + 4 subtly drifting watermarks +
/// optional floating navy & white B2B chips.
class TeraAuthAmbientBackground extends StatefulWidget {
  const TeraAuthAmbientBackground({
    super.key,
    required this.child,
    this.showFloatingChips = true,
    this.showMobileCornerChips = true,
    this.showMobileBottomChips = true,
    this.reserveTopLeftBackButton = false,
  });

  final Widget child;
  final bool showFloatingChips;
  final bool showMobileCornerChips;
  final bool showMobileBottomChips;

  /// When true on mobile screens, omits the top-left corner chip so the
  /// back navigation button has clean breathing space.
  final bool reserveTopLeftBackButton;

  static const Color bgColor = Color(0xFFF8FAFC);
  static const Color brandNavy = Color(0xFF00174B);
  static const Color brandPrimary = Color(0xFF1D68E1);

  @override
  State<TeraAuthAmbientBackground> createState() =>
      _TeraAuthAmbientBackgroundState();
}

class _TeraAuthAmbientBackgroundState extends State<TeraAuthAmbientBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final bool _isTestBinding;

  @override
  void initState() {
    super.initState();
    _isTestBinding = WidgetsBinding.instance.runtimeType
        .toString()
        .contains('Test');
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    );
    if (!_isTestBinding) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final safePadding = MediaQuery.of(context).padding;

    return ColoredBox(
      color: TeraAuthAmbientBackground.bgColor,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          final isWide = size.width >= 760;

          return Stack(
            clipBehavior: Clip.hardEdge,
            children: <Widget>[
              // 1. Dot grid + 4 drifting watermarks (painted directly on canvas, aria-hidden)
              Positioned.fill(
                child: IgnorePointer(
                  child: RepaintBoundary(
                    child: AnimatedBuilder(
                      animation: _controller,
                      builder: (context, _) {
                        return CustomPaint(
                          painter: _AmbientStagePainter(
                            progress: _controller.value,
                          ),
                          size: Size.infinite,
                        );
                      },
                    ),
                  ),
                ),
              ),

              // 2. Floating ambient B2B chips — ONLY shown when enabled (disabled on Login/Register/Forgot)
              if (widget.showFloatingChips) ...<Widget>[
                if (isWide)
                  ..._buildDesktopChips(size)
                else if (widget.showMobileCornerChips)
                  ..._buildMobileCornerChips(size, safePadding),
              ],

              // 3. Foreground content
              Positioned.fill(child: widget.child),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _buildDesktopChips(Size size) {
    final configs = <_FloatingChipSpec>[
      // Left 3 chips
      _FloatingChipSpec(
        label: 'Portal B2B TERA',
        icon: Icons.apartment_rounded,
        isNavy: true,
        top: size.height * 0.18,
        left: size.width * 0.05,
        phase: 0.0,
        dx: 6,
        dy: -12,
        tiltDeg: 1.0,
      ),
      _FloatingChipSpec(
        label: 'Radio HT & Rig',
        icon: Icons.cell_tower_rounded,
        isNavy: false,
        top: size.height * 0.47,
        left: size.width * 0.035,
        phase: 0.25,
        dx: -7,
        dy: -14,
        tiltDeg: -1.0,
      ),
      _FloatingChipSpec(
        label: 'Jaminan SLA 99.6%',
        icon: Icons.verified_user_outlined,
        isNavy: false,
        bottom: size.height * 0.19,
        left: size.width * 0.06,
        phase: 0.50,
        dx: 6,
        dy: 10,
        tiltDeg: 0.8,
      ),
      // Right 3 chips
      _FloatingChipSpec(
        label: 'Multi-Site Ready',
        icon: Icons.signal_cellular_alt_rounded,
        isNavy: false,
        top: size.height * 0.20,
        right: size.width * 0.05,
        phase: 0.18,
        dx: 6,
        dy: 10,
        tiltDeg: 0.8,
      ),
      _FloatingChipSpec(
        label: 'Unit Terkalibrasi',
        icon: Icons.memory_rounded,
        isNavy: true,
        top: size.height * 0.50,
        right: size.width * 0.035,
        phase: 0.42,
        dx: 6,
        dy: -12,
        tiltDeg: -0.9,
      ),
      _FloatingChipSpec(
        label: 'Kontrak Digital',
        icon: Icons.assignment_turned_in_rounded,
        isNavy: false,
        bottom: size.height * 0.18,
        right: size.width * 0.06,
        phase: 0.68,
        dx: -7,
        dy: -13,
        tiltDeg: 0.9,
      ),
    ];

    return configs
        .map(
          (spec) => Positioned(
            top: spec.top,
            bottom: spec.bottom,
            left: spec.left,
            right: spec.right,
            child: _FloatingChipWidget(
              spec: spec,
              animation: _controller,
              compact: false,
              interactive: true,
            ),
          ),
        )
        .toList();
  }

  List<Widget> _buildMobileCornerChips(Size size, EdgeInsets safePadding) {
    final topBase = safePadding.top + 12.0;
    final bottomBase = safePadding.bottom + 12.0;

    final configs = <_FloatingChipSpec>[
      if (!widget.reserveTopLeftBackButton)
        _FloatingChipSpec(
          label: 'Portal B2B',
          icon: Icons.apartment_rounded,
          isNavy: true,
          top: topBase + 4,
          left: 14,
          phase: 0.0,
          dx: 3,
          dy: -5,
          tiltDeg: 0.8,
        ),
      _FloatingChipSpec(
        label: 'SLA 99.6%',
        icon: Icons.verified_user_outlined,
        isNavy: false,
        top: topBase + 10,
        right: 14,
        phase: 0.35,
        dx: -3,
        dy: 5,
        tiltDeg: -0.8,
      ),
      if (widget.showMobileBottomChips) ...<_FloatingChipSpec>[
        _FloatingChipSpec(
          label: 'Radio Enterprise',
          icon: Icons.cell_tower_rounded,
          isNavy: false,
          bottom: bottomBase + 4,
          left: 14,
          phase: 0.60,
          dx: 4,
          dy: -5,
          tiltDeg: -0.7,
        ),
        _FloatingChipSpec(
          label: 'Terkalibrasi',
          icon: Icons.memory_rounded,
          isNavy: true,
          bottom: bottomBase + 4,
          right: 14,
          phase: 0.82,
          dx: -4,
          dy: 5,
          tiltDeg: 0.7,
        ),
      ],
    ];

    return configs
        .map(
          (spec) => Positioned(
            top: spec.top,
            bottom: spec.bottom,
            left: spec.left,
            right: spec.right,
            child: IgnorePointer(
              child: Opacity(
                opacity: 0.88,
                child: _FloatingChipWidget(
                  spec: spec,
                  animation: _controller,
                  compact: true,
                  interactive: false,
                ),
              ),
            ),
          ),
        )
        .toList();
  }
}

class _FloatingChipSpec {
  const _FloatingChipSpec({
    required this.label,
    required this.icon,
    required this.isNavy,
    required this.phase,
    required this.dx,
    required this.dy,
    required this.tiltDeg,
    this.top,
    this.bottom,
    this.left,
    this.right,
  });

  final String label;
  final IconData icon;
  final bool isNavy;
  final double phase;
  final double dx;
  final double dy;
  final double tiltDeg;
  final double? top;
  final double? bottom;
  final double? left;
  final double? right;
}

class _FloatingChipWidget extends StatefulWidget {
  const _FloatingChipWidget({
    required this.spec,
    required this.animation,
    required this.compact,
    required this.interactive,
  });

  final _FloatingChipSpec spec;
  final Animation<double> animation;
  final bool compact;
  final bool interactive;

  @override
  State<_FloatingChipWidget> createState() => _FloatingChipWidgetState();
}

class _FloatingChipWidgetState extends State<_FloatingChipWidget> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final spec = widget.spec;
    final chip = AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      transform: Matrix4.diagonal3Values(
        _hovered ? 1.07 : 1.0,
        _hovered ? 1.07 : 1.0,
        1.0,
      ),
      transformAlignment: Alignment.center,
      padding: EdgeInsets.symmetric(
        horizontal: widget.compact ? 8.5 : 14,
        vertical: widget.compact ? 4.5 : 8,
      ),
      decoration: BoxDecoration(
        color: spec.isNavy
            ? (_hovered
                  ? const Color(0xFF0A2564)
                  : TeraAuthAmbientBackground.brandNavy)
            : (_hovered ? Colors.white : Colors.white.withValues(alpha: 0.95)),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: spec.isNavy
              ? (_hovered
                    ? const Color(0xFF60A5FA)
                    : TeraAuthAmbientBackground.brandNavy)
              : (_hovered ? const Color(0xFF3B82F6) : const Color(0xFFDBEAFE)),
          width: 1,
        ),
        boxShadow: _hovered
            ? <BoxShadow>[
                BoxShadow(
                  color:
                      (spec.isNavy
                              ? const Color(0xFF60A5FA)
                              : const Color(0xFF3B82F6))
                          .withValues(alpha: 0.30),
                  blurRadius: 20,
                  spreadRadius: 1,
                ),
                BoxShadow(
                  color: const Color(0xFF2563EB).withValues(alpha: 0.34),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ]
            : <BoxShadow>[
                BoxShadow(
                  color: TeraAuthAmbientBackground.brandNavy.withValues(
                    alpha: widget.compact ? 0.10 : 0.14,
                  ),
                  blurRadius: widget.compact ? 10 : 18,
                  offset: Offset(0, widget.compact ? 4 : 8),
                ),
              ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            spec.icon,
            size: widget.compact ? 11 : 14.5,
            color: spec.isNavy
                ? (_hovered ? const Color(0xFF93C5FD) : const Color(0xFF60A5FA))
                : (_hovered
                      ? const Color(0xFF1D4ED8)
                      : const Color(0xFF2563EB)),
          ),
          SizedBox(width: widget.compact ? 4 : 7),
          Text(
            spec.label,
            style: TextStyle(
              fontSize: widget.compact ? 9.5 : 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.15,
              color: spec.isNavy
                  ? Colors.white
                  : (_hovered
                        ? const Color(0xFF1D4ED8)
                        : TeraAuthAmbientBackground.brandNavy),
            ),
          ),
        ],
      ),
    );

    final inner = widget.interactive
        ? MouseRegion(
            onEnter: (_) => setState(() => _hovered = true),
            onExit: (_) => setState(() => _hovered = false),
            child: chip,
          )
        : chip;

    return AnimatedBuilder(
      animation: widget.animation,
      child: inner,
      builder: (context, child) {
        final wave = _hovered
            ? 0.0
            : math.sin((widget.animation.value + spec.phase) * math.pi * 2);
        final tx = spec.dx * wave;
        final ty = spec.dy * wave;
        final angle = (spec.tiltDeg * math.pi / 180) * wave;
        return Transform.translate(
          offset: Offset(tx, ty),
          child: Transform.rotate(angle: angle, child: child),
        );
      },
    );
  }
}

/// Gently bobbing pure-white rounded emblem box matching `.auth-brand-emblem`.
class TeraFloatingBrandEmblem extends StatefulWidget {
  const TeraFloatingBrandEmblem({
    super.key,
    this.size = 64,
    this.logoSize = 38,
    this.borderRadius = 16,
  });

  final double size;
  final double logoSize;
  final double borderRadius;

  @override
  State<TeraFloatingBrandEmblem> createState() =>
      _TeraFloatingBrandEmblemState();
}

class _TeraFloatingBrandEmblemState extends State<TeraFloatingBrandEmblem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    final isTestBinding = WidgetsBinding.instance.runtimeType
        .toString()
        .contains('Test');
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4800),
    );
    if (!isTestBinding) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final box = Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(widget.borderRadius),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: TeraAuthAmbientBackground.brandNavy.withValues(alpha: 0.14),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Center(
        child: Image.asset(
          'assets/images/tera_logo.png',
          width: widget.logoSize,
          height: widget.logoSize,
          fit: BoxFit.contain,
        ),
      ),
    );

    return AnimatedBuilder(
      animation: _controller,
      child: box,
      builder: (context, child) {
        final dy = -5.0 * (0.5 - 0.5 * math.cos(_controller.value * math.pi * 2));
        return Transform.translate(offset: Offset(0, dy), child: child);
      },
    );
  }
}

/// Shared pure-white bordered back pill button for sub-auth screens
/// (Register, Forgot Password, Verify OTP, Reset Password).
class TeraAuthBackPill extends StatelessWidget {
  const TeraAuthBackPill({super.key, this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: InkWell(
        onTap: onTap ?? () => Navigator.of(context).maybePop(),
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6.5),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: const Color(0xFF0F172A).withValues(alpha: 0.07),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.arrow_back_rounded,
                size: 15,
                color: TeraAuthAmbientBackground.brandPrimary,
              ),
              SizedBox(width: 4),
              Text(
                'Kembali',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: TeraAuthAmbientBackground.brandPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Full-bleed bottom-docked auth sheet over the web-style ambient stage:
/// - Top ambient zone: dot grid, drifting watermarks (NO floating chips),
///   optional back button, floating emblem, TERA brand title & subtitle.
/// - Bottom form sheet: stretches edge-to-edge LEFT, RIGHT, and ALL THE WAY DOWN
///   to the bottom edge, in signature TERA Navy (`isNavySheet: true`) or pure
///   white (`isNavySheet: false`), with copyright inside the form.
class TeraAuthFullBleedLayout extends StatelessWidget {
  const TeraAuthFullBleedLayout({
    super.key,
    required this.child,
    this.showBackButton = false,
    this.isNavySheet = false,
    this.title,
    this.subtitle,
  });

  final Widget child;
  final bool showBackButton;
  final bool isNavySheet;
  final String? title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final bottomSafe = MediaQuery.of(context).padding.bottom;
    final sheetBg = isNavySheet
        ? TeraAuthAmbientBackground.brandNavy
        : Colors.white;
    final sheetTopBorder = isNavySheet
        ? const Color(0xFF1E3A8A)
        : const Color(0xFFE2E8F0);
    final titleColor = isNavySheet
        ? Colors.white
        : TeraAuthAmbientBackground.brandNavy;
    final subtitleColor = isNavySheet
        ? Colors.white.withValues(alpha: 0.78)
        : const Color(0xFF64748B);
    final dividerColor = isNavySheet
        ? Colors.white.withValues(alpha: 0.16)
        : const Color(0xFFE2E8F0);
    final copyrightColor = isNavySheet
        ? Colors.white.withValues(alpha: 0.60)
        : const Color(0xFF94A3B8);

    return TeraAuthAmbientBackground(
      showFloatingChips: false,
      showMobileCornerChips: false,
      showMobileBottomChips: false,
      reserveTopLeftBackButton: showBackButton,
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // Top Ambient Brand Zone (dot-grid + watermarks only, no floating chips)
            Padding(
              padding: EdgeInsets.fromLTRB(
                18,
                showBackButton ? 10 : 20,
                18,
                16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (showBackButton) ...<Widget>[
                    const TeraAuthBackPill(),
                    const SizedBox(height: 8),
                  ],
                  const TeraFloatingBrandEmblem(
                    size: 56,
                    logoSize: 33,
                    borderRadius: 15,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'TERA',
                    style: TextStyle(
                      color: TeraAuthAmbientBackground.brandNavy,
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 3.2,
                      height: 1.0,
                    ),
                  ),
                  Container(
                    width: 132,
                    height: 1,
                    margin: const EdgeInsets.only(top: 8, bottom: 7),
                    color: const Color(0xFFCBD5E1),
                  ),
                  const Text(
                    'PT Utama Telekomindo • Portal Klien B2B',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: TeraFontSize.description,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),

            // Full-bleed left, right, and bottom form sheet (TERA Navy on Login, Pure White on others)
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: sheetBg,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(28),
                  ),
                  border: Border(top: BorderSide(color: sheetTopBorder)),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: const Color(0xFF00174B).withValues(
                        alpha: isNavySheet ? 0.22 : 0.06,
                      ),
                      blurRadius: 20,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final minHeight =
                        (constraints.maxHeight - 44 - bottomSafe).clamp(
                          0.0,
                          double.infinity,
                        );
                    return SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(24, 24, 24, 20 + bottomSafe),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: 460,
                            minHeight: minHeight,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: <Widget>[
                                  if (title != null) ...<Widget>[
                                    Text(
                                      title!,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: TeraFontSize.title,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.25,
                                        color: titleColor,
                                        height: 1.25,
                                      ),
                                    ),
                                    if (subtitle != null) ...<Widget>[
                                      const SizedBox(height: 5),
                                      Text(
                                        subtitle!,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: TeraFontSize.description,
                                          color: subtitleColor,
                                          height: 1.45,
                                        ),
                                      ),
                                    ],
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 16,
                                      ),
                                      child: Divider(
                                        height: 1,
                                        thickness: 1,
                                        color: dividerColor,
                                      ),
                                    ),
                                  ],
                                  child,
                                ],
                              ),
                              Padding(
                                padding: const EdgeInsets.only(top: 24),
                                child: Text(
                                  '© 2026 PT Utama Telekomindo • TERA',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: TeraFontSize.description,
                                    color: copyrightColor,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AmbientStagePainter extends CustomPainter {
  const _AmbientStagePainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    // 1. 28px radial dot grid matching `radial-gradient(rgba(0, 23, 75, 0.065) 1px, transparent 1px)`
    const spacing = 28.0;
    final dotPaint = Paint()
      ..color = const Color.fromRGBO(0, 23, 75, 0.075)
      ..style = PaintingStyle.fill;

    for (double y = 14; y < size.height; y += spacing) {
      for (double x = 14; x < size.width; x += spacing) {
        canvas.drawCircle(Offset(x, y), 1.15, dotPaint);
      }
    }

    // 2. Four subtly drifting decorative watermarks (painted directly on canvas, aria-hidden)
    final driftA = math.sin(progress * math.pi * 2);
    final driftB = math.cos(progress * math.pi * 2);

    final baseScale = (size.width / 1200).clamp(0.42, 1.0);

    _paintWatermark(
      canvas: canvas,
      text: 'TERA',
      fontSize: 92 * baseScale,
      letterSpacing: 11 * baseScale,
      color: const Color.fromRGBO(0, 23, 75, 0.045),
      offset: Offset(
        size.width * 0.03 + 12 * driftA,
        size.height * 0.06 - 9 * driftA,
      ),
    );

    _paintWatermark(
      canvas: canvas,
      text: 'PORTAL',
      fontSize: 82 * baseScale,
      letterSpacing: 10 * baseScale,
      color: const Color.fromRGBO(37, 99, 235, 0.052),
      offset: Offset(
        size.width * 0.96 - 12 * driftB,
        size.height * 0.11 + 9 * driftB,
      ),
      alignRight: true,
    );

    _paintWatermark(
      canvas: canvas,
      text: 'B2B RADIO',
      fontSize: 72 * baseScale,
      letterSpacing: 8 * baseScale,
      color: const Color.fromRGBO(37, 99, 235, 0.048),
      offset: Offset(
        size.width * 0.04 - 10 * driftB,
        size.height * 0.84 + 9 * driftB,
      ),
    );

    _paintWatermark(
      canvas: canvas,
      text: 'PT UTAMA TELEKOMINDO',
      fontSize: (28 * baseScale).clamp(13.0, 30.0),
      letterSpacing: (5.0 * baseScale).clamp(2.0, 5.5),
      color: const Color.fromRGBO(0, 23, 75, 0.052),
      offset: Offset(
        size.width * 0.96 + 10 * driftA,
        size.height * 0.91 - 7 * driftA,
      ),
      alignRight: true,
    );
  }

  void _paintWatermark({
    required Canvas canvas,
    required String text,
    required double fontSize,
    required double letterSpacing,
    required Color color,
    required Offset offset,
    bool alignRight = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          letterSpacing: letterSpacing,
          height: 1.0,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();

    final dx = alignRight ? offset.dx - tp.width : offset.dx;
    tp.paint(canvas, Offset(dx, offset.dy));
  }

  @override
  bool shouldRepaint(covariant _AmbientStagePainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
