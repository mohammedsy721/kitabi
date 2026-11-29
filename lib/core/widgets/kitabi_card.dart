import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Warm paper-styled card container (`16px` radius, subtle border & shadow)
/// with gentle entrance slide/fade and tactile tap micro-interaction.
class KitabiCard extends StatefulWidget {
  const KitabiCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.backgroundColor,
    this.borderColor,
    this.animateEntrance = true,
    this.entranceDelay = Duration.zero,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final Color? backgroundColor;
  final Color? borderColor;
  final bool animateEntrance;
  final Duration entranceDelay;

  @override
  State<KitabiCard> createState() => _KitabiCardState();
}

class _KitabiCardState extends State<KitabiCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pressController;
  bool _isPressed = false;

  static const _spring = SpringDescription(
    mass: 1.0,
    stiffness: 500.0,
    damping: 26.0,
  );

  @override
  void initState() {
    super.initState();
    _pressController = AnimationController.unbounded(vsync: this, value: 1.0);
  }

  @override
  void dispose() {
    _pressController.dispose();
    super.dispose();
  }

  void _setPressed(bool pressed) {
    if (widget.onTap == null) return;
    setState(() => _isPressed = pressed);
    final simulation = SpringSimulation(
      _spring,
      _pressController.value,
      pressed ? 0.98 : 1.0,
      0,
    );
    _pressController.animateWith(simulation);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final resolvedBg = widget.backgroundColor ?? palette.warmIvory;
    final resolvedBorder = _isPressed
        ? palette.honeyGold
        : (widget.borderColor ?? palette.parchmentBorder);

    Widget card = AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      margin: widget.margin,
      padding: widget.padding,
      decoration: BoxDecoration(
        color: resolvedBg,
        borderRadius: BorderRadius.circular(KitabiTheme.cardRadius),
        border: Border.all(color: resolvedBorder, width: _isPressed ? 1.4 : 1),
        boxShadow: palette.cardShadows,
      ),
      child: widget.child,
    );

    if (widget.onTap != null) {
      card = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) {
          _setPressed(false);
          widget.onTap?.call();
        },
        onTapCancel: () => _setPressed(false),
        child: AnimatedBuilder(
          animation: _pressController,
          builder: (context, child) {
            return Transform.scale(
              scale: _pressController.value.clamp(0.94, 1.02),
              child: child,
            );
          },
          child: card,
        ),
      );
    }

    if (!widget.animateEntrance) return card;

    return card
        .animate(delay: widget.entranceDelay)
        .fadeIn(
          duration: const Duration(milliseconds: 360),
          curve: Curves.easeOutCubic,
        )
        .slideY(
          begin: 0.05,
          end: 0,
          duration: const Duration(milliseconds: 360),
          curve: Curves.easeOutCubic,
        );
  }
}
