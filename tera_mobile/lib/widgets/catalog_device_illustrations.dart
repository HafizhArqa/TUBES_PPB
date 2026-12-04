import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../models/unit_model.dart';
import 'device_illustrations.dart';

/// Wadah studio putih anti-crop (`BoxFit.contain`) untuk seluruh foto/ilustrasi perangkat.
class UnitStudioArtwork extends StatelessWidget {
  final UnitModel unit;
  final double size;

  const UnitStudioArtwork({
    super.key,
    required this.unit,
    this.size = 76,
  });

  Color get _brandAccent {
    switch (unit.brand.toUpperCase()) {
      case 'MOTOROLA':
        return AppColors.primaryBlue;
      case 'ICOM':
        return const Color(0xFF0284C7);
      case 'HYTERA':
        return const Color(0xFF0F766E);
      default:
        return const Color(0xFF334155);
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget artwork;
    switch (unit.category) {
      case UnitCategory.handyTalky:
        artwork = HandyTalkyIllustration(
          size: size,
          accentColor: _brandAccent,
        );
      case UnitCategory.repeater:
        artwork = RepeaterIllustration(
          size: size * 0.92,
          accentColor: _brandAccent,
        );
      case UnitCategory.radioRig:
        artwork = RadioRigIllustration(
          size: size * 0.95,
          accentColor: _brandAccent,
        );
      case UnitCategory.antena:
        artwork = AntennaIllustration(
          size: size,
          accentColor: _brandAccent,
        );
    }

    return FittedBox(
      fit: BoxFit.contain,
      child: artwork,
    );
  }
}

/// Ilustrasi minimalis modern untuk Radio Rig Mobile (Icom / Motorola / Hytera).
class RadioRigIllustration extends StatelessWidget {
  final Color accentColor;
  final double size;

  const RadioRigIllustration({
    super.key,
    this.accentColor = AppColors.primaryBlue,
    this.size = 74,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size * 1.28,
      height: size,
      child: CustomPaint(
        painter: _RadioRigPainter(accentColor: accentColor),
      ),
    );
  }
}

class _RadioRigPainter extends CustomPainter {
  final Color accentColor;
  const _RadioRigPainter({required this.accentColor});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Soft studio shadow glow
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.08, h * 0.28, w * 0.84, h * 0.50),
        const Radius.circular(14),
      ),
      Paint()..color = accentColor.withValues(alpha: 0.09),
    );

    // Main transceiver body (left-center)
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.08, h * 0.34, w * 0.62, h * 0.36),
      const Radius.circular(7),
    );
    final bodyPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(bodyRect.outerRect);
    canvas.drawRRect(bodyRect, bodyPaint);

    // Frequency LCD panel
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.14, h * 0.41, w * 0.34, h * 0.18),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFF38BDF8).withValues(alpha: 0.35),
    );

    // LCD digital frequency bars
    final digitPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(w * 0.18, h * 0.50),
      Offset(w * 0.34, h * 0.50),
      digitPaint,
    );
    canvas.drawLine(
      Offset(w * 0.38, h * 0.50),
      Offset(w * 0.44, h * 0.50),
      digitPaint..color = const Color(0xFF34D399),
    );

    // Rotary tuning dial
    canvas.drawCircle(
      Offset(w * 0.58, h * 0.50),
      h * 0.09,
      Paint()..color = const Color(0xFF334155),
    );
    canvas.drawCircle(
      Offset(w * 0.58, h * 0.50),
      h * 0.055,
      Paint()..color = accentColor,
    );

    // Function buttons below LCD
    final btnPaint = Paint()..color = Colors.white.withValues(alpha: 0.32);
    for (int i = 0; i < 4; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(w * (0.15 + i * 0.085), h * 0.62, w * 0.055, h * 0.035),
          const Radius.circular(1.5),
        ),
        btnPaint,
      );
    }

    // Coiled cord connecting to hand mic
    final cordPaint = Paint()
      ..color = const Color(0xFF334155)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    final path = Path()
      ..moveTo(w * 0.70, h * 0.58)
      ..quadraticBezierTo(w * 0.75, h * 0.75, w * 0.81, h * 0.66);
    canvas.drawPath(path, cordPaint);

    // Hand Microphone (right)
    final micRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.76, h * 0.26, w * 0.17, h * 0.40),
      const Radius.circular(6),
    );
    canvas.drawRRect(micRect, Paint()..color = const Color(0xFF1E293B));

    // Mic speaker slits
    final micSlit = Paint()
      ..color = Colors.white.withValues(alpha: 0.28)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 3; i++) {
      final y = h * (0.34 + i * 0.05);
      canvas.drawLine(Offset(w * 0.80, y), Offset(w * 0.89, y), micSlit);
    }

    // Mic PTT accent
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.735, h * 0.35, w * 0.035, h * 0.13),
        const Radius.circular(2),
      ),
      Paint()..color = accentColor,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Ilustrasi minimalis modern untuk Antena Base Station / Omni Fiberglass.
class AntennaIllustration extends StatelessWidget {
  final Color accentColor;
  final double size;

  const AntennaIllustration({
    super.key,
    this.accentColor = AppColors.primaryBlue,
    this.size = 76,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _AntennaPainter(accentColor: accentColor),
      ),
    );
  }
}

class _AntennaPainter extends CustomPainter {
  final Color accentColor;
  const _AntennaPainter({required this.accentColor});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Soft circle glow
    canvas.drawCircle(
      Offset(w * 0.5, h * 0.46),
      w * 0.34,
      Paint()..color = accentColor.withValues(alpha: 0.09),
    );

    // RF signal arcs around antenna tip
    final wavePaint = Paint()
      ..color = accentColor.withValues(alpha: 0.42)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.24),
        width: w * 0.34,
        height: h * 0.24,
      ),
      -0.75,
      1.5,
      false,
      wavePaint,
    );
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.24),
        width: w * 0.34,
        height: h * 0.24,
      ),
      2.39,
      1.5,
      false,
      wavePaint,
    );
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.24),
        width: w * 0.54,
        height: h * 0.38,
      ),
      -0.65,
      1.3,
      false,
      wavePaint..color = accentColor.withValues(alpha: 0.22),
    );
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.24),
        width: w * 0.54,
        height: h * 0.38,
      ),
      2.49,
      1.3,
      false,
      wavePaint..color = accentColor.withValues(alpha: 0.22),
    );

    // Tall fiberglass mast
    final mastPaint = Paint()
      ..color = const Color(0xFF1E293B)
      ..strokeWidth = w * 0.055
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(w * 0.5, h * 0.12),
      Offset(w * 0.5, h * 0.88),
      mastPaint,
    );

    // Fiberglass joint rings
    final ringPaint = Paint()..color = accentColor;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(w * 0.5, h * 0.40),
          width: w * 0.11,
          height: h * 0.05,
        ),
        const Radius.circular(3),
      ),
      ringPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(w * 0.5, h * 0.66),
          width: w * 0.14,
          height: h * 0.075,
        ),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFF334155),
    );

    // Ground plane radials
    final radialPaint = Paint()
      ..color = const Color(0xFF475569)
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(w * 0.5, h * 0.68),
      Offset(w * 0.22, h * 0.80),
      radialPaint,
    );
    canvas.drawLine(
      Offset(w * 0.5, h * 0.68),
      Offset(w * 0.78, h * 0.80),
      radialPaint,
    );

    // Base mounting clamp
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(w * 0.5, h * 0.85),
          width: w * 0.22,
          height: h * 0.07,
        ),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFF0F172A),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

