import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/tera_theme.dart';

/// 6-digit OTP input row matching the updated Stitch mockup:
/// - Unfocused boxes (empty or filled): soft `#F2F3FB` fill, borderless.
/// - Focused box: crisp `#FFFFFF` fill with 2px `#1849C6` border.
/// - Empty boxes display a centered muted dot (`•`).
/// - Filled boxes display bold `#0F172A` digits with no underline bar.
/// - Supports auto-advance, backspace back-navigation, and 6-digit paste.
class OtpDigitField extends StatefulWidget {
  const OtpDigitField({
    super.key,
    required this.onChanged,
    this.onCompleted,
    this.length = 8,
  });

  final int length;
  final ValueChanged<String> onChanged;
  final ValueChanged<String>? onCompleted;

  @override
  State<OtpDigitField> createState() => OtpDigitFieldState();
}

class OtpDigitFieldState extends State<OtpDigitField> {
  late final List<TextEditingController> _controllers;
  late final List<FocusNode> _focusNodes;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(widget.length, (_) => TextEditingController());
    _focusNodes = List.generate(widget.length, (index) {
      final node = FocusNode();
      node.addListener(() {
        if (mounted) setState(() {});
      });
      return node;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _focusNodes.isNotEmpty) {
        _focusNodes[0].requestFocus();
      }
    });
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  /// Clears all OTP boxes and focuses the first box.
  void clear() {
    for (final c in _controllers) {
      c.clear();
    }
    _notifyChange();
    if (_focusNodes.isNotEmpty) {
      _focusNodes[0].requestFocus();
    }
    setState(() {});
  }

  String get currentCode => _controllers.map((c) => c.text).join();

  void _notifyChange() {
    final code = currentCode;
    widget.onChanged(code);
    if (code.length == widget.length) {
      widget.onCompleted?.call(code);
    }
  }

  void _handleTextChanged(int index, String rawValue) {
    final digitsOnly = rawValue.replaceAll(RegExp(r'\D'), '');

    if (digitsOnly.length > 1) {
      final startIndex = digitsOnly.length >= widget.length ? 0 : index;
      for (var i = 0; i < digitsOnly.length; i++) {
        final target = startIndex + i;
        if (target >= widget.length) break;
        _controllers[target].text = digitsOnly[i];
      }
      final nextFocus =
          (startIndex + digitsOnly.length).clamp(0, widget.length - 1);
      _focusNodes[nextFocus].requestFocus();
      _notifyChange();
      setState(() {});
      return;
    }

    if (digitsOnly.isNotEmpty) {
      _controllers[index].text = digitsOnly;
      _controllers[index].selection = const TextSelection.collapsed(offset: 1);
      if (index + 1 < widget.length) {
        _focusNodes[index + 1].requestFocus();
      } else {
        _focusNodes[index].unfocus();
      }
    } else {
      _controllers[index].clear();
    }

    _notifyChange();
    setState(() {});
  }

  KeyEventResult _handleKeyEvent(int index, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.backspace &&
        _controllers[index].text.isEmpty &&
        index > 0) {
      _controllers[index - 1].clear();
      _focusNodes[index - 1].requestFocus();
      _notifyChange();
      setState(() {});
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final isCompact = widget.length > 6;
    final sideGap = isCompact ? 2.5 : 4.0;
    final boxHeight = isCompact ? 50.0 : 58.0;
    final digitFontSize = isCompact ? 18.0 : 20.0;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(widget.length, (index) {
        final hasText = _controllers[index].text.isNotEmpty;
        final isFocused = _focusNodes[index].hasFocus;

        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              left: index == 0 ? 0 : sideGap,
              right: index == widget.length - 1 ? 0 : sideGap,
            ),
            child: Focus(
              onKeyEvent: (_, event) => _handleKeyEvent(index, event),
              child: GestureDetector(
                onTap: () => _focusNodes[index].requestFocus(),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 140),
                  height: boxHeight,
                  decoration: BoxDecoration(
                    color: isFocused
                        ? TeraColors.cardBg
                        : TeraColors.inputFill,
                    borderRadius: BorderRadius.circular(
                      isCompact ? 10 : TeraRadius.input,
                    ),
                    border: isFocused
                        ? Border.all(
                            color: TeraColors.primaryBlue,
                            width: 2,
                          )
                        : null,
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      if (!hasText)
                        Text(
                          '•',
                          style: TextStyle(
                            color: TeraColors.textSecondary,
                            fontSize: digitFontSize,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      TextField(
                        controller: _controllers[index],
                        focusNode: _focusNodes[index],
                        textAlign: TextAlign.center,
                        keyboardType: TextInputType.number,
                        maxLength: widget.length,
                        showCursor: false,
                        style: TextStyle(
                          color: TeraColors.textPrimary,
                          fontSize: digitFontSize,
                          fontWeight: FontWeight.w700,
                          height: 1.1,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(
                          counterText: '',
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: EdgeInsets.zero,
                          isDense: true,
                        ),
                        onChanged: (value) => _handleTextChanged(index, value),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}
