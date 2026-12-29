import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Refined, GPU-smooth book-seal verification celebration displayed whenever
/// a 6-digit OTP is accepted (for both Registration and Password Recovery).
///
/// Choreographs:
/// 1. Expanding warm honey-gold & emerald parchment ripples
/// 2. Gently fluttering miniature folded book pages & sparkles
/// 3. Elastic emerald & gold verified medallion entrance
/// 4. Fluid hand-drawn checkmark via `PathMetric.extractPath`
/// 5. Calm editorial confirmation text & auto-advance callback
class OtpSuccessCelebration extends StatefulWidget {
  const OtpSuccessCelebration({
    super.key,
    required this.title,
    required this.subtitle,
    this.onCompleted,
    this.animationDuration = const Duration(milliseconds: 1100),
    this.holdDuration = const Duration(milliseconds: 220),
  });

  final String title;
  final String subtitle;
  final VoidCallback? onCompleted;
  final Duration animationDuration;
  final Duration holdDuration;

  @override
  State<OtpSuccessCelebration> createState() => _OtpSuccessCelebrationState();
}

class _OtpSuccessCelebrationState extends State<OtpSuccessCelebration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _completeTimer;
  bool _hasCompleted = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.animationDuration,
    );
    _controller.addStatusListener(_onStatusChanged);
    _controller.forward();
  }

  void _onStatusChanged(AnimationStatus status) {
    if (status == AnimationStatus.completed && !_hasCompleted) {
      _hasCompleted = true;
      if (widget.onCompleted == null) return;
      _completeTimer?.cancel();
      _completeTimer = Timer(widget.holdDuration, () {
        if (mounted) {
          widget.onCompleted?.call();
        }
      });
    }
  }

  @override
  void dispose() {
    _completeTimer?.cancel();
    _controller.removeStatusListener(_onStatusChanged);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;

        // Staggered intervals
        final badgeScaleT = Curves.easeOutBack.transform(
          ((t - 0.04) / 0.44).clamp(0.0, 1.0),
        );
        final badgeOpacity = ((t - 0.02) / 0.22).clamp(0.0, 1.0);
        final checkT = Curves.easeOutCubic.transform(
          ((t - 0.30) / 0.42).clamp(0.0, 1.0),
        );
        final textT = Curves.easeOutCubic.transform(
          ((t - 0.46) / 0.36).clamp(0.0, 1.0),
        );
        final progressBarT = Curves.easeInOut.transform(t);

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Animated medallion + ripples + fluttering miniature book pages
              SizedBox(
                width: 176,
                height: 156,
                child: CustomPaint(
                  painter: _OtpCelebrationPainter(
                    palette: palette,
                    progress: t,
                    badgeScale: badgeScaleT,
                    badgeOpacity: badgeOpacity,
                    checkProgress: checkT,
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // Editorial confirmation title
              Opacity(
                opacity: textT,
                child: Transform.translate(
                  offset: Offset(0, (1.0 - textT) * 10),
                  child: Text(
                    widget.title,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: palette.espressoBrown,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // Contextual subtitle
              Opacity(
                opacity: textT,
                child: Transform.translate(
                  offset: Offset(0, (1.0 - textT) * 12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      widget.subtitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: palette.mutedSepia,
                        height: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Quiet golden-emerald completion progress hairline
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: SizedBox(
                  width: 132,
                  height: 3.5,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ColoredBox(
                        color: palette.softBeige.withValues(alpha: 0.9),
                      ),
                      FractionallySizedBox(
                        alignment: AlignmentDirectional.centerStart,
                        widthFactor: progressBarT.clamp(0.05, 1.0),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: <Color>[
                                palette.honeyGold,
                                palette.success,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _OtpCelebrationPainter extends CustomPainter {
  const _OtpCelebrationPainter({
    required this.palette,
    required this.progress,
    required this.badgeScale,
    required this.badgeOpacity,
    required this.checkProgress,
  });

  final KitabiPalette palette;
  final double progress;
  final double badgeScale;
  final double badgeOpacity;
  final double checkProgress;

  static const List<double> _pageAngles = <double>[
    -2.65,
    -1.95,
    -1.15,
    -0.42,
    0.45,
    1.18,
    2.02,
    2.72,
  ];

  static const List<double> _sparkleAngles = <double>[
    -2.95,
    -2.30,
    -1.58,
    -0.78,
    -0.08,
    0.78,
    1.57,
    2.36,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final baseRadius = 38.0;

    // 1. Expanding warm emerald & honey-gold concentric ripples.
    final ripple1T = Curves.easeOutCubic.transform(
      (progress / 0.65).clamp(0.0, 1.0),
    );
    if (ripple1T > 0 && ripple1T < 1) {
      final radius = baseRadius + 42.0 * ripple1T;
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = palette.success.withValues(alpha: (1.0 - ripple1T) * 0.28)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0 * (1.0 - ripple1T * 0.5),
      );
    }

    final ripple2T = Curves.easeOutCubic.transform(
      ((progress - 0.10) / 0.68).clamp(0.0, 1.0),
    );
    if (ripple2T > 0 && ripple2T < 1) {
      final radius = baseRadius * 0.85 + 52.0 * ripple2T;
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = palette.honeyGold.withValues(alpha: (1.0 - ripple2T) * 0.34)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    }

    // 2. Fluttering miniature folded parchment pages bursting softly outward.
    final burstT = Curves.easeOutQuart.transform(
      ((progress - 0.08) / 0.78).clamp(0.0, 1.0),
    );
    if (burstT > 0.01) {
      final fadeOut = progress > 0.62
          ? (1.0 - ((progress - 0.62) / 0.38).clamp(0.0, 1.0))
          : 1.0;

      for (var i = 0; i < _pageAngles.length; i++) {
        final angle = _pageAngles[i];
        final maxDist = i.isEven ? 68.0 : 58.0;
        final dist = 24.0 + maxDist * burstT;
        final driftY = 7.0 * burstT * burstT;
        final pos = Offset(
          center.dx + math.cos(angle) * dist,
          center.dy + math.sin(angle) * dist + driftY,
        );
        final rotation = angle + 0.5 + (i.isEven ? 0.65 : -0.65) * burstT;
        final pageScale = (0.55 + 0.45 * math.sin(burstT * math.pi * 0.7))
            .clamp(0.4, 1.0);
        final alpha = (0.92 * fadeOut * (burstT * 3.0).clamp(0.0, 1.0))
            .clamp(0.0, 1.0);

        if (alpha > 0.02) {
          _drawMiniPaperPage(
            canvas: canvas,
            center: pos,
            angle: rotation,
            scale: pageScale,
            alpha: alpha,
            accentGold: i.isEven,
          );
        }
      }

      // Delicate golden & sage diamond sparkles
      for (var i = 0; i < _sparkleAngles.length; i++) {
        final angle = _sparkleAngles[i];
        final dist = 28.0 + (i.isEven ? 52.0 : 62.0) * burstT;
        final pos = Offset(
          center.dx + math.cos(angle) * dist,
          center.dy + math.sin(angle) * dist,
        );
        final alpha = (0.85 * fadeOut * (burstT * 3.2).clamp(0.0, 1.0))
            .clamp(0.0, 1.0);
        final r = (i.isEven ? 3.2 : 2.4) * (1.0 - 0.3 * burstT);
        if (alpha > 0.02) {
          final diamond = Path()
            ..moveTo(pos.dx, pos.dy - r)
            ..lineTo(pos.dx + r * 0.72, pos.dy)
            ..lineTo(pos.dx, pos.dy + r)
            ..lineTo(pos.dx - r * 0.72, pos.dy)
            ..close();
          canvas.drawPath(
            diamond,
            Paint()
              ..color = (i.isEven ? palette.honeyGold : palette.success)
                  .withValues(alpha: alpha),
          );
        }
      }
    }

    // 3. Central Emerald & Gold Verified Book-Seal Medallion.
    if (badgeOpacity > 0.01) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.scale(badgeScale.clamp(0.01, 1.35));

      // Soft emerald ambient glow
      canvas.drawCircle(
        Offset.zero,
        baseRadius + 10,
        Paint()
          ..color = palette.successSoft.withValues(alpha: 0.9 * badgeOpacity),
      );

      // Outer honey-gold hairline halo
      canvas.drawCircle(
        Offset.zero,
        baseRadius + 5.5,
        Paint()
          ..color = palette.honeyGold.withValues(alpha: 0.52 * badgeOpacity)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );

      // Soft elevation shadow
      canvas.drawCircle(
        const Offset(0, 5),
        baseRadius,
        Paint()
          ..color = palette.success.withValues(alpha: 0.24 * badgeOpacity)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      );

      // Emerald medallion fill gradient
      final medalRect = Rect.fromCircle(
        center: Offset.zero,
        radius: baseRadius,
      );
      canvas.drawCircle(
        Offset.zero,
        baseRadius,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              palette.success.withValues(alpha: badgeOpacity),
              Color.lerp(
                palette.success,
                palette.espressoDark,
                0.24,
              )!.withValues(alpha: badgeOpacity),
            ],
          ).createShader(medalRect),
      );

      // Inner warm-ivory crisp hairline ring
      canvas.drawCircle(
        Offset.zero,
        baseRadius - 4.5,
        Paint()
          ..color = palette.warmIvory.withValues(alpha: 0.30 * badgeOpacity)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );

      // 4. Hand-drawn animated checkmark stroked cleanly into place.
      if (checkProgress > 0.01) {
        final fullCheck = Path()
          ..moveTo(-14.5, 1.0)
          ..lineTo(-4.0, 11.5)
          ..lineTo(15.5, -10.5);

        final metrics = fullCheck.computeMetrics();
        final drawnPath = Path();
        for (final metric in metrics) {
          drawnPath.addPath(
            metric.extractPath(0, metric.length * checkProgress),
            Offset.zero,
          );
        }

        canvas.drawPath(
          drawnPath,
          Paint()
            ..color = palette.warmIvory
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4.2
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      }

      canvas.restore();
    }
  }

  void _drawMiniPaperPage({
    required Canvas canvas,
    required Offset center,
    required double angle,
    required double scale,
    required double alpha,
    required bool accentGold,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    canvas.scale(scale);

    const w = 9.0;
    const h = 11.5;
    const fold = 3.2;

    final pagePath = Path()
      ..moveTo(-w / 2, -h / 2)
      ..lineTo(w / 2 - fold, -h / 2)
      ..lineTo(w / 2, -h / 2 + fold)
      ..lineTo(w / 2, h / 2)
      ..lineTo(-w / 2, h / 2)
      ..close();

    final foldPath = Path()
      ..moveTo(w / 2 - fold, -h / 2)
      ..lineTo(w / 2 - fold, -h / 2 + fold)
      ..lineTo(w / 2, -h / 2 + fold)
      ..close();

    canvas.drawPath(
      pagePath,
      Paint()
        ..color = (accentGold ? palette.honeyGoldSoft : palette.warmIvory)
            .withValues(alpha: alpha),
    );
    canvas.drawPath(
      pagePath,
      Paint()
        ..color = (accentGold ? palette.honeyGold : palette.success).withValues(
          alpha: alpha * 0.8,
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9,
    );
    canvas.drawPath(
      foldPath,
      Paint()
        ..color = (accentGold ? palette.honeyGold : palette.success).withValues(
          alpha: alpha * 0.45,
        ),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _OtpCelebrationPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.badgeScale != badgeScale ||
        oldDelegate.badgeOpacity != badgeOpacity ||
        oldDelegate.checkProgress != checkProgress ||
        oldDelegate.palette != palette;
  }
}
