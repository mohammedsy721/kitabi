import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_colors.dart';

/// Silky 3D book-page open & fold route transition for [GoRouter].
///
/// Respects reading direction automatically:
/// - **Arabic (RTL)**: hinges along the **right spine** (`Alignment.centerRight`),
///   unfolding new pages smoothly from right to left and folding them back into
///   the right spine on pop.
/// - **English (LTR)**: hinges along the **left spine** (`Alignment.centerLeft`),
///   unfolding new pages smoothly from left to right and folding them back into
///   the left spine on pop.
///
/// Uses a GPU-composited [RepaintBoundary] + lightweight linear lighting overlays
/// so page turns stay continuously fluid at 60/120fps with zero stutter.
class KitabiPageTransition<T> extends CustomTransitionPage<T> {
  KitabiPageTransition({
    required super.child,
    super.key,
    super.name,
    super.arguments,
    super.restorationId,
    Duration duration = const Duration(milliseconds: 420),
    Duration reverseDuration = const Duration(milliseconds: 350),
  }) : super(
          transitionDuration: duration,
          reverseTransitionDuration: reverseDuration,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return _BookPageRouteTransition(
              animation: animation,
              secondaryAnimation: secondaryAnimation,
              child: child,
            );
          },
        );
}

class _BookPageRouteTransition extends StatelessWidget {
  const _BookPageRouteTransition({
    required this.animation,
    required this.secondaryAnimation,
    required this.child,
  });

  final Animation<double> animation;
  final Animation<double> secondaryAnimation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final palette = context.kitabiColors;
    final cachedChild = RepaintBoundary(child: child);

    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[animation, secondaryAnimation]),
      child: cachedChild,
      builder: (context, pageChild) {
        final rawPrimary = animation.value;
        final rawSecondary = secondaryAnimation.value;

        // Zero transform overhead once the route is completely settled.
        if (rawPrimary >= 0.9995 && rawSecondary <= 0.0005) {
          return pageChild!;
        }

        final primaryT = animation.status == AnimationStatus.reverse
            ? Curves.easeInOutCubic.transform(rawPrimary)
            : Curves.easeOutCubic.transform(rawPrimary);
        final secondaryT = Curves.easeInOutCubic.transform(rawSecondary);
        final fold = (1.0 - primaryT).clamp(0.0, 1.0);

        Widget current = pageChild!;

        // 1) Underneath page subtly settles into the book spread under a soft
        //    sweeping shadow cast by the incoming page above it.
        if (secondaryT > 0.001) {
          final settleScale = lerpDouble(1.0, 0.968, secondaryT)!;
          final shadowAlpha = (0.18 * secondaryT).clamp(0.0, 0.20);
          current = Transform.scale(
            scale: settleScale,
            alignment: isRtl ? Alignment.centerRight : Alignment.centerLeft,
            child: Stack(
              fit: StackFit.passthrough,
              children: [
                current,
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: isRtl
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          end: isRtl
                              ? Alignment.centerLeft
                              : Alignment.centerRight,
                          colors: [
                            palette.espressoDark.withValues(
                              alpha: shadowAlpha * 1.15,
                            ),
                            palette.espressoDark.withValues(
                              alpha: shadowAlpha * 0.55,
                            ),
                            palette.espressoDark.withValues(
                              alpha: shadowAlpha * 0.15,
                            ),
                          ],
                          stops: const [0.0, 0.45, 1.0],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        // 2) Entering / leaving page unfolds from or folds back toward the
        //    book's binding spine in continuous 3D perspective.
        if (fold > 0.001) {
          final hingeAlignment =
              isRtl ? Alignment.centerRight : Alignment.centerLeft;
          final angle = (isRtl ? -1.0 : 1.0) * fold * (math.pi * 0.34);
          final matrix = Matrix4.identity()
            ..setEntry(3, 2, 0.00105)
            ..rotateY(angle);

          final opacity = (primaryT / 0.22).clamp(0.0, 1.0);
          final creaseAlpha = (0.16 * fold).clamp(0.0, 0.18);
          final sheenAlpha = (0.10 * math.sin(fold * math.pi)).clamp(0.0, 0.12);

          current = Opacity(
            opacity: opacity,
            child: Transform(
              alignment: hingeAlignment,
              transform: matrix,
              child: Stack(
                fit: StackFit.passthrough,
                children: [
                  current,
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          border: BorderDirectional(
                            end: BorderSide(
                              color: palette.honeyGold.withValues(
                                alpha: 0.42 * fold,
                              ),
                              width: 1.2,
                            ),
                          ),
                          gradient: LinearGradient(
                            begin: hingeAlignment,
                            end: isRtl
                                ? Alignment.centerLeft
                                : Alignment.centerRight,
                            colors: [
                              palette.espressoDark.withValues(
                                alpha: creaseAlpha,
                              ),
                              Colors.white.withValues(alpha: sheenAlpha),
                              palette.espressoDark.withValues(
                                alpha: creaseAlpha * 0.35,
                              ),
                            ],
                            stops: const [0.0, 0.28, 1.0],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return current;
      },
    );
  }
}
