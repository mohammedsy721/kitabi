import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Bespoke embossed open-book & honey-gold crest emblem for Kitabi (كتابي).
///
/// Uses theme colors strictly via `Theme.of(context)` and [KitabiPalette].
class KitabiLogoMark extends StatelessWidget {
  const KitabiLogoMark({
    super.key,
    this.size = 96,
    this.showEmblemRing = true,
  });

  final double size;
  final bool showEmblemRing;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;

    return Container(
      width: size,
      height: size,
      decoration: showEmblemRing
          ? BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  palette.warmIvory,
                  palette.softBeige,
                ],
              ),
              border: Border.all(
                color: palette.honeyGold.withValues(alpha: 0.72),
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: palette.espressoBrown.withValues(alpha: 0.14),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
                BoxShadow(
                  color: palette.honeyGold.withValues(alpha: 0.18),
                  blurRadius: 14,
                  spreadRadius: 1,
                ),
              ],
            )
          : null,
      padding: EdgeInsets.all(size * 0.2),
      child: CustomPaint(
        painter: _KitabiBookCrestPainter(
          primaryColor: palette.espressoBrown,
          accentColor: palette.honeyGold,
          pageColor: palette.warmIvory,
        ),
      ),
    );
  }
}

class _KitabiBookCrestPainter extends CustomPainter {
  const _KitabiBookCrestPainter({
    required this.primaryColor,
    required this.accentColor,
    required this.pageColor,
  });

  final Color primaryColor;
  final Color accentColor;
  final Color pageColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final centerX = w / 2;

    // Outer subtle warm gold arc framing the open book.
    final arcPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.048
      ..strokeCap = StrokeCap.round;

    final arcRect = Rect.fromCircle(
      center: Offset(centerX, h * 0.52),
      radius: w * 0.45,
    );
    canvas.drawArc(arcRect, 0.35, 2.44, false, arcPaint);
    canvas.drawArc(arcRect, -2.79, 2.44, false, arcPaint);

    // Open book cover base.
    final spineStroke = Paint()
      ..color = primaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.055
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    final leftPageFill = Paint()
      ..color = pageColor
      ..style = PaintingStyle.fill;

    final rightPageFill = Paint()
      ..color = accentColor.withValues(alpha: 0.2)
      ..style = PaintingStyle.fill;

    final leftPage = Path()
      ..moveTo(centerX, h * 0.30)
      ..quadraticBezierTo(w * 0.28, h * 0.20, w * 0.14, h * 0.29)
      ..lineTo(w * 0.14, h * 0.74)
      ..quadraticBezierTo(w * 0.30, h * 0.66, centerX, h * 0.78)
      ..close();

    final rightPage = Path()
      ..moveTo(centerX, h * 0.30)
      ..quadraticBezierTo(w * 0.72, h * 0.20, w * 0.86, h * 0.29)
      ..lineTo(w * 0.86, h * 0.74)
      ..quadraticBezierTo(w * 0.70, h * 0.66, centerX, h * 0.78)
      ..close();

    canvas.drawPath(leftPage, leftPageFill);
    canvas.drawPath(rightPage, rightPageFill);
    canvas.drawPath(leftPage, spineStroke);
    canvas.drawPath(rightPage, spineStroke);

    // Center bookmark ribbon in honey gold.
    final bookmarkPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.fill;
    final bookmark = Path()
      ..moveTo(centerX - w * 0.04, h * 0.28)
      ..lineTo(centerX + w * 0.04, h * 0.28)
      ..lineTo(centerX + w * 0.04, h * 0.56)
      ..lineTo(centerX, h * 0.50)
      ..lineTo(centerX - w * 0.04, h * 0.56)
      ..close();
    canvas.drawPath(bookmark, bookmarkPaint);

    // Subtle page ink lines on left & right pages.
    final linePaint = Paint()
      ..color = primaryColor.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.028
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < 3; i++) {
      final y = h * (0.41 + i * 0.11);
      canvas.drawLine(
        Offset(w * 0.22, y),
        Offset(centerX - w * 0.09, y + h * 0.015),
        linePaint,
      );
      canvas.drawLine(
        Offset(centerX + w * 0.09, y + h * 0.015),
        Offset(w * 0.78, y),
        linePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _KitabiBookCrestPainter oldDelegate) {
    return oldDelegate.primaryColor != primaryColor ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.pageColor != pageColor;
  }
}
