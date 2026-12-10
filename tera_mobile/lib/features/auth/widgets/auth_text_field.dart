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
                    style: const TextStyle(
                      color: TeraColors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                    children: [
                      if (widget.isRequired)
                        const TextSpan(
                          text: ' *',
                          style: TextStyle(
                            color: TeraColors.danger,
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
                  style: const TextStyle(
                    color: TeraColors.textMuted,
                    fontSize: 11.5,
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
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
          decoration: InputDecoration(
            hintText: widget.hintText,
            hintStyle: const TextStyle(
              color: TeraColors.textMuted,
              fontSize: 14,
              fontWeight: FontWeight.w400,
            ),
            filled: true,
            fillColor: widget.fillColor ??
                (widget.filled ? TeraColors.inputFill : TeraColors.cardBg),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 16,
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
              borderSide: const BorderSide(
                color: TeraColors.primaryBlue,
                width: 1.5,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(TeraRadius.input),
              borderSide: const BorderSide(
                color: TeraColors.danger,
                width: 1.2,
              ),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(TeraRadius.input),
              borderSide: const BorderSide(
                color: TeraColors.danger,
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
