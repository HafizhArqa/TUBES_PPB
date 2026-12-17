import 'package:flutter/material.dart';
import '../../../core/theme/tera_theme.dart';

/// Elevated white rounded card container for authentication forms.
class AuthCardContainer extends StatelessWidget {
  const AuthCardContainer({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(24),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: TeraColors.cardBg,
        borderRadius: BorderRadius.circular(TeraRadius.card),
        border: Border.all(
          color: TeraColors.border.withValues(alpha: 0.7),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: TeraColors.textPrimary.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

