import 'package:flutter/material.dart';
import '../../../core/theme/tera_theme.dart';

/// Displays the custom TERA logo mark inside an optional framed container.
class TeraLogoMark extends StatelessWidget {
  const TeraLogoMark({
    super.key,
    this.size = 40,
    this.isCircular = false,
    this.showFrame = true,
    this.backgroundColor,
    this.borderColor,
    this.borderRadius,
  });

  final double size;
  final bool isCircular;
  final bool showFrame;
  final Color? backgroundColor;
  final Color? borderColor;
  final double? borderRadius;

  @override
  Widget build(BuildContext context) {
    final imageSize = showFrame ? size * 0.58 : size;
    final logoImage = Image.asset(
      'assets/images/tera_logo.png',
      width: imageSize,
      height: imageSize,
      fit: BoxFit.contain,
    );

    if (!showFrame) {
      return SizedBox(
        width: size,
        height: size,
        child: Center(child: logoImage),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor ?? TeraColors.cardBg,
        shape: isCircular ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: isCircular
            ? null
            : BorderRadius.circular(borderRadius ?? size * 0.28),
        border: borderColor != null
            ? Border.all(color: borderColor!, width: 1.2)
            : null,
      ),
      child: Center(child: logoImage),
    );
  }
}

/// Full-width cobalt blue `#1849C6` hero header used on Login, Register, Forgot, and Reset.
class AuthBlueHeader extends StatelessWidget {
  const AuthBlueHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.showBackButton = false,
    this.companySubtitle,
    this.showBottomLeftArc = false,
  });

  final String title;
  final String subtitle;
  final bool showBackButton;
  final String? companySubtitle;
  final bool showBottomLeftArc;

  @override
  Widget build(BuildContext context) {
    final hasCompanySubtitle =
        companySubtitle != null && companySubtitle!.isNotEmpty;

    return ClipRect(
      child: Container(
        width: double.infinity,
        color: TeraColors.navy,
        child: Stack(
          children: [
            // Subtle decorative circular outline arcs matching reference mockups
            Positioned(
              top: -72,
              right: -64,
              child: IgnorePointer(
                child: Container(
                  width: 220,
                  height: 220,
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
            if (showBottomLeftArc)
              Positioned(
                bottom: -105,
                left: -75,
                child: IgnorePointer(
                  child: Container(
                    width: 210,
                    height: 210,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.10),
                        width: 1.2,
                      ),
                    ),
                  ),
                ),
              ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                showBackButton ? 16 : 24,
                20,
                26,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (showBackButton)
                    Row(
                      children: [
                        Material(
                          color: Colors.white,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => Navigator.of(context).maybePop(),
                            child: const SizedBox(
                              width: 40,
                              height: 40,
                              child: Icon(
                                Icons.chevron_left_rounded,
                                color: TeraColors.textPrimary,
                                size: 24,
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Center(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: const [
                                TeraLogoMark(
                                  size: 38,
                                  backgroundColor: Colors.white,
                                  borderRadius: 11,
                                ),
                                SizedBox(width: 10),
                                Text(
                                  'TERA',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 40),
                      ],
                    )
                  else
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const TeraLogoMark(
                          size: 44,
                          backgroundColor: Colors.white,
                          borderRadius: 12,
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'TERA',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                                height: 1.15,
                              ),
                            ),
                            if (hasCompanySubtitle) ...[
                              const SizedBox(height: 2),
                              Text(
                                companySubtitle!,
                                style: const TextStyle(
                                  color: TeraColors.heroSubtitleAccent,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  SizedBox(height: showBackButton ? 18 : 22),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 27,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: 13.5,
                      fontWeight: FontWeight.w400,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pure white header with bordered circular back button and centered TERA brand (Verify OTP).
class AuthWhiteBackHeader extends StatelessWidget {
  const AuthWhiteBackHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: TeraColors.cardBg,
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
      child: Row(
        children: [
          Material(
            color: TeraColors.cardBg,
            shape: const CircleBorder(
              side: BorderSide(color: TeraColors.border, width: 1.2),
            ),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => Navigator.of(context).maybePop(),
              child: const SizedBox(
                width: 40,
                height: 40,
                child: Icon(
                  Icons.chevron_left_rounded,
                  color: TeraColors.textPrimary,
                  size: 24,
                ),
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  TeraLogoMark(
                    size: 38,
                    backgroundColor: TeraColors.cardBg,
                    borderColor: TeraColors.border,
                    borderRadius: 11,
                  ),
                  SizedBox(width: 10),
                  Text(
                    'TERA',
                    style: TextStyle(
                      color: TeraColors.navy,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 40),
        ],
      ),
    );
  }
}

/// Legacy top white header retained for compatibility if referenced externally.
class AuthBrandHeader extends StatelessWidget {
  const AuthBrandHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return const AuthWhiteBackHeader();
  }
}
