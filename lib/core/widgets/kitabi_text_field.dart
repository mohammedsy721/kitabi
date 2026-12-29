import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Warm paper-styled text input with animated focus border/glow, floating label,
/// optional password visibility toggle, and horizontal error shake animation.
class KitabiTextField extends StatefulWidget {
  const KitabiTextField({
    super.key,
    this.controller,
    this.focusNode,
    this.labelText,
    this.hintText,
    this.errorText,
    this.prefixIcon,
    this.suffixIcon,
    this.obscureText = false,
    this.enabled = true,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.autovalidateMode,
    this.textDirection,
    this.maxLines = 1,
    this.validator,
    this.onChanged,
    this.onFieldSubmitted,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? labelText;
  final String? hintText;
  final String? errorText;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final bool obscureText;
  final bool enabled;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final AutovalidateMode? autovalidateMode;
  final TextDirection? textDirection;
  final int maxLines;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;

  @override
  State<KitabiTextField> createState() => _KitabiTextFieldState();
}

class _KitabiTextFieldState extends State<KitabiTextField>
    with SingleTickerProviderStateMixin {
  late final FocusNode _focusNode;
  late final bool _ownsFocusNode;
  late final AnimationController _shakeController;
  late bool _obscured;
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _ownsFocusNode = widget.focusNode == null;
    _focusNode = widget.focusNode ?? FocusNode();
    _focusNode.addListener(_handleFocusChange);
    _obscured = widget.obscureText;

    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
  }

  @override
  void didUpdateWidget(covariant KitabiTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldHasError =
        oldWidget.errorText != null && oldWidget.errorText!.isNotEmpty;
    final newHasError =
        widget.errorText != null && widget.errorText!.isNotEmpty;

    if (newHasError && (!oldHasError || oldWidget.errorText != widget.errorText)) {
      _triggerShake();
    }
    if (oldWidget.obscureText != widget.obscureText) {
      _obscured = widget.obscureText;
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    if (_ownsFocusNode) {
      _focusNode.dispose();
    }
    _shakeController.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    if (mounted && _isFocused != _focusNode.hasFocus) {
      setState(() => _isFocused = _focusNode.hasFocus);
    }
  }

  void _triggerShake() {
    _shakeController.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.kitabiColors;
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;

    final Color glowColor;
    if (hasError) {
      glowColor = palette.error.withValues(alpha: 0.14);
    } else if (_isFocused) {
      glowColor = palette.espressoBrown.withValues(alpha: 0.11);
    } else {
      glowColor = Colors.transparent;
    }

    final Color iconColor;
    if (hasError) {
      iconColor = palette.error;
    } else if (_isFocused) {
      iconColor = palette.espressoBrown;
    } else {
      iconColor = palette.mutedSepia;
    }

    Widget? resolvedSuffix = widget.suffixIcon;
    if (widget.obscureText && resolvedSuffix == null) {
      resolvedSuffix = IconButton(
        onPressed: () => setState(() => _obscured = !_obscured),
        icon: Icon(
          _obscured ? PhosphorIconsRegular.eye : PhosphorIconsRegular.eyeSlash,
          size: 20,
          color: iconColor,
        ),
      );
    } else if (hasError && resolvedSuffix == null) {
      resolvedSuffix = Icon(
        PhosphorIconsRegular.warningCircle,
        size: 20,
        color: palette.error,
      );
    }

    return AnimatedBuilder(
      animation: _shakeController,
      builder: (context, child) {
        final progress = _shakeController.value;
        final offsetX = progress == 0
            ? 0.0
            : math.sin(progress * math.pi * 6) * 7.0 * (1.0 - progress);
        return Transform.translate(
          offset: Offset(offsetX, 0),
          child: child,
        );
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(KitabiTheme.controlRadius),
          boxShadow: [
            if (_isFocused || hasError)
              BoxShadow(
                color: glowColor,
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
          ],
        ),
        child: TextFormField(
          controller: widget.controller,
          focusNode: _focusNode,
          obscureText: _obscured,
          enabled: widget.enabled,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          inputFormatters: widget.inputFormatters,
          autovalidateMode: widget.autovalidateMode,
          textDirection: widget.textDirection,
          maxLines: widget.obscureText ? 1 : widget.maxLines,
          style: theme.textTheme.bodyLarge?.copyWith(color: palette.deepInk),
          cursorColor: palette.espressoBrown,
          validator: (value) {
            final result = widget.validator?.call(value);
            if (result != null && result.isNotEmpty) {
              _triggerShake();
            }
            return result;
          },
          onChanged: widget.onChanged,
          onFieldSubmitted: widget.onFieldSubmitted,
          decoration: InputDecoration(
            labelText: widget.labelText,
            hintText: widget.hintText,
            hintTextDirection: Directionality.of(context),
            errorText: widget.errorText,
            errorMaxLines: 2,
            floatingLabelBehavior: FloatingLabelBehavior.auto,
            prefixIcon: widget.prefixIcon != null
                ? AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      widget.prefixIcon,
                      size: 20,
                      color: iconColor,
                    ),
                  )
                : null,
            suffixIcon: resolvedSuffix,
          ),
        ),
      ),
    );
  }
}
