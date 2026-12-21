import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/tera_theme.dart';

/// Consistent labeled text field with soft `#F2F3FB` fill, required star,
/// and a single password visibility eye toggle.
class AuthTextField extends StatefulWidget {
  const AuthTextField({
    super.key,
    required this.label,
    required this.hintText,
    this.controller,
    this.isRequired = true,
    this.helperRightText,
    this.prefixIcon,
    this.prefixWidget,
    this.suffixIcon,
    this.isPassword = false,
    this.filled = true,
    this.fillColor,
    this.darkSurface = false,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.validator,
    this.onChanged,
    this.onFieldSubmitted,
    this.autofillHints,
  });

  final String label;
  final String hintText;
  final TextEditingController? controller;
  final bool isRequired;
  final String? helperRightText;
  final IconData? prefixIcon;
  final Widget? prefixWidget;
  final IconData? suffixIcon;
  final bool isPassword;
  final bool filled;
  final Color? fillColor;
  final bool darkSurface;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;
  final Iterable<String>? autofillHints;

  @override
  State<AuthTextField> createState() => _AuthTextFieldState();
}

class _AuthTextFieldState extends State<AuthTextField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    Widget? resolvedSuffix;
    if (widget.isPassword) {
      resolvedSuffix = IconButton(
        onPressed: () => setState(() => _obscure = !_obscure),
        icon: Icon(
          _obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
          size: 20,
          color: TeraColors.textSecondary,
        ),
        tooltip: _obscure ? 'Tampilkan kata sandi' : 'Sembunyikan kata sandi',
      );
    } else if (widget.suffixIcon != null) {
      resolvedSuffix = Icon(
        widget.suffixIcon,
        size: 19,
        color: TeraColors.textSecondary,
      );
    }

    final borderSide = widget.filled
        ? BorderSide.none
        : const BorderSide(color: TeraColors.border, width: 1);

    final labelColor = widget.darkSurface
        ? Colors.white
        : TeraColors.textPrimary;
    final starColor = widget.darkSurface
        ? const Color(0xFFFCA5A5)
        : TeraColors.danger;
    final helperColor = widget.darkSurface
        ? Colors.white.withValues(alpha: 0.72)
        : TeraColors.textMuted;
    final effectiveFillColor = widget.fillColor ??
        (widget.darkSurface
            ? Colors.white
            : (widget.filled ? TeraColors.inputFill : TeraColors.cardBg));
    final focusColor = widget.darkSurface
        ? const Color(0xFF60A5FA)
        : TeraColors.primaryBlue;
    final errorColor = widget.darkSurface
        ? const Color(0xFFFCA5A5)
        : TeraColors.danger;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.label.isNotEmpty) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: RichText(
                  text: TextSpan(
                    text: widget.label,
                    style: TextStyle(
                      color: labelColor,
                      fontSize: TeraFontSize.subtitle,
                      fontWeight: FontWeight.w600,
                    ),
                    children: [
                      if (widget.isRequired)
                        TextSpan(
                          text: ' *',
                          style: TextStyle(
                            color: starColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (widget.helperRightText != null)
                Text(
                  widget.helperRightText!,
                  style: TextStyle(
                    color: helperColor,
                    fontSize: TeraFontSize.description,
                    fontWeight: FontWeight.w500,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
        ],
        TextFormField(
          controller: widget.controller,
          obscureText: widget.isPassword && _obscure,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          inputFormatters: widget.inputFormatters,
          validator: widget.validator,
          onChanged: widget.onChanged,
          onFieldSubmitted: widget.onFieldSubmitted,
          autofillHints: widget.autofillHints,
          style: const TextStyle(
            color: TeraColors.textPrimary,
            fontSize: TeraFontSize.subtitle,
            fontWeight: FontWeight.w500,
          ),
          decoration: InputDecoration(
            hintText: widget.hintText,
            hintStyle: const TextStyle(
              color: TeraColors.textMuted,
              fontSize: TeraFontSize.description,
              fontWeight: FontWeight.w400,
            ),
            filled: true,
            fillColor: effectiveFillColor,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 15,
            ),
            prefixIcon: widget.prefixWidget ??
                (widget.prefixIcon != null
                    ? Icon(
                        widget.prefixIcon,
                        size: 19,
                        color: TeraColors.textSecondary,
                      )
                    : null),
            prefixIconConstraints: widget.prefixWidget != null
                ? const BoxConstraints(minWidth: 0, minHeight: 0)
                : null,
            suffixIcon: resolvedSuffix,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(TeraRadius.input),
              borderSide: borderSide,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(TeraRadius.input),
              borderSide: borderSide,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(TeraRadius.input),
              borderSide: BorderSide(color: focusColor, width: 1.6),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(TeraRadius.input),
              borderSide: BorderSide(color: errorColor, width: 1.3),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(TeraRadius.input),
              borderSide: BorderSide(color: errorColor, width: 1.6),
            ),
            errorStyle: TextStyle(
              color: errorColor,
              fontSize: TeraFontSize.description,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
