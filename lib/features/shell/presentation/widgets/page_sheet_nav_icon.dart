import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// A bespoke book-page / parchment-sheet icon for Kitabi's bottom navigation
/// bar.
///
/// Renders a miniature layered paper sheet with an RTL/LTR-aware dog-ear
/// folded corner, subtle ruled paper lines, and an animated honey-gold
/// bookmark ribbon on the active tab, with the tab's symbol stamped in ink
/// onto the page.
class PageSheetNavIcon extends StatelessWidget {
  const PageSheetNavIcon({
    super.key,
    required this.icon,
    required this.activeIcon,
    required this.isSelected,
    this.width = 34,
    this.height = 34,
  });

  final IconData icon;
  final IconData activeIcon;
  final bool isSelected;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: isSelected ? 1.0 : 0.0),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      builder: (context, progress, _) {
        final t = progress.clamp(0.0, 1.0);
        final baseDim = width < height ? width : height;
        final liftY = -1.6 * t;
        final scale = 1.0 + 0.06 * t;
        final tilt = (isRtl ? 1.0 : -1.0) * 0.045 * t;
        final iconSize = baseDim * lerpDouble(0.40, 0.43, t)!;
        final iconColor = Color.lerp(
          palette.mutedSepia,
          palette.espressoBrown,
          t,
        )!;

        return Transform.translate(
          offset: Offset(0, liftY),
          child: Transform.rotate(
            angle: tilt,
            child: Transform.scale(
              scale: scale,
              child: SizedBox(
                width: width,
                height: height,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _PageSheetPainter(
                          palette: palette,
                          selectionProgress: t,
                          isRtl: isRtl,
                        ),
                      ),
                    ),
                    Align(
                      alignment: const Alignment(0, 0.08),
                      child: Icon(
                        isSelected ? activeIcon : icon,
                        size: iconSize,
                        color: iconColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PageSheetPainter extends CustomPainter {
  const _PageSheetPainter({
    required this.palette,
    required this.selectionProgress,
    required this.isRtl,
  });

  final KitabiPalette palette;
  final double selectionProgress;
  final bool isRtl;

  @override
  void paint(Canvas canvas, Size size) {
    final t = selectionProgress.clamp(0.0, 1.0);

    if (isRtl) {
      canvas.save();
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }

    final w = size.width;
    final h = size.height;
    final strokeScale = (w < h ? w : h) / 34.0;

    final left = w * 0.12;
    final right = w * 0.88;
    final top = h * 0.08;
    final bottom = h * 0.91;
    final pw = right - left;
    final ph = bottom - top;
    final cornerRadius = pw * 0.14;
    final foldSize = pw * lerpDouble(0.27, 0.30, t)!;
    final bottomLift = ph * 0.032 * (0.45 + 0.55 * t);

    final mainPagePath = _buildPagePath(
      left: left,
      top: top,
      right: right,
      bottom: bottom,
      radius: cornerRadius,
      fold: foldSize,
      bottomLift: bottomLift,
    );

    // 1. Subtle stacked under-page peeking behind the main sheet.
    canvas.save();
    final center = Offset((left + right) / 2, (top + bottom) / 2);
    canvas.translate(
      center.dx - w * lerpDouble(0.032, 0.062, t)!,
      center.dy + h * lerpDouble(0.025, 0.048, t)!,
    );
    canvas.rotate(-0.055 * (0.35 + 0.65 * t));
    canvas.translate(-center.dx, -center.dy);

    final backPagePath = _buildPagePath(
      left: left,
      top: top,
      right: right,
      bottom: bottom,
      radius: cornerRadius,
      fold: foldSize * 0.72,
      bottomLift: bottomLift * 0.4,
    );
    final backFillPaint = Paint()
      ..color = Color.lerp(
        palette.softBeige.withValues(alpha: 0.78),
        palette.honeyGoldLight.withValues(alpha: 0.44),
        t,
      )!
      ..style = PaintingStyle.fill;
    final backBorderPaint = Paint()
      ..color = Color.lerp(
        palette.parchmentBorder,
        palette.honeyGoldLight.withValues(alpha: 0.68),
        t,
      )!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85 * strokeScale
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(backPagePath, backFillPaint);
    canvas.drawPath(backPagePath, backBorderPaint);
    canvas.restore();

    // 2. Soft elevation shadow beneath the front sheet.
    canvas.save();
    canvas.translate(0, lerpDouble(0.9, 1.9, t)! * strokeScale);
    final shadowPaint = Paint()
      ..color = palette.espressoDark.withValues(
        alpha: lerpDouble(0.09, 0.34, t)!,
      )
      ..maskFilter = MaskFilter.blur(
        BlurStyle.normal,
        lerpDouble(1.1, 2.2, t)! * strokeScale,
      );
    canvas.drawPath(mainPagePath, shadowPaint);
    canvas.restore();

    // 3. Main parchment sheet fill.
    final pageRect = Rect.fromLTRB(left, top, right, bottom);
    final pageFillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          palette.warmIvory,
          Color.lerp(
            palette.softBeige.withValues(alpha: 0.82),
            palette.honeyGoldSoft,
            t,
          )!,
        ],
      ).createShader(pageRect)
      ..style = PaintingStyle.fill;
    canvas.drawPath(mainPagePath, pageFillPaint);

    // 4. Subtle book-spine inner margin rule & miniature bottom ink lines.
    final spineRulePaint = Paint()
      ..color = Color.lerp(
        palette.mutedSepia.withValues(alpha: 0.13),
        palette.honeyGold.withValues(alpha: 0.30),
        t,
      )!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.75 * strokeScale
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(left + pw * 0.13, top + ph * 0.18),
      Offset(left + pw * 0.13, bottom - ph * 0.17),
      spineRulePaint,
    );

    final footerLinePaint = Paint()
      ..color = Color.lerp(
        palette.mutedSepia.withValues(alpha: 0.24),
        palette.honeyGold.withValues(alpha: 0.56),
        t,
      )!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.95 * strokeScale
      ..strokeCap = StrokeCap.round;

    final footerY1 = bottom - ph * 0.145;
    canvas.drawLine(
      Offset(left + pw * 0.25, footerY1),
      Offset(right - pw * 0.21, footerY1),
      footerLinePaint,
    );

    final footerY2 = bottom - ph * 0.082;
    canvas.drawLine(
      Offset(left + pw * 0.33, footerY2),
      Offset(right - pw * 0.31, footerY2),
      footerLinePaint..strokeWidth = 0.8 * strokeScale,
    );

    // 5. Crisp main page border.
    final pageBorderPaint = Paint()
      ..color = Color.lerp(
        palette.mutedSepia.withValues(alpha: 0.52),
        palette.honeyGoldLight,
        t,
      )!
      ..style = PaintingStyle.stroke
      ..strokeWidth = lerpDouble(1.05, 1.2, t)! * strokeScale
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(mainPagePath, pageBorderPaint);

    // 6. Cast shadow directly below the folded dog-ear flap.
    final foldShadowPath = Path()
      ..moveTo(right - foldSize, top + foldSize)
      ..lineTo(right, top + foldSize)
      ..lineTo(right, top + foldSize + pw * 0.11)
      ..lineTo(right - foldSize + pw * 0.06, top + foldSize + pw * 0.065)
      ..close();
    final foldShadowPaint = Paint()
      ..color = palette.espressoBrown.withValues(
        alpha: lerpDouble(0.08, 0.20, t)!,
      )
      ..style = PaintingStyle.fill;
    canvas.drawPath(foldShadowPath, foldShadowPaint);

    // 7. Folded dog-ear corner flap.
    final foldRadius = foldSize * 0.22;
    final foldPath = Path()
      ..moveTo(right - foldSize, top)
      ..lineTo(right - foldSize, top + foldSize - foldRadius)
      ..quadraticBezierTo(
        right - foldSize,
        top + foldSize,
        right - foldSize + foldRadius,
        top + foldSize,
      )
      ..lineTo(right, top + foldSize)
      ..close();

    final foldRect = Rect.fromLTWH(
      right - foldSize,
      top,
      foldSize,
      foldSize,
    );
    final foldFillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          Color.lerp(palette.softBeige, palette.honeyGoldLight, t)!,
          Color.lerp(palette.parchmentBorder, palette.honeyGold, t)!,
        ],
      ).createShader(foldRect)
      ..style = PaintingStyle.fill;

    final foldStrokePaint = Paint()
      ..color = Color.lerp(
        palette.mutedSepia.withValues(alpha: 0.52),
        palette.espressoBrown.withValues(alpha: 0.36),
        t,
      )!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9 * strokeScale
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(foldPath, foldFillPaint);
    canvas.drawPath(foldPath, foldStrokePaint);

    // 8. Miniature honey-gold bookmark ribbon unfurling at top edge when active.
    if (t > 0.02) {
      final bx = left + pw * 0.26;
      final bw = pw * 0.16;
      final bh = ph * 0.195 * t;
      final bookmarkTop = top - 0.6 * strokeScale * t;

      final bookmarkPath = Path()
        ..moveTo(bx - bw / 2, bookmarkTop)
        ..lineTo(bx + bw / 2, bookmarkTop)
        ..lineTo(bx + bw / 2, top + bh)
        ..lineTo(bx, top + bh - bw * 0.42 * t)
        ..lineTo(bx - bw / 2, top + bh)
        ..close();

      final bookmarkFillPaint = Paint()
        ..color = palette.honeyGold.withValues(alpha: t)
        ..style = PaintingStyle.fill;
      final bookmarkStrokePaint = Paint()
        ..color = palette.espressoBrown.withValues(alpha: 0.28 * t)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.65 * strokeScale
        ..strokeJoin = StrokeJoin.round;

      canvas.drawPath(bookmarkPath, bookmarkFillPaint);
      canvas.drawPath(bookmarkPath, bookmarkStrokePaint);
    }

    if (isRtl) {
      canvas.restore();
    }
  }

  Path _buildPagePath({
    required double left,
    required double top,
    required double right,
    required double bottom,
    required double radius,
    required double fold,
    required double bottomLift,
  }) {
    final midX = (left + right) / 2;
    return Path()
      ..moveTo(left + radius, top)
      ..lineTo(right - fold, top)
      ..lineTo(right, top + fold)
      ..lineTo(right, bottom - radius)
      ..quadraticBezierTo(right, bottom, right - radius, bottom)
      ..quadraticBezierTo(midX, bottom - bottomLift, left + radius, bottom)
      ..quadraticBezierTo(left, bottom, left, bottom - radius)
      ..lineTo(left, top + radius)
      ..quadraticBezierTo(left, top, left + radius, top)
      ..close();
  }

  @override
  bool shouldRepaint(covariant _PageSheetPainter oldDelegate) {
    return oldDelegate.selectionProgress != selectionProgress ||
        oldDelegate.isRtl != isRtl ||
        oldDelegate.palette != palette;
  }
}
