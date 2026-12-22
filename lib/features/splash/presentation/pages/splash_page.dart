import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';

/// Serene, classical-library animated launch screen for **Kitabi (كتابي)**.
///
/// Features a sunlit warm-parchment canvas framed by a delicate manuscript
/// arch, whisper-soft drifting pages and dust motes, a quiet bottom bookshelf
/// horizon, an animated unfolding open-book emblem with a turning page and
/// unfurling gold bookmark ribbon, crisp typography, and a fine reading-line
/// progress bar.
///
/// Checks [AuthCubit.checkAuthStatus] in parallel with [AppConfig.splashDuration]
/// and routes directly to `/home` if authenticated or `/login` otherwise.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with TickerProviderStateMixin {
  Timer? _navigationTimer;
  late final AnimationController _unfoldController;
  late final AnimationController _ambientController;
  bool _timerCompleted = false;
  bool _authCheckCompleted = false;

  @override
  void initState() {
    super.initState();

    // Orchestrates the smooth book-opening, page-turn, and ribbon reveal.
    _unfoldController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1450),
    )..forward();

    // Drives gentle continuous ambient breathing, floating pages, and dust motes.
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5200),
    )..repeat();

    _navigationTimer = Timer(AppConfig.splashDuration, () {
      _timerCompleted = true;
      _tryNavigate();
    });

    Future<void>.microtask(_runAuthCheck);
  }

  Future<void> _runAuthCheck() async {
    await context.read<AuthCubit>().checkAuthStatus();
    if (!mounted) return;
    _authCheckCompleted = true;
    _tryNavigate();
  }

  void _tryNavigate() {
    if (!mounted || !_timerCompleted || !_authCheckCompleted) return;
    final isAuthenticated = context.read<AuthCubit>().isAuthenticated;
    context.go(isAuthenticated ? AppRoutes.home : AppRoutes.login);
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _unfoldController.dispose();
    _ambientController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: palette.parchmentCream,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            // 1. Luminous warm cotton-paper base gradient.
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    palette.warmIvory,
                    palette.parchmentCream,
                    palette.softBeige.withValues(alpha: 0.72),
                  ],
                  stops: const [0.0, 0.52, 1.0],
                ),
              ),
            ),

            // 2. Serene library archway, sunlit halo, subtle bookshelf horizon,
            //    and slowly drifting miniature pages & golden dust motes.
            IgnorePointer(
              child: AnimatedBuilder(
                animation: _ambientController,
                builder: (context, _) {
                  return CustomPaint(
                    painter: _SereneLibraryBackdropPainter(
                      palette: palette,
                      ambientProgress: _ambientController.value,
                    ),
                  );
                },
              ),
            ),

            // 3. Foreground editorial layout.
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 20,
                ),
                child: Column(
                  children: [
                    const SizedBox(height: 44),

                    // Quiet calligraphic verse nestled cleanly inside the arch apex.
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: _ManuscriptTopVerse(
                        text: l10n.splashBismillah,
                        palette: palette,
                        textTheme: theme.textTheme,
                      ),
                    )
                        .animate(delay: const Duration(milliseconds: 120))
                        .fadeIn(duration: const Duration(milliseconds: 520))
                        .slideY(begin: -0.06, end: 0, curve: Curves.easeOutCubic),

                    const Spacer(flex: 3),

                    // Centerpiece animated unfolding book medallion.
                    AnimatedBuilder(
                      animation: Listenable.merge([
                        _unfoldController,
                        _ambientController,
                      ]),
                      builder: (context, _) {
                        final floatOffset = math.sin(
                              _ambientController.value * math.pi * 2,
                            ) *
                            3.5;
                        return Transform.translate(
                          offset: Offset(0, floatOffset),
                          child: _AnimatedBookMedallion(
                            size: 146,
                            unfoldProgress: _unfoldController.value,
                            ambientProgress: _ambientController.value,
                            isRtl: isRtl,
                            palette: palette,
                          ),
                        );
                      },
                    )
                        .animate()
                        .fadeIn(duration: const Duration(milliseconds: 480))
                        .scale(
                          begin: const Offset(0.90, 0.90),
                          end: const Offset(1.0, 1.0),
                          duration: const Duration(milliseconds: 620),
                          curve: Curves.easeOutCubic,
                        ),

                    const SizedBox(height: 28),

                    // Clean, noble brand typography breathing on the parchment.
                    Text(
                      l10n.appNameDual,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.displayMedium?.copyWith(
                        color: palette.espressoBrown,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                      ),
                    )
                        .animate(delay: const Duration(milliseconds: 280))
                        .fadeIn(duration: const Duration(milliseconds: 520))
                        .slideY(begin: 0.12, end: 0, curve: Curves.easeOutCubic),

                    const SizedBox(height: 12),

                    // Delicate golden chapter-ornament divider.
                    _BookOrnamentRule(palette: palette)
                        .animate(delay: const Duration(milliseconds: 420))
                        .fadeIn(duration: const Duration(milliseconds: 460))
                        .scaleX(
                          begin: 0.35,
                          end: 1.0,
                          duration: const Duration(milliseconds: 560),
                          curve: Curves.easeOutCubic,
                        ),

                    const SizedBox(height: 12),

                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 300),
                      child: Text(
                        l10n.appTagline,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: palette.mutedSepia,
                          height: 1.6,
                        ),
                      ),
                    )
                        .animate(delay: const Duration(milliseconds: 480))
                        .fadeIn(duration: const Duration(milliseconds: 520))
                        .slideY(begin: 0.08, end: 0, curve: Curves.easeOutCubic),

                    const Spacer(flex: 4),

                    // Whisper-quiet reading-line progress bar.
                    _SereneReadingProgress(
                      label: l10n.splashLoading,
                      palette: palette,
                      textTheme: theme.textTheme,
                    )
                        .animate(delay: const Duration(milliseconds: 360))
                        .fadeIn(duration: const Duration(milliseconds: 480)),

                    const SizedBox(height: 44),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ManuscriptTopVerse extends StatelessWidget {
  const _ManuscriptTopVerse({
    required this.text,
    required this.palette,
    required this.textTheme,
  });

  final String text;
  final KitabiPalette palette;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 18,
          height: 0.9,
          color: palette.honeyGold.withValues(alpha: 0.45),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            text,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.labelLarge?.copyWith(
              color: palette.espressoBrown.withValues(alpha: 0.76),
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Container(
          width: 18,
          height: 0.9,
          color: palette.honeyGold.withValues(alpha: 0.45),
        ),
      ],
    );
  }
}

class _BookOrnamentRule extends StatelessWidget {
  const _BookOrnamentRule({required this.palette});

  final KitabiPalette palette;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 132,
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 0.9,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    palette.honeyGold.withValues(alpha: 0.0),
                    palette.honeyGold.withValues(alpha: 0.65),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Transform.rotate(
              angle: math.pi / 4,
              child: Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: palette.honeyGold.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(1.2),
                ),
              ),
            ),
          ),
          Expanded(
            child: Container(
              height: 0.9,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    palette.honeyGold.withValues(alpha: 0.65),
                    palette.honeyGold.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Centerpiece circular medallion hosting an animated unfolding open book,
/// a softly turning translucent page, delicate ink lines, and an unfurling
/// honey-gold bookmark ribbon.
class _AnimatedBookMedallion extends StatelessWidget {
  const _AnimatedBookMedallion({
    required this.size,
    required this.unfoldProgress,
    required this.ambientProgress,
    required this.isRtl,
    required this.palette,
  });

  final double size;
  final double unfoldProgress;
  final double ambientProgress;
  final bool isRtl;
  final KitabiPalette palette;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _UnfoldingBookMedallionPainter(
          palette: palette,
          unfoldProgress: unfoldProgress,
          ambientProgress: ambientProgress,
          isRtl: isRtl,
        ),
      ),
    );
  }
}

class _UnfoldingBookMedallionPainter extends CustomPainter {
  const _UnfoldingBookMedallionPainter({
    required this.palette,
    required this.unfoldProgress,
    required this.ambientProgress,
    required this.isRtl,
  });

  final KitabiPalette palette;
  final double unfoldProgress;
  final double ambientProgress;
  final bool isRtl;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w / 2, h / 2);
    final outerRadius = w * 0.49;
    final innerRadius = w * 0.405;

    final openT = Curves.easeOutCubic.transform(
      (unfoldProgress / 0.62).clamp(0.0, 1.0),
    );
    final pageTurnT = Curves.easeInOutCubic.transform(
      ((unfoldProgress - 0.28) / 0.56).clamp(0.0, 1.0),
    );
    final detailsT = Curves.easeOutCubic.transform(
      ((unfoldProgress - 0.50) / 0.48).clamp(0.0, 1.0),
    );
    final breathe = (math.sin(ambientProgress * math.pi * 2) + 1) * 0.5;

    // 1. Soft sunlit halo behind the medallion.
    final haloPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          palette.honeyGoldLight.withValues(alpha: 0.24 + 0.08 * breathe),
          palette.honeyGoldSoft.withValues(alpha: 0.12),
          Colors.transparent,
        ],
        stops: const [0.0, 0.62, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: outerRadius * 1.2));
    canvas.drawCircle(center, outerRadius * 1.2, haloPaint);

    // 2. Delicate outer orbital hairline ring with 4 subtle golden diamond ticks.
    final orbitRingPaint = Paint()
      ..color = palette.honeyGold.withValues(alpha: 0.30)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;
    canvas.drawCircle(center, outerRadius, orbitRingPaint);

    final tickAngleOffset = ambientProgress * math.pi * 0.25;
    final tickPaint = Paint()
      ..color = palette.honeyGold.withValues(alpha: 0.68)
      ..style = PaintingStyle.fill;
    for (var i = 0; i < 4; i++) {
      final angle = tickAngleOffset + i * (math.pi / 2);
      final pos = Offset(
        center.dx + math.cos(angle) * outerRadius,
        center.dy + math.sin(angle) * outerRadius,
      );
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(angle + math.pi / 4);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: 3.4, height: 3.4),
        tickPaint,
      );
      canvas.restore();
    }

    // 3. Soft warm-ivory paper medallion disc with gentle diffused shadow.
    final shadowPaint = Paint()
      ..color = palette.espressoBrown.withValues(alpha: 0.11)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14);
    canvas.drawCircle(center.translate(0, 6), innerRadius, shadowPaint);

    final discRect = Rect.fromCircle(center: center, radius: innerRadius);
    final discFill = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          palette.warmIvory,
          palette.parchmentCream,
          palette.softBeige.withValues(alpha: 0.85),
        ],
      ).createShader(discRect);
    canvas.drawCircle(center, innerRadius, discFill);

    final discBorder = Paint()
      ..color = palette.honeyGold.withValues(alpha: 0.62)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(center, innerRadius, discBorder);

    final innerBeadRing = Paint()
      ..color = palette.parchmentBorder.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.75;
    canvas.drawCircle(center, innerRadius - 4.5, innerBeadRing);

    // 4. Animated Unfolding Open Book inside the medallion.
    final spreadHalfW = w * lerpDouble(0.06, 0.255, openT)!;
    final bookTopY = h * 0.375;
    final bookBottomY = h * 0.635;
    final archLift = h * 0.055 * openT;

    // Stacked lower page edges (gives book-volume depth).
    if (openT > 0.15) {
      final stackPaint = Paint()
        ..color = palette.softBeige
        ..style = PaintingStyle.fill;
      final stackStroke = Paint()
        ..color = palette.espressoBrown.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.15
        ..strokeJoin = StrokeJoin.round;

      final stackPath = Path()
        ..moveTo(center.dx - spreadHalfW * 0.96, bookBottomY + 2.5)
        ..quadraticBezierTo(
          center.dx - spreadHalfW * 0.45,
          bookBottomY - archLift * 0.35 + 4,
          center.dx,
          bookBottomY + 6.5,
        )
        ..quadraticBezierTo(
          center.dx + spreadHalfW * 0.45,
          bookBottomY - archLift * 0.35 + 4,
          center.dx + spreadHalfW * 0.96,
          bookBottomY + 2.5,
        )
        ..lineTo(center.dx + spreadHalfW * 0.92, bookBottomY - 1)
        ..lineTo(center.dx - spreadHalfW * 0.92, bookBottomY - 1)
        ..close();

      canvas.drawPath(stackPath, stackPaint);
      canvas.drawPath(stackPath, stackStroke);
    }

    // Left page path.
    final leftPage = Path()
      ..moveTo(center.dx, bookTopY + archLift * 0.35)
      ..quadraticBezierTo(
        center.dx - spreadHalfW * 0.52,
        bookTopY - archLift,
        center.dx - spreadHalfW,
        bookTopY + archLift * 0.18,
      )
      ..lineTo(center.dx - spreadHalfW, bookBottomY)
      ..quadraticBezierTo(
        center.dx - spreadHalfW * 0.52,
        bookBottomY - archLift * 0.72,
        center.dx,
        bookBottomY + archLift * 0.48,
      )
      ..close();

    // Right page path.
    final rightPage = Path()
      ..moveTo(center.dx, bookTopY + archLift * 0.35)
      ..quadraticBezierTo(
        center.dx + spreadHalfW * 0.52,
        bookTopY - archLift,
        center.dx + spreadHalfW,
        bookTopY + archLift * 0.18,
      )
      ..lineTo(center.dx + spreadHalfW, bookBottomY)
      ..quadraticBezierTo(
        center.dx + spreadHalfW * 0.52,
        bookBottomY - archLift * 0.72,
        center.dx,
        bookBottomY + archLift * 0.48,
      )
      ..close();

    final leftPageFill = Paint()..color = palette.warmIvory;
    final rightPageFill = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          palette.honeyGoldSoft.withValues(alpha: 0.78),
          palette.warmIvory,
        ],
      ).createShader(
        Rect.fromLTRB(center.dx, bookTopY, center.dx + spreadHalfW, bookBottomY),
      );

    final bookStroke = Paint()
      ..color = palette.espressoBrown
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(leftPage, leftPageFill);
    canvas.drawPath(rightPage, rightPageFill);

    // Subtle delicate ink text lines fading in across both pages.
    if (detailsT > 0.02) {
      final linePaint = Paint()
        ..color = palette.espressoBrown.withValues(alpha: 0.34 * detailsT)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.25
        ..strokeCap = StrokeCap.round;

      for (var i = 0; i < 3; i++) {
        final y = bookTopY + (bookBottomY - bookTopY) * (0.28 + i * 0.21);
        final insetOuter = spreadHalfW * (0.76 - (i == 2 ? 0.14 : 0.0));
        final insetInner = spreadHalfW * 0.22;

        canvas.drawLine(
          Offset(center.dx - insetOuter, y),
          Offset(center.dx - insetInner, y + 1.2),
          linePaint,
        );
        canvas.drawLine(
          Offset(center.dx + insetInner, y + 1.2),
          Offset(center.dx + insetOuter, y),
          linePaint,
        );
      }
    }

    canvas.drawPath(leftPage, bookStroke);
    canvas.drawPath(rightPage, bookStroke);

    // 5. Gently turning translucent page arcing across the open spread.
    if (pageTurnT > 0.02 && pageTurnT < 0.98) {
      final dir = isRtl ? 1.0 : -1.0;
      final angle = lerpDouble(-1.0, 1.0, pageTurnT)! * dir;
      final turnX = center.dx + spreadHalfW * 0.92 * angle;
      final liftY = math.sin(pageTurnT * math.pi) * (h * 0.085);
      final opacity = math.sin(pageTurnT * math.pi).clamp(0.0, 1.0);

      final turningPage = Path()
        ..moveTo(center.dx, bookTopY + archLift * 0.35)
        ..quadraticBezierTo(
          (center.dx + turnX) / 2,
          bookTopY - liftY - archLift * 0.6,
          turnX,
          bookTopY - liftY * 0.45,
        )
        ..lineTo(turnX, bookBottomY - liftY * 0.35)
        ..quadraticBezierTo(
          (center.dx + turnX) / 2,
          bookBottomY - liftY * 0.75,
          center.dx,
          bookBottomY + archLift * 0.48,
        )
        ..close();

      canvas.drawPath(
        turningPage,
        Paint()..color = palette.honeyGoldLight.withValues(alpha: 0.36 * opacity),
      );
      canvas.drawPath(
        turningPage,
        Paint()
          ..color = palette.espressoBrown.withValues(alpha: 0.48 * opacity)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..strokeJoin = StrokeJoin.round,
      );
    }

    // 6. Signature honey-gold swallowtail bookmark ribbon unfurling down the spine.
    if (detailsT > 0.02) {
      final ribbonHalfW = w * 0.025;
      final ribbonTop = bookTopY + archLift * 0.32;
      final ribbonLen = (bookBottomY - bookTopY) * 0.56 * detailsT;

      final ribbon = Path()
        ..moveTo(center.dx - ribbonHalfW, ribbonTop)
        ..lineTo(center.dx + ribbonHalfW, ribbonTop)
        ..lineTo(center.dx + ribbonHalfW, ribbonTop + ribbonLen)
        ..lineTo(center.dx, ribbonTop + ribbonLen - ribbonHalfW * 1.15)
        ..lineTo(center.dx - ribbonHalfW, ribbonTop + ribbonLen)
        ..close();

      canvas.drawPath(
        ribbon,
        Paint()..color = palette.honeyGold.withValues(alpha: detailsT),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _UnfoldingBookMedallionPainter oldDelegate) {
    return oldDelegate.unfoldProgress != unfoldProgress ||
        oldDelegate.ambientProgress != ambientProgress ||
        oldDelegate.isRtl != isRtl ||
        oldDelegate.palette != palette;
  }
}

/// Serene classical-library backdrop featuring an editorial arch frame,
/// sunlit morning glow, whisper-soft bottom bookshelf horizon, and slowly
/// drifting translucent miniature book pages & golden dust motes.
class _SereneLibraryBackdropPainter extends CustomPainter {
  const _SereneLibraryBackdropPainter({
    required this.palette,
    required this.ambientProgress,
  });

  final KitabiPalette palette;
  final double ambientProgress;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Soft radial morning sunlight glow centered behind the medallion.
    final sunCenter = Offset(w * 0.5, h * 0.38);
    final sunGlow = Paint()
      ..shader = RadialGradient(
        colors: [
          palette.honeyGoldLight.withValues(alpha: 0.20),
          palette.honeyGoldSoft.withValues(alpha: 0.14),
          Colors.transparent,
        ],
        stops: const [0.0, 0.48, 1.0],
      ).createShader(Rect.fromCircle(center: sunCenter, radius: w * 0.78));
    canvas.drawCircle(sunCenter, w * 0.78, sunGlow);

    // 2. Graceful classical library archway frame.
    final marginX = w * 0.065;
    final topY = h * 0.032;
    final archSpringY = topY + (w - marginX * 2) * 0.34;
    final bottomY = h * 0.942;

    final outerArch = _buildLibraryArchPath(
      left: marginX,
      right: w - marginX,
      top: topY,
      springY: archSpringY,
      bottom: bottomY,
    );
    final innerArch = _buildLibraryArchPath(
      left: marginX + 7,
      right: w - marginX - 7,
      top: topY + 7,
      springY: archSpringY + 4,
      bottom: bottomY - 7,
    );

    canvas.drawPath(
      outerArch,
      Paint()
        ..color = palette.honeyGold.withValues(alpha: 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
    canvas.drawPath(
      innerArch,
      Paint()
        ..color = palette.parchmentBorder.withValues(alpha: 0.52)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.75,
    );

    // 3. Whisper-soft horizon library bookshelf silhouette along the bottom.
    _paintSubtleBookshelfHorizon(canvas, w, h);

    // 4. Gently drifting translucent pages & warm sunlit dust motes.
    _paintFloatingPagesAndMotes(canvas, w, h);
  }

  Path _buildLibraryArchPath({
    required double left,
    required double right,
    required double top,
    required double springY,
    required double bottom,
  }) {
    final midX = (left + right) / 2;
    return Path()
      ..moveTo(left, bottom)
      ..lineTo(left, springY)
      ..cubicTo(
        left,
        top + (springY - top) * 0.22,
        midX - (right - left) * 0.16,
        top,
        midX,
        top,
      )
      ..cubicTo(
        midX + (right - left) * 0.16,
        top,
        right,
        top + (springY - top) * 0.22,
        right,
        springY,
      )
      ..lineTo(right, bottom)
      ..close();
  }

  void _paintSubtleBookshelfHorizon(Canvas canvas, double w, double h) {
    final shelfY = h * 0.942 - 7;
    final bookPaint = Paint()
      ..color = palette.espressoBrown.withValues(alpha: 0.06)
      ..style = PaintingStyle.fill;
    final goldAccentPaint = Paint()
      ..color = palette.honeyGold.withValues(alpha: 0.12)
      ..style = PaintingStyle.fill;

    // Minimalist symmetric book-spine silhouettes resting cleanly on the inner arch floor.
    const spineSpecs = <(double xFactor, double width, double height, bool gold)>[
      (0.115, 11, 36, false),
      (0.150, 9, 28, true),
      (0.180, 12, 42, false),
      (0.218, 8, 25, false),
      (0.755, 9, 27, false),
      (0.786, 12, 42, false),
      (0.824, 10, 32, true),
      (0.856, 11, 37, false),
    ];

    for (final spec in spineSpecs) {
      final rect = RRect.fromRectAndCorners(
        Rect.fromLTWH(
          w * spec.$1,
          shelfY - spec.$3,
          spec.$2,
          spec.$3,
        ),
        topLeft: const Radius.circular(2.5),
        topRight: const Radius.circular(2.5),
      );
      canvas.drawRRect(rect, spec.$4 ? goldAccentPaint : bookPaint);
    }

    // One gently leaning book on the left cluster for organic library warmth.
    canvas.save();
    canvas.translate(w * 0.256, shelfY);
    canvas.rotate(-0.18);
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        const Rect.fromLTWH(0, -30, 9, 30),
        topLeft: const Radius.circular(2.5),
        topRight: const Radius.circular(2.5),
      ),
      goldAccentPaint,
    );
    canvas.restore();
  }

  void _paintFloatingPagesAndMotes(Canvas canvas, double w, double h) {
    final phase = ambientProgress * math.pi * 2;

    // 3 quiet floating miniature folded-page silhouettes.
    const pageSeeds = <(double x, double y, double scale, double shift)>[
      (0.17, 0.25, 1.0, 0.0),
      (0.83, 0.30, 0.88, 2.1),
      (0.20, 0.74, 0.82, 4.2),
    ];

    for (final seed in pageSeeds) {
      final dx = math.sin(phase + seed.$4) * 5.0;
      final dy = math.cos(phase + seed.$4) * 6.5;
      final rot = math.sin(phase + seed.$4) * 0.09 + (seed.$1 < 0.5 ? -0.14 : 0.14);

      canvas.save();
      canvas.translate(w * seed.$1 + dx, h * seed.$2 + dy);
      canvas.rotate(rot);
      final pw = 18.0 * seed.$3;
      final ph = 22.0 * seed.$3;
      final fold = 5.0 * seed.$3;

      final pagePath = Path()
        ..moveTo(-pw / 2, -ph / 2)
        ..lineTo(pw / 2 - fold, -ph / 2)
        ..lineTo(pw / 2, -ph / 2 + fold)
        ..lineTo(pw / 2, ph / 2)
        ..lineTo(-pw / 2, ph / 2)
        ..close();

      canvas.drawPath(
        pagePath,
        Paint()..color = palette.warmIvory.withValues(alpha: 0.62),
      );
      canvas.drawPath(
        pagePath,
        Paint()
          ..color = palette.honeyGold.withValues(alpha: 0.28)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.9,
      );
      canvas.restore();
    }

    // 7 tiny warm sunlit dust motes gently shimmering in the library air.
    const moteSeeds = <(double x, double y, double r, double offset)>[
      (0.26, 0.20, 2.0, 0.4),
      (0.75, 0.22, 1.6, 1.5),
      (0.14, 0.48, 1.8, 2.7),
      (0.86, 0.52, 2.2, 3.6),
      (0.79, 0.72, 1.7, 4.8),
      (0.32, 0.68, 1.5, 5.4),
      (0.64, 0.17, 1.4, 0.9),
    ];

    for (final mote in moteSeeds) {
      final alpha = 0.18 + 0.24 * ((math.sin(phase + mote.$4) + 1) * 0.5);
      final driftY = math.cos(phase + mote.$4) * 4.5;
      canvas.drawCircle(
        Offset(w * mote.$1, h * mote.$2 + driftY),
        mote.$3,
        Paint()..color = palette.honeyGold.withValues(alpha: alpha),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SereneLibraryBackdropPainter oldDelegate) {
    return oldDelegate.ambientProgress != ambientProgress ||
        oldDelegate.palette != palette;
  }
}

class _SereneReadingProgress extends StatelessWidget {
  const _SereneReadingProgress({
    required this.label,
    required this.palette,
    required this.textTheme,
  });

  final String label;
  final KitabiPalette palette;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 210),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.0, end: 1.0),
            duration: AppConfig.splashDuration -
                const Duration(milliseconds: 240),
            curve: Curves.easeInOutCubic,
            builder: (context, value, _) {
              final clamped = value.clamp(0.05, 1.0);
              return Container(
                height: 3.5,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: palette.parchmentBorder.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(999),
                ),
                alignment: AlignmentDirectional.centerStart,
                child: FractionallySizedBox(
                  widthFactor: clamped,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: LinearGradient(
                        colors: [
                          palette.espressoBrown.withValues(alpha: 0.85),
                          palette.honeyGold,
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 11),
          Text(
            label,
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(
              color: palette.mutedSepia.withValues(alpha: 0.88),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
