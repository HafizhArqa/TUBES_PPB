import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

// Gambar ilustrasi Handy Talky pakai CustomPaint
class HandyTalkyIllustration extends StatelessWidget {
  final Color accentColor;
  final double size;

  const HandyTalkyIllustration({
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
        painter: _HandyTalkyPainter(accentColor: accentColor),
      ),
    );
  }
}

class _HandyTalkyPainter extends CustomPainter {
  final Color accentColor;
  const _HandyTalkyPainter({required this.accentColor});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Lingkaran cahaya tipis di belakang HT
    final glowPaint = Paint()
      ..color = accentColor.withValues(alpha: 0.10)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(w * 0.5, h * 0.56), w * 0.38, glowPaint);

    // Antena HT
    final antennaPaint = Paint()
      ..color = const Color(0xFF1E293B)
      ..strokeWidth = w * 0.065
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(w * 0.38, h * 0.10),
      Offset(w * 0.38, h * 0.32),
      antennaPaint,
    );

    // Tombol putar atas
    final knobPaint = Paint()..color = const Color(0xFF334155);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.56, h * 0.23, w * 0.11, h * 0.08),
        const Radius.circular(3),
      ),
      knobPaint,
    );

    // Tombol PTT di samping kiri
    final pttPaint = Paint()..color = accentColor;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.25, h * 0.38, w * 0.06, h * 0.17),
        const Radius.circular(3),
      ),
      pttPaint,
    );

    // Badan utama HT
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.30, h * 0.29, w * 0.42, h * 0.60),
      Radius.circular(w * 0.09),
    );
    final bodyPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(bodyRect.outerRect);
    canvas.drawRRect(bodyRect, bodyPaint);

    // Lampu indikator hijau di atas
    canvas.drawCircle(
      Offset(w * 0.51, h * 0.35),
      w * 0.025,
      Paint()..color = const Color(0xFF34D399),
    );

    // Garis speaker
    final grillPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.22)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 3; i++) {
      final y = h * (0.43 + i * 0.055);
      canvas.drawLine(Offset(w * 0.39, y), Offset(w * 0.63, y), grillPaint);
    }

    // Layar LCD kecil
    final screenRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.37, h * 0.61, w * 0.28, h * 0.14),
      const Radius.circular(4),
    );
    canvas.drawRRect(
      screenRect,
      Paint()..color = accentColor.withValues(alpha: 0.32),
    );

    // Titik tombol keypad bawah
    final dotPaint = Paint()..color = Colors.white.withValues(alpha: 0.35);
    for (int i = 0; i < 3; i++) {
      canvas.drawCircle(
        Offset(w * (0.42 + i * 0.09), h * 0.81),
        w * 0.02,
        dotPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// Gambar ilustrasi Repeater Base Station pakai CustomPaint
class RepeaterIllustration extends StatelessWidget {
  final Color accentColor;
  final double size;

  const RepeaterIllustration({
    super.key,
    this.accentColor = AppColors.primaryBlue,
    this.size = 76,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size * 1.25,
      height: size,
      child: CustomPaint(
        painter: _RepeaterPainter(accentColor: accentColor),
      ),
    );
  }
}

class _RepeaterPainter extends CustomPainter {
  final Color accentColor;
  const _RepeaterPainter({required this.accentColor});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Latar belakang glow tipis
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.08, h * 0.26, w * 0.84, h * 0.52),
        const Radius.circular(14),
      ),
      Paint()..color = accentColor.withValues(alpha: 0.10),
    );

    // Bodi utama repeater
    final chassisRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.10, h * 0.34, w * 0.80, h * 0.36),
      const Radius.circular(8),
    );
    final chassisPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(chassisRect.outerRect);
    canvas.drawRRect(chassisRect, chassisPaint);

    // Kuping mounting kiri & kanan
    final earPaint = Paint()..color = const Color(0xFF334155);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.05, h * 0.38, w * 0.06, h * 0.28),
        const Radius.circular(2),
      ),
      earPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.89, h * 0.38, w * 0.06, h * 0.28),
        const Radius.circular(2),
      ),
      earPaint,
    );

    // Layar status OLED
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.18, h * 0.43, w * 0.28, h * 0.18),
        const Radius.circular(4),
      ),
      Paint()..color = accentColor.withValues(alpha: 0.45),
    );

    // Bar sinyal di dalam layar
    final barPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(w * 0.23, h * 0.56),
      Offset(w * 0.23, h * 0.52),
      barPaint,
    );
    canvas.drawLine(
      Offset(w * 0.27, h * 0.56),
      Offset(w * 0.27, h * 0.49),
      barPaint,
    );
    canvas.drawLine(
      Offset(w * 0.31, h * 0.56),
      Offset(w * 0.31, h * 0.46),
      barPaint,
    );

    // Lampu LED indikator
    canvas.drawCircle(
      Offset(w * 0.54, h * 0.48),
      2.6,
      Paint()..color = const Color(0xFF34D399),
    );
    canvas.drawCircle(
      Offset(w * 0.61, h * 0.48),
      2.6,
      Paint()..color = const Color(0xFF60A5FA),
    );
    canvas.drawCircle(
      Offset(w * 0.54, h * 0.56),
      2.6,
      Paint()..color = Colors.white.withValues(alpha: 0.3),
    );
    canvas.drawCircle(
      Offset(w * 0.61, h * 0.56),
      2.6,
      Paint()..color = Colors.white.withValues(alpha: 0.3),
    );

    // Lubang ventilasi kanan
    final ventPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.22)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 4; i++) {
      final x = w * (0.70 + i * 0.045);
      canvas.drawLine(Offset(x, h * 0.44), Offset(x, h * 0.60), ventPaint);
    }

    // Gelombang sinyal di atas repeater
    final arcPaint = Paint()
      ..color = accentColor.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.30),
        width: w * 0.24,
        height: h * 0.22,
      ),
      3.6,
      2.2,
      false,
      arcPaint,
    );
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.30),
        width: w * 0.40,
        height: h * 0.36,
      ),
      3.7,
      2.0,
      false,
      arcPaint..color = accentColor.withValues(alpha: 0.22),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
