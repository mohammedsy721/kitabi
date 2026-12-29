import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';

/// Serene, airy warm-parchment atmospheric canvas with soft sunlit halos and
/// whisper-thin editorial arch hairlines for Login & Register screens.
class AuthCalmBackdrop extends StatelessWidget {
  const AuthCalmBackdrop({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;

    return Stack(
      fit: StackFit.expand,
      children: [
        // Calm warm-paper base gradient.
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                palette.warmIvory,
                palette.parchmentCream,
                palette.softBeige.withValues(alpha: 0.55),
              ],
              stops: const [0.0, 0.48, 1.0],
            ),
          ),
        ),

        // Subtle sunlit parchment glow & fine architectural arch lines.
        IgnorePointer(
          child: CustomPaint(
            painter: _CalmEditorialBackdropPainter(palette: palette),
          ),
        ),

        child,
      ],
    );
  }
}

class _CalmEditorialBackdropPainter extends CustomPainter {
  const _CalmEditorialBackdropPainter({required this.palette});

  final KitabiPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Soft morning-light radial warmth near top center.
    final topGlowCenter = Offset(w * 0.5, h * 0.12);
    final topGlow = Paint()
      ..shader = RadialGradient(
        colors: [
          palette.honeyGoldLight.withValues(alpha: 0.22),
          palette.honeyGoldSoft.withValues(alpha: 0.12),
          Colors.transparent,
        ],
        stops: const [0.0, 0.46, 1.0],
      ).createShader(
        Rect.fromCircle(center: topGlowCenter, radius: w * 0.72),
      );
    canvas.drawCircle(topGlowCenter, w * 0.72, topGlow);

    // 2. Whisper-soft bottom corner warmth.
    final bottomGlowCenter = Offset(w * 0.88, h * 0.88);
    final bottomGlow = Paint()
      ..shader = RadialGradient(
        colors: [
          palette.softBeige.withValues(alpha: 0.42),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(center: bottomGlowCenter, radius: w * 0.55),
      );
    canvas.drawCircle(bottomGlowCenter, w * 0.55, bottomGlow);

    // 3. Delicate concentric editorial arches near top (barely-there elegance).
    final archPaint = Paint()
      ..color = palette.honeyGold.withValues(alpha: 0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85;

    final archCenter = Offset(w * 0.5, h * 0.06);
    canvas.drawCircle(archCenter, w * 0.42, archPaint);
    canvas.drawCircle(
      archCenter,
      w * 0.62,
      archPaint..color = palette.parchmentBorder.withValues(alpha: 0.42),
    );
  }

  @override
  bool shouldRepaint(covariant _CalmEditorialBackdropPainter oldDelegate) {
    return oldDelegate.palette != palette;
  }
}

/// Quiet circular outline icon button resting softly on the warm-ivory canvas.
class AuthCalmIconButton extends StatelessWidget {
  const AuthCalmIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.buttonKey,
  });

  final Widget icon;
  final VoidCallback onTap;
  final String? tooltip;
  final Key? buttonKey;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final button = Material(
      color: palette.warmIvory.withValues(alpha: 0.92),
      shape: CircleBorder(
        side: BorderSide(
          color: palette.parchmentBorder.withValues(alpha: 0.9),
          width: 1.0,
        ),
      ),
      child: InkWell(
        key: buttonKey,
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 40,
          height: 40,
          child: IconTheme(
            data: IconThemeData(color: palette.espressoBrown, size: 19),
            child: Center(child: icon),
          ),
        ),
      ),
    );

    if (tooltip != null && tooltip!.isNotEmpty) {
      return Tooltip(message: tooltip!, child: button);
    }
    return button;
  }
}

/// Elevated cotton-paper parchment form sheet with generous breathing room
/// and a whisper-soft diffused shadow.
class AuthCalmSheet extends StatelessWidget {
  const AuthCalmSheet({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(22, 24, 22, 24),
    this.entranceDelay = const Duration(milliseconds: 110),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Duration entranceDelay;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: palette.warmIvory,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: palette.parchmentBorder.withValues(alpha: 0.85),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: palette.espressoBrown.withValues(alpha: 0.06),
            blurRadius: 32,
            offset: const Offset(0, 12),
          ),
          BoxShadow(
            color: palette.espressoBrown.withValues(alpha: 0.025),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    )
        .animate(delay: entranceDelay)
        .fadeIn(duration: const Duration(milliseconds: 380))
        .slideY(begin: 0.03, end: 0, curve: Curves.easeOutCubic);
  }
}

/// Quiet, soft inline error banner shared across Login & Register screens.
class AuthErrorBanner extends StatelessWidget {
  const AuthErrorBanner({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: palette.errorSoft.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.error.withValues(alpha: 0.30)),
      ),
      child: Row(
        children: [
          Icon(
            PhosphorIconsRegular.warningCircle,
            size: 18,
            color: palette.error,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: palette.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: const Duration(milliseconds: 220)).shakeX(
          hz: 3.5,
          amount: 3.5,
          duration: const Duration(milliseconds: 320),
        );
  }
}

/// Quiet, soft emerald inline success banner for confirmed actions (such as
/// landing on LoginScreen right after completing Registration OTP).
class AuthSuccessBanner extends StatelessWidget {
  const AuthSuccessBanner({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: palette.successSoft.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.success.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(
            PhosphorIconsFill.checkCircle,
            size: 19,
            color: palette.success,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: palette.success,
                fontWeight: FontWeight.w700,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    )
        .animate()
        .fadeIn(duration: const Duration(milliseconds: 240))
        .slideY(begin: -0.06, end: 0, curve: Curves.easeOutCubic);
  }
}

/// Minimalist 3-segment hairline password strength indicator that appears
/// gently once the user starts typing.
class AuthPasswordStrengthMeter extends StatelessWidget {
  const AuthPasswordStrengthMeter({
    super.key,
    required this.password,
  });

  final String password;

  int _evaluateStrength(String value) {
    if (value.isEmpty) return 0;
    var score = 0;
    if (value.length >= 6) score++;
    if (value.length >= 9) score++;
    final hasLetters = RegExp(r'[A-Za-z\u0600-\u06FF]').hasMatch(value);
    final hasDigits = RegExp(r'[0-9]').hasMatch(value);
    final hasSpecialOrUpper = RegExp(r'[^A-Za-z0-9\s]|[A-Z]').hasMatch(value);
    if (hasLetters && hasDigits) score++;
    if (hasSpecialOrUpper && value.length >= 8) score++;
    if (score <= 1) return 1;
    if (score == 2) return 2;
    return 3;
  }

  @override
  Widget build(BuildContext context) {
    if (password.isEmpty) return const SizedBox.shrink();

    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final level = _evaluateStrength(password);

    final Color activeColor;
    final String label;
    switch (level) {
      case 1:
        activeColor = palette.error;
        label = l10n.authPasswordWeak;
      case 2:
        activeColor = palette.warning;
        label = l10n.authPasswordMedium;
      default:
        activeColor = palette.success;
        label = l10n.authPasswordStrong;
    }

    return Padding(
      padding: const EdgeInsets.only(top: 8, left: 4, right: 4),
      child: Row(
        children: [
          for (var i = 1; i <= 3; i++) ...[
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                height: 3.2,
                decoration: BoxDecoration(
                  color: i <= level
                      ? activeColor.withValues(alpha: 0.85)
                      : palette.softBeige,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            if (i < 3) const SizedBox(width: 6),
          ],
          const SizedBox(width: 10),
          AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 200),
            style: (theme.textTheme.labelSmall ?? const TextStyle()).copyWith(
              color: activeColor,
              fontWeight: FontWeight.w600,
              fontSize: 11,
            ),
            child: Text(label),
          ),
        ],
      ),
    );
  }
}

/// Quiet centered footer prompt resting cleanly on the parchment canvas
/// without unnecessary enclosing boxes.
class AuthCalmFooterPrompt extends StatelessWidget {
  const AuthCalmFooterPrompt({
    super.key,
    required this.prompt,
    required this.actionLabel,
    required this.onTap,
  });

  final String prompt;
  final String actionLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);

    return Center(
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 4,
        runSpacing: 2,
        children: [
          Text(
            prompt,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: palette.mutedSepia,
            ),
          ),
          TextButton(
            onPressed: onTap,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              actionLabel,
              style: theme.textTheme.labelLarge?.copyWith(
                color: palette.espressoBrown,
                fontWeight: FontWeight.w700,
                decoration: TextDecoration.underline,
                decorationColor: palette.honeyGold.withValues(alpha: 0.85),
                decorationThickness: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
