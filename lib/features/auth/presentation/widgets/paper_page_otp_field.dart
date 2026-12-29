import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';

/// Normalizes Arabic-Indic (`٠-٩`) and Eastern Arabic (`۰-۹`) digits into
/// ASCII (`0-9`) so OTP codes and phone numbers work seamlessly regardless of
/// keyboard locale.
String normalizeOtpDigits(String raw) {
  const arabicIndic = '٠١٢٣٤٥٦٧٨٩';
  const easternArabic = '۰۱۲۳۴۵۶۷۸۹';
  final buffer = StringBuffer();
  for (final rune in raw.runes) {
    final ch = String.fromCharCode(rune);
    final arIdx = arabicIndic.indexOf(ch);
    if (arIdx != -1) {
      buffer.write(arIdx);
      continue;
    }
    final faIdx = easternArabic.indexOf(ch);
    if (faIdx != -1) {
      buffer.write(faIdx);
      continue;
    }
    buffer.write(ch);
  }
  return buffer.toString();
}

/// Artisanal 6-digit OTP field where every digit sits on its own miniature
/// folded book-page sheet (echoing Kitabi's [PageSheetNavIcon] visual craft).
///
/// Backed by a single native [TextField] so SMS One-Time-Code autofill,
/// clipboard pasting of full 6-digit codes, backspace, and RTL/LTR ordering
/// work reliably across Android, iOS, and tests.
class PaperPageOtpField extends StatefulWidget {
  const PaperPageOtpField({
    super.key,
    required this.fieldKey,
    required this.controller,
    required this.focusNode,
    required this.enabled,
    required this.hasError,
    this.isVerified = false,
    required this.onChanged,
    required this.onSubmitted,
  });

  final Key fieldKey;
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool enabled;
  final bool hasError;
  final bool isVerified;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;

  @override
  State<PaperPageOtpField> createState() => _PaperPageOtpFieldState();
}

class _PaperPageOtpFieldState extends State<PaperPageOtpField>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shakeController;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
  }

  @override
  void didUpdateWidget(covariant PaperPageOtpField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hasError && !oldWidget.hasError) {
      _shakeController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: AnimatedBuilder(
        animation: Listenable.merge(<Listenable>[
          widget.controller,
          widget.focusNode,
          _shakeController,
        ]),
        builder: (context, _) {
          final code = widget.controller.text;
          final activeIndex = code.length.clamp(0, 5);
          final hasFocus = widget.focusNode.hasFocus;

          // Damped sinusoidal shake on error edge.
          final shakeT = _shakeController.value;
          final shakeOffset =
              math.sin(shakeT * math.pi * 5) * (1.0 - shakeT) * 6.5;

          return Transform.translate(
            offset: Offset(shakeOffset, 0),
            child: GestureDetector(
              onTap: widget.enabled
                  ? () => widget.focusNode.requestFocus()
                  : null,
              behavior: HitTestBehavior.opaque,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        for (var i = 0; i < 6; i++) ...[
                          if (i > 0) const SizedBox(width: 6),
                          Expanded(
                            child: _SinglePaperPageCell(
                              index: i,
                              digit: i < code.length ? code[i] : '',
                              isActive:
                                  widget.enabled &&
                                  !widget.isVerified &&
                                  hasFocus &&
                                  i == activeIndex,
                              isFilled: i < code.length,
                              hasError: widget.hasError,
                              isVerified: widget.isVerified,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  // Transparent native TextField enabling keyboard, paste,
                  // SMS One-Time-Code autofill, and test entry.
                  Opacity(
                    opacity: 0.0,
                    child: TextField(
                      key: widget.fieldKey,
                      controller: widget.controller,
                      focusNode: widget.focusNode,
                      enabled: widget.enabled && !widget.isVerified,
                      maxLength: 6,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      autofillHints: const <String>[AutofillHints.oneTimeCode],
                      inputFormatters: <TextInputFormatter>[
                        FilteringTextInputFormatter.allow(
                          RegExp(r'[0-9٠-٩۰-۹]'),
                        ),
                        LengthLimitingTextInputFormatter(6),
                      ],
                      decoration: const InputDecoration(
                        counterText: '',
                        border: InputBorder.none,
                      ),
                      onChanged: widget.onChanged,
                      onSubmitted: widget.onSubmitted,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SinglePaperPageCell extends StatelessWidget {
  const _SinglePaperPageCell({
    required this.index,
    required this.digit,
    required this.isActive,
    required this.isFilled,
    required this.hasError,
    required this.isVerified,
  });

  final int index;
  final String digit;
  final bool isActive;
  final bool isFilled;
  final bool hasError;
  final bool isVerified;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final emphasis = isVerified
        ? 1.0
        : (isActive ? 1.0 : (isFilled ? 0.65 : 0.0));

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: emphasis),
      duration: Duration(milliseconds: isVerified ? 220 + index * 32 : 200),
      curve: Curves.easeOutCubic,
      builder: (context, progress, _) {
        final t = progress.clamp(0.0, 1.0);
        final liftY = isVerified
            ? -3.5 * t
            : (isActive ? -3.0 * t : -1.0 * t);
        final scale = isVerified
            ? 1.0 + 0.04 * t
            : (isActive ? 1.0 + 0.035 * t : 1.0);
        final tilt = isActive
            ? -0.018 * t
            : (isVerified ? (index.isEven ? -0.015 : 0.015) * t : 0.0);

        final digitColor = isVerified
            ? palette.success
            : (hasError ? palette.error : palette.espressoBrown);

        return Transform.translate(
          offset: Offset(0, liftY),
          child: Transform.rotate(
            angle: tilt,
            child: Transform.scale(
              scale: scale,
              child: SizedBox(
                height: 60,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _OtpPaperPagePainter(
                          palette: palette,
                          emphasis: t,
                          isActive: isActive,
                          isFilled: isFilled,
                          hasError: hasError,
                          isVerified: isVerified,
                        ),
                      ),
                    ),
                    // Ink-stamped digit or calm writing caret
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 170),
                        switchInCurve: Curves.easeOutBack,
                        switchOutCurve: Curves.easeIn,
                        transitionBuilder: (child, anim) => ScaleTransition(
                          scale: Tween<double>(
                            begin: 0.65,
                            end: 1.0,
                          ).animate(anim),
                          child: FadeTransition(opacity: anim, child: child),
                        ),
                        child: digit.isNotEmpty
                            ? Text(
                                digit,
                                key: ValueKey('digit-$index-$digit'),
                                style: theme.textTheme.titleLarge?.copyWith(
                                  color: digitColor,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 21,
                                  height: 1.0,
                                  fontFeatures: const <FontFeature>[
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              )
                            : (isActive
                                  ? Container(
                                      key: ValueKey('caret-$index'),
                                      width: 2.0,
                                      height: 20,
                                      decoration: BoxDecoration(
                                        color: palette.honeyGold,
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                    )
                                  : SizedBox.shrink(
                                      key: ValueKey('empty-$index'),
                                    )),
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

class _OtpPaperPagePainter extends CustomPainter {
  const _OtpPaperPagePainter({
    required this.palette,
    required this.emphasis,
    required this.isActive,
    required this.isFilled,
    required this.hasError,
    required this.isVerified,
  });

  final KitabiPalette palette;
  final double emphasis;
  final bool isActive;
  final bool isFilled;
  final bool hasError;
  final bool isVerified;

  @override
  void paint(Canvas canvas, Size size) {
    final t = emphasis.clamp(0.0, 1.0);
    final w = size.width;
    final h = size.height;

    final left = 2.0;
    final right = w - 2.0;
    final top = 3.0;
    final bottom = h - 3.5;
    final pw = right - left;
    final ph = bottom - top;
    final radius = math.min(pw * 0.16, 7.5);
    final foldSize = math.min(pw * lerpDouble(0.24, 0.28, t)!, 12.0);
    final bottomLift = ph * 0.025 * (0.45 + 0.55 * t);

    final mainPath = _buildPagePath(
      left: left,
      top: top,
      right: right,
      bottom: bottom,
      radius: radius,
      fold: foldSize,
      bottomLift: bottomLift,
    );

    // 1. Subtle stacked back-page peeking behind the main sheet.
    canvas.save();
    final center = Offset((left + right) / 2, (top + bottom) / 2);
    canvas.translate(
      center.dx - lerpDouble(1.0, 2.2, t)!,
      center.dy + lerpDouble(1.0, 2.0, t)!,
    );
    canvas.rotate(-0.042 * (0.35 + 0.65 * t));
    canvas.translate(-center.dx, -center.dy);

    final backPath = _buildPagePath(
      left: left,
      top: top,
      right: right,
      bottom: bottom,
      radius: radius,
      fold: foldSize * 0.72,
      bottomLift: bottomLift * 0.4,
    );

    final Color backFillColor = isVerified
        ? palette.successSoft.withValues(alpha: 0.85)
        : (hasError
              ? palette.errorSoft.withValues(alpha: 0.85)
              : Color.lerp(
                  palette.softBeige.withValues(alpha: 0.65),
                  palette.honeyGoldLight.withValues(alpha: 0.42),
                  t,
                )!);
    final Color backBorderColor = isVerified
        ? palette.success.withValues(alpha: 0.35)
        : (hasError
              ? palette.error.withValues(alpha: 0.35)
              : Color.lerp(
                  palette.parchmentBorder.withValues(alpha: 0.75),
                  palette.honeyGoldLight.withValues(alpha: 0.7),
                  t,
                )!);

    canvas.drawPath(backPath, Paint()..color = backFillColor);
    canvas.drawPath(
      backPath,
      Paint()
        ..color = backBorderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();

    // 2. Soft parchment elevation shadow under the front sheet.
    canvas.save();
    canvas.translate(0, lerpDouble(1.1, 2.4, t)!);
    final shadowColor = isVerified
        ? palette.success.withValues(alpha: 0.22 * t)
        : (hasError
              ? palette.error.withValues(alpha: 0.16)
              : palette.espressoDark.withValues(
                  alpha: lerpDouble(0.06, 0.16, t)!,
                ));
    canvas.drawPath(
      mainPath,
      Paint()
        ..color = shadowColor
        ..maskFilter = MaskFilter.blur(
          BlurStyle.normal,
          lerpDouble(1.8, 3.6, t)!,
        ),
    );
    canvas.restore();

    // 3. Main parchment sheet warm gradient fill.
    final pageRect = Rect.fromLTRB(left, top, right, bottom);
    final Color bottomGradColor = isVerified
        ? palette.successSoft
        : (hasError
              ? palette.errorSoft.withValues(alpha: 0.9)
              : Color.lerp(
                  palette.softBeige.withValues(alpha: 0.48),
                  palette.honeyGoldSoft.withValues(alpha: 0.92),
                  t,
                )!);
    canvas.drawPath(
      mainPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[palette.warmIvory, bottomGradColor],
        ).createShader(pageRect),
    );

    // 4. Delicate notebook/book spine margin & faint horizontal ruled lines.
    final ruleColor = isVerified
        ? palette.success.withValues(alpha: 0.18)
        : (hasError
              ? palette.error.withValues(alpha: 0.16)
              : Color.lerp(
                  palette.mutedSepia.withValues(alpha: 0.10),
                  palette.honeyGold.withValues(alpha: 0.24),
                  t,
                )!);
    final rulePaint = Paint()
      ..color = ruleColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..strokeCap = StrokeCap.round;

    // Left vertical spine margin line
    canvas.drawLine(
      Offset(left + pw * 0.14, top + ph * 0.16),
      Offset(left + pw * 0.14, bottom - ph * 0.14),
      rulePaint,
    );

    // Subtle ruled lines across the sheet
    final lineLeft = left + pw * 0.20;
    final lineRight = right - pw * 0.16;
    canvas.drawLine(
      Offset(lineLeft, top + ph * 0.34),
      Offset(lineRight - foldSize * 0.25, top + ph * 0.34),
      rulePaint..color = ruleColor.withValues(alpha: ruleColor.a * 0.65),
    );
    canvas.drawLine(
      Offset(lineLeft, bottom - ph * 0.17),
      Offset(lineRight, bottom - ph * 0.17),
      rulePaint
        ..color = isActive
            ? palette.honeyGold.withValues(alpha: 0.55)
            : ruleColor,
    );

    // 5. Crisp sheet outline.
    final Color borderColor = isVerified
        ? palette.success
        : (hasError
              ? palette.error
              : (isActive
                    ? palette.espressoBrown
                    : (isFilled
                          ? palette.honeyGold
                          : palette.parchmentBorder)));
    canvas.drawPath(
      mainPath,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = (isActive || hasError || isVerified) ? 1.45 : 1.05
        ..strokeJoin = StrokeJoin.round,
    );

    // 6. Cast shadow directly beneath the folded dog-ear flap.
    final foldShadowPath = Path()
      ..moveTo(right - foldSize, top + foldSize)
      ..lineTo(right, top + foldSize)
      ..lineTo(right, top + foldSize + pw * 0.09)
      ..lineTo(right - foldSize + pw * 0.05, top + foldSize + pw * 0.055)
      ..close();
    canvas.drawPath(
      foldShadowPath,
      Paint()
        ..color = palette.espressoBrown.withValues(
          alpha: lerpDouble(0.06, 0.16, t)!,
        ),
    );

    // 7. Folded dog-ear triangular flap.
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
    final List<Color> foldColors = isVerified
        ? <Color>[
            palette.successSoft,
            palette.success.withValues(alpha: 0.55),
          ]
        : (hasError
              ? <Color>[
                  palette.errorSoft,
                  palette.error.withValues(alpha: 0.45),
                ]
              : <Color>[
                  Color.lerp(palette.softBeige, palette.honeyGoldLight, t)!,
                  Color.lerp(palette.parchmentBorder, palette.honeyGold, t)!,
                ]);

    canvas.drawPath(
      foldPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: foldColors,
        ).createShader(foldRect),
    );
    canvas.drawPath(
      foldPath,
      Paint()
        ..color = borderColor.withValues(alpha: 0.65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.85
        ..strokeJoin = StrokeJoin.round,
    );

    // 8. Miniature bookmark ribbon unfurling at top-left when active or verified.
    final bookmarkProgress = isVerified ? t : (isActive ? t : 0.0);
    if (bookmarkProgress > 0.04) {
      final bx = left + pw * 0.27;
      final bw = math.min(pw * 0.17, 6.8);
      final bh = ph * 0.18 * bookmarkProgress;
      final ribbonTop = top - 0.5 * bookmarkProgress;

      final ribbonPath = Path()
        ..moveTo(bx - bw / 2, ribbonTop)
        ..lineTo(bx + bw / 2, ribbonTop)
        ..lineTo(bx + bw / 2, top + bh)
        ..lineTo(bx, top + bh - bw * 0.42 * bookmarkProgress)
        ..lineTo(bx - bw / 2, top + bh)
        ..close();

      final ribbonColor = isVerified ? palette.success : palette.honeyGold;
      canvas.drawPath(
        ribbonPath,
        Paint()..color = ribbonColor.withValues(alpha: bookmarkProgress),
      );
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
  bool shouldRepaint(covariant _OtpPaperPagePainter oldDelegate) {
    return oldDelegate.emphasis != emphasis ||
        oldDelegate.isActive != isActive ||
        oldDelegate.isFilled != isFilled ||
        oldDelegate.hasError != hasError ||
        oldDelegate.isVerified != isVerified ||
        oldDelegate.palette != palette;
  }
}
