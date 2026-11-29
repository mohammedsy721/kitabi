import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/kitabi_logo_mark.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';

/// Animated launch screen with warm paper gradient, optional `splash_bg.jpg`
/// artwork + graceful fallback, floating emblem, localized tagline, and
/// sleek loading progress bar.
///
/// Checks [AuthCubit.checkAuthStatus] in parallel with the 2.8s splash delay
/// and routes directly to `/home` if authenticated or `/login` otherwise.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  Timer? _navigationTimer;
  late final AnimationController _floatController;
  bool _timerCompleted = false;
  bool _authCheckCompleted = false;

  @override
  void initState() {
    super.initState();
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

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
    _floatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Warm paper base gradient.
          DecoratedBox(
            decoration: BoxDecoration(gradient: palette.warmPaperGradient),
          ),

          // Optional custom library illustration with graceful parchment fallback.
          Image.asset(
            AppConfig.splashBackgroundAsset,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return _FallbackLibraryBackdrop(palette: palette);
            },
          )
              .animate()
              .fadeIn(duration: const Duration(milliseconds: 650))
              .scale(
                begin: const Offset(1.04, 1.04),
                end: const Offset(1.0, 1.0),
                duration: AppConfig.splashDuration,
                curve: Curves.easeOutCubic,
              ),

          // Soft radial parchment scrim preserving edge bookshelf details while
          // keeping the centered animated brand lockup crisp and legible.
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.center,
                radius: 0.92,
                colors: [
                  palette.parchmentCream.withValues(alpha: 0.90),
                  palette.parchmentCream.withValues(alpha: 0.72),
                  palette.softBeige.withValues(alpha: 0.34),
                ],
                stops: const [0.0, 0.56, 1.0],
              ),
            ),
          ),

          // Centered animated brand mark, dual title, tagline, and progress bar.
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  Text(
                    l10n.splashBismillah,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: palette.espressoBrown.withValues(alpha: 0.84),
                      letterSpacing: 0.3,
                    ),
                  )
                      .animate(delay: const Duration(milliseconds: 120))
                      .fadeIn(duration: const Duration(milliseconds: 520))
                      .slideY(begin: -0.15, end: 0),
                  const Spacer(),
                  AnimatedBuilder(
                    animation: _floatController,
                    builder: (context, child) {
                      final offset =
                          Curves.easeInOut.transform(_floatController.value) *
                                  10 -
                              5;
                      return Transform.translate(
                        offset: Offset(0, offset),
                        child: child,
                      );
                    },
                    child: const KitabiLogoMark(size: 112),
                  )
                      .animate()
                      .fadeIn(duration: const Duration(milliseconds: 600))
                      .scale(
                        begin: const Offset(0.75, 0.75),
                        end: const Offset(1.0, 1.0),
                        duration: const Duration(milliseconds: 650),
                        curve: Curves.easeOutBack,
                      )
                      .then(delay: const Duration(milliseconds: 180))
                      .shimmer(
                        duration: const Duration(milliseconds: 1100),
                        color: palette.honeyGoldLight.withValues(alpha: 0.55),
                      ),
                  const SizedBox(height: 26),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: palette.warmIvory.withValues(alpha: 0.84),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: palette.parchmentBorder.withValues(alpha: 0.9),
                      ),
                      boxShadow: palette.cardShadows,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l10n.appNameDual,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.displayMedium?.copyWith(
                            color: palette.espressoBrown,
                          ),
                        )
                            .animate(delay: const Duration(milliseconds: 260))
                            .fadeIn(
                              duration: const Duration(milliseconds: 500),
                            )
                            .slideY(begin: 0.18, end: 0)
                            .then(delay: const Duration(milliseconds: 200))
                            .shimmer(
                              duration: const Duration(milliseconds: 1000),
                              color: palette.honeyGold.withValues(alpha: 0.45),
                            ),
                        const SizedBox(height: 8),
                        Text(
                          l10n.appTagline,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: palette.mutedSepia,
                          ),
                        )
                            .animate(delay: const Duration(milliseconds: 460))
                            .fadeIn(
                              duration: const Duration(milliseconds: 520),
                            )
                            .slideY(begin: 0.2, end: 0),
                      ],
                    ),
                  ),
                  const Spacer(),
                  _SplashProgressBar(
                    label: l10n.splashLoading,
                    palette: palette,
                    textTheme: theme.textTheme,
                  )
                      .animate(delay: const Duration(milliseconds: 420))
                      .fadeIn(duration: const Duration(milliseconds: 420)),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SplashProgressBar extends StatelessWidget {
  const _SplashProgressBar({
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
      constraints: const BoxConstraints(maxWidth: 260),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.0, end: 1.0),
            duration: AppConfig.splashDuration -
                const Duration(milliseconds: 220),
            curve: Curves.easeInOutCubic,
            builder: (context, value, child) {
              return Container(
                height: 6,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: palette.softBeige,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: palette.parchmentBorder,
                    width: 0.8,
                  ),
                ),
                alignment: AlignmentDirectional.centerStart,
                child: FractionallySizedBox(
                  widthFactor: value.clamp(0.04, 1.0),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: LinearGradient(
                        colors: [
                          palette.espressoBrown,
                          palette.honeyGold,
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          Text(
            label,
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(
              color: palette.mutedSepia,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _FallbackLibraryBackdrop extends StatelessWidget {
  const _FallbackLibraryBackdrop({required this.palette});

  final KitabiPalette palette;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(gradient: palette.warmPaperGradient),
        ),
        Positioned(
          top: -40,
          right: -30,
          child: Icon(
            PhosphorIconsRegular.books,
            size: 220,
            color: palette.honeyGold.withValues(alpha: 0.12),
          ),
        ),
        Positioned(
          bottom: -30,
          left: -25,
          child: Icon(
            PhosphorIconsRegular.bookOpenText,
            size: 200,
            color: palette.espressoBrown.withValues(alpha: 0.08),
          ),
        ),
      ],
    );
  }
}
