import 'package:flutter/material.dart';
import '../../../core/theme/tera_theme.dart';

/// Thin animated password strength bar matching the Register and Reset screens.
class PasswordStrengthBar extends StatelessWidget {
  const PasswordStrengthBar({
    super.key,
    required this.password,
  });

  final String password;

  double get _strengthFraction {
    if (password.isEmpty) return 0.0;
    int score = 0;
    if (password.length >= 6) score++;
    if (password.length >= 8) score++;
    if (RegExp(r'[A-Z]').hasMatch(password) &&
        RegExp(r'[a-z]').hasMatch(password)) {
      score++;
    }
    if (RegExp(r'\d').hasMatch(password)) score++;
    if (RegExp(r'[!@#\$%^&*(),.?":{}|<>_\-]').hasMatch(password)) score++;

    return (score / 5).clamp(0.18, 1.0);
  }

  Color get _barColor {
    if (password.isEmpty) return TeraColors.border;
    final f = _strengthFraction;
    if (f < 0.45) return TeraColors.danger;
    if (f < 0.75) return TeraColors.warning;
    return TeraColors.primaryBlue;
  }

  String get _strengthLabel {
    if (password.isEmpty) return '';
    final f = _strengthFraction;
    if (f < 0.45) return 'Lemah';
    if (f < 0.75) return 'Sedang';
    return 'Kuat';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: Container(
            height: 4,
            width: double.infinity,
            color: TeraColors.inputFill,
            child: Align(
              alignment: Alignment.centerLeft,
              child: AnimatedFractionallySizedBox(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOut,
                widthFactor: _strengthFraction,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  decoration: BoxDecoration(
                    color: _barColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (password.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            'Kekuatan sandi: $_strengthLabel',
            style: TextStyle(
              color: _barColor,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }
}

