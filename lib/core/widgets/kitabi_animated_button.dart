import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Visual variant for [KitabiAnimatedButton].
enum KitabiButtonVariant {
  primary,
  secondary,
  accent,
}

/// Tactile, animated button with spring tap scale-down, smooth loading spinner
/// transition, and subtle warm shimmer sweep.
class KitabiAnimatedButton extends StatefulWidget {
  const KitabiAnimatedButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = KitabiButtonVariant.primary,
    this.isLoading = false,
    this.enableShimmer = true,
    this.leadingIcon,
    this.trailingIcon,
    this.expanded = false,
    this.height = 52,
  });

  final String label;
  final VoidCallback? onPressed;
  final KitabiButtonVariant variant;
  final bool isLoading;
  final bool enableShimmer;
  final IconData? leadingIcon;
  final IconData? trailingIcon;
  final bool expanded;
  final double height;

  @override
  State<KitabiAnimatedButton> createState() => _KitabiAnimatedButtonState();
}

class _KitabiAnimatedButtonState extends State<KitabiAnimatedButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _scaleController;
  static const _springDescription = SpringDescription(
    mass: 1.0,
    stiffness: 560.0,
    damping: 24.0,
  );

  bool get _isInteractive => widget.onPressed != null && !widget.isLoading;

  @override
  void initState() {
    super.initState();
    _scaleController = AnimationController.unbounded(
      vsync: this,
      value: 1.0,
    );
  }

  @override
  void dispose() {
    _scaleController.dispose();
    super.dispose();
  }

  void _animateScaleTo(double target) {
    final simulation = SpringSimulation(
      _springDescription,
      _scaleController.value,
      target,
      0,
    );
    _scaleController.animateWith(simulation);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.kitabiColors;

    final Color backgroundColor;
    final Color foregroundColor;
    final Color? borderColor;
    final Color shimmerTint;

    switch (widget.variant) {
      case KitabiButtonVariant.primary:
        backgroundColor = _isInteractive || widget.isLoading
            ? palette.espressoBrown
            : palette.softBeige;
        foregroundColor = _isInteractive || widget.isLoading
            ? palette.warmIvory
            : palette.mutedSepia;
        borderColor = null;
        shimmerTint = palette.honeyGoldLight.withValues(alpha: 0.24);
      case KitabiButtonVariant.secondary:
        backgroundColor = palette.warmIvory;
        foregroundColor = _isInteractive || widget.isLoading
            ? palette.espressoBrown
            : palette.mutedSepia;
        borderColor = palette.parchmentBorder;
        shimmerTint = palette.honeyGold.withValues(alpha: 0.14);
      case KitabiButtonVariant.accent:
        backgroundColor = _isInteractive || widget.isLoading
            ? palette.honeyGold
            : palette.softBeige;
        foregroundColor = _isInteractive || widget.isLoading
            ? palette.deepInk
            : palette.mutedSepia;
        borderColor = null;
        shimmerTint = palette.warmIvory.withValues(alpha: 0.34);
    }

    Widget buttonBody = AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      height: widget.height,
      constraints: BoxConstraints(
        minWidth: widget.expanded ? double.infinity : 120,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(KitabiTheme.controlRadius),
        border: borderColor != null
            ? Border.all(color: borderColor, width: 1.2)
            : null,
        boxShadow: _isInteractive && widget.variant != KitabiButtonVariant.secondary
            ? [
                BoxShadow(
                  color: palette.espressoBrown.withValues(alpha: 0.16),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: Center(
        widthFactor: widget.expanded ? null : 1.0,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: widget.isLoading
              ? SizedBox(
                  key: const ValueKey('loading'),
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.3,
                    valueColor: AlwaysStoppedAnimation<Color>(foregroundColor),
                  ),
                )
              : Row(
                  key: const ValueKey('content'),
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (widget.leadingIcon != null) ...[
                      Icon(widget.leadingIcon, size: 19, color: foregroundColor),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Text(
                        widget.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: foregroundColor,
                        ),
                      ),
                    ),
                    if (widget.trailingIcon != null) ...[
                      const SizedBox(width: 8),
                      Icon(
                        widget.trailingIcon,
                        size: 18,
                        color: foregroundColor,
                      ),
                    ],
                  ],
                ),
        ),
      ),
    );

    if (widget.enableShimmer && _isInteractive) {
      buttonBody = buttonBody
          .animate(onPlay: (controller) => controller.repeat())
          .shimmer(
            delay: const Duration(milliseconds: 2200),
            duration: const Duration(milliseconds: 1100),
            color: shimmerTint,
          );
    }

    return Semantics(
      button: true,
      enabled: _isInteractive,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _isInteractive ? (_) => _animateScaleTo(0.955) : null,
        onTapUp: _isInteractive
            ? (_) {
                _animateScaleTo(1.0);
                widget.onPressed?.call();
              }
            : null,
        onTapCancel: _isInteractive ? () => _animateScaleTo(1.0) : null,
        child: AnimatedBuilder(
          animation: _scaleController,
          builder: (context, child) {
            return Transform.scale(
              scale: _scaleController.value.clamp(0.90, 1.05),
              child: child,
            );
          },
          child: buttonBody,
        ),
      ),
    );
  }
}
