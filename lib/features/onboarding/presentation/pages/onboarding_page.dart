import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/kitabi_widgets.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/cubit/auth_state.dart';

/// Serene, classical-library multi-slide onboarding screen for **Kitabi (كتابي)**.
///
/// Always stays interactive until the user explicitly taps Skip, Get Started,
/// or Create Account (never auto-redirects away like a timed splash screen).
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  late final PageController _pageController;
  int _currentPage = 0;
  bool _isFinishing = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    Future<void>.microtask(_primeAuthStateQuietly);
  }

  /// Checks auth status silently without forcibly redirecting away from
  /// onboarding, so the user always finishes onboarding at their own pace.
  Future<void> _primeAuthStateQuietly() async {
    if (!mounted) return;
    final authCubit = context.read<AuthCubit>();
    if (authCubit.state is AuthInitial) {
      await authCubit.checkAuthStatus();
    }
  }

  Future<void> _markOnboardingCompleted() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(AppConfig.onboardingCompletedStorageKey, true);
    } catch (_) {
      // Ignore storage failures so navigation always proceeds smoothly.
    }
  }

  Future<void> _finishOnboarding({bool openRegister = false}) async {
    if (_isFinishing) return;
    _isFinishing = true;

    final authCubit = context.read<AuthCubit>();
    await _markOnboardingCompleted();
    if (!mounted) return;

    if (authCubit.state is AuthInitial) {
      await authCubit.checkAuthStatus();
      if (!mounted) return;
    }

    if (openRegister) {
      if (authCubit.isAuthenticated) {
        await authCubit.logout();
        if (!mounted) return;
      }
      context.go(AppRoutes.register);
      return;
    }

    context.go(authCubit.isAuthenticated ? AppRoutes.home : AppRoutes.login);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToPage(int index) {
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 560),
      curve: Curves.easeInOutCubic,
    );
  }

  void _handlePrimaryAction(int slideCount) {
    if (_currentPage < slideCount - 1) {
      _goToPage(_currentPage + 1);
    } else {
      _finishOnboarding();
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    final slides = <_OnboardingSlideData>[
      _OnboardingSlideData(
        imageAsset: 'assets/images/onboarding_discover.jpg',
        icon: PhosphorIconsRegular.books,
        tag: l10n.onboardingSlide1Tag,
        title: l10n.onboardingSlide1Title,
        subtitle: l10n.onboardingSlide1Subtitle,
      ),
      _OnboardingSlideData(
        imageAsset: 'assets/images/onboarding_borrow.jpg',
        icon: PhosphorIconsRegular.bookmarkSimple,
        tag: l10n.onboardingSlide2Tag,
        title: l10n.onboardingSlide2Title,
        subtitle: l10n.onboardingSlide2Subtitle,
      ),
      _OnboardingSlideData(
        imageAsset: 'assets/images/onboarding_libraries.jpg',
        icon: PhosphorIconsRegular.storefront,
        tag: l10n.onboardingSlide3Tag,
        title: l10n.onboardingSlide3Title,
        subtitle: l10n.onboardingSlide3Subtitle,
      ),
    ];

    final isLastPage = _currentPage == slides.length - 1;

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
            // 1. Luminous warm cotton-paper canvas
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    palette.warmIvory,
                    palette.parchmentCream,
                    palette.softBeige.withValues(alpha: 0.65),
                  ],
                  stops: const [0.0, 0.55, 1.0],
                ),
              ),
            ),

            // 2. Whisper-quiet warm radial halo behind illustration area
            IgnorePointer(
              child: CustomPaint(
                painter: _OnboardingBackdropPainter(palette: palette),
              ),
            ),

            // 3. Foreground onboarding experience
            SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top header: brand mark + calm Skip control
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: palette.warmIvory.withValues(alpha: 0.92),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: palette.parchmentBorder,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  PhosphorIconsRegular.bookOpen,
                                  size: 16,
                                  color: palette.espressoBrown,
                                ),
                                const SizedBox(width: 7),
                                Flexible(
                                  child: Text(
                                    l10n.appNameDual,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      color: palette.espressoBrown,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        AnimatedOpacity(
                          duration: const Duration(milliseconds: 220),
                          opacity: isLastPage ? 0.0 : 1.0,
                          child: IgnorePointer(
                            ignoring: isLastPage,
                            child: TextButton(
                              key: const ValueKey('onboarding-skip-btn'),
                              onPressed: () => _finishOnboarding(),
                              style: TextButton.styleFrom(
                                foregroundColor: palette.mutedSepia,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                              ),
                              child: Text(
                                l10n.onboardingSkip,
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: palette.mutedSepia,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Interactive 3D book-page turning stage
                  Expanded(
                    child: _BookPageTurnStage(
                      pageController: _pageController,
                      currentPage: _currentPage,
                      slides: slides,
                      isRtl: isRtl,
                      onPageChanged: (index) {
                        if (_currentPage != index) {
                          setState(() => _currentPage = index);
                        }
                      },
                    ),
                  ),

                  // Bottom dock: indicators + primary CTA + secondary action
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 6, 24, 18),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (var i = 0; i < slides.length; i++) ...[
                              if (i > 0) const SizedBox(width: 8),
                              GestureDetector(
                                key: ValueKey('onboarding-dot-$i'),
                                behavior: HitTestBehavior.opaque,
                                onTap: () => _goToPage(i),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 6,
                                  ),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 260),
                                    curve: Curves.easeOutCubic,
                                    width: _currentPage == i ? 28 : 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: _currentPage == i
                                          ? palette.espressoBrown
                                          : palette.honeyGold.withValues(
                                              alpha: 0.35,
                                            ),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 14),
                        KitabiAnimatedButton(
                          key: ValueKey(
                            isLastPage
                                ? 'onboarding-start-btn'
                                : 'onboarding-next-btn',
                          ),
                          label: isLastPage
                              ? l10n.onboardingStart
                              : l10n.onboardingNext,
                          leadingIcon: isLastPage
                              ? PhosphorIconsRegular.bookOpen
                              : null,
                          trailingIcon: isLastPage
                              ? null
                              : (isRtl
                                    ? PhosphorIconsRegular.arrowLeft
                                    : PhosphorIconsRegular.arrowRight),
                          expanded: true,
                          enableShimmer: false,
                          onPressed: () => _handlePrimaryAction(slides.length),
                        ),
                        const SizedBox(height: 6),
                        SizedBox(
                          height: 36,
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 220),
                            child: isLastPage
                                ? TextButton(
                                    key: const ValueKey(
                                      'onboarding-register-btn',
                                    ),
                                    onPressed: () => _finishOnboarding(
                                      openRegister: true,
                                    ),
                                    style: TextButton.styleFrom(
                                      foregroundColor: palette.espressoBrown,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                      ),
                                    ),
                                    child: Text(
                                      l10n.onboardingCreateAccount,
                                      style: theme.textTheme.labelLarge
                                          ?.copyWith(
                                        color: palette.espressoBrown,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  )
                                : const SizedBox.shrink(
                                    key: ValueKey('onboarding-empty-slot'),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingSlideData {
  const _OnboardingSlideData({
    required this.imageAsset,
    required this.icon,
    required this.tag,
    required this.title,
    required this.subtitle,
  });

  final String imageAsset;
  final IconData icon;
  final String tag;
  final String title;
  final String subtitle;
}

class _OnboardingSlideView extends StatelessWidget {
  const _OnboardingSlideView({
    required this.slide,
    required this.slideIndex,
  });

  final _OnboardingSlideData slide;
  final int slideIndex;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxH = constraints.maxHeight;
        final maxW = constraints.maxWidth;
        final illustrationSize = math.min(
          maxW - 56,
          (maxH * 0.49).clamp(150.0, 290.0),
        );
        final isCompact = maxH < 430;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Editorial framed artwork card
              Container(
                width: illustrationSize,
                height: illustrationSize,
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: palette.warmIvory,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: palette.honeyGold.withValues(alpha: 0.42),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: palette.espressoBrown.withValues(alpha: 0.09),
                      blurRadius: 26,
                      offset: const Offset(0, 12),
                    ),
                    BoxShadow(
                      color: palette.honeyGold.withValues(alpha: 0.12),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(21),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: palette.parchmentCream,
                    ),
                    child: Image.asset(
                      slide.imageAsset,
                      key: ValueKey('onboarding-image-$slideIndex'),
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                      errorBuilder: (_, _, _) => Center(
                        child: Icon(
                          slide.icon,
                          size: 64,
                          color: palette.espressoBrown.withValues(alpha: 0.65),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(height: isCompact ? 16 : 24),

              // Quiet editorial slide tag
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: palette.softBeige.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: palette.parchmentBorder,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      slide.icon,
                      size: 14,
                      color: palette.espressoBrown,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        slide.tag,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: palette.espressoBrown,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: isCompact ? 10 : 14),

              // Slide Title
              Text(
                slide.title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: (isCompact
                        ? theme.textTheme.titleLarge
                        : theme.textTheme.headlineMedium)
                    ?.copyWith(
                  color: palette.espressoBrown,
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                ),
              ),
              SizedBox(height: isCompact ? 8 : 11),

              // Delicate honey-gold ornament divider
              SizedBox(
                width: 96,
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 1,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              palette.honeyGold.withValues(alpha: 0.0),
                              palette.honeyGold.withValues(alpha: 0.6),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Transform.rotate(
                        angle: math.pi / 4,
                        child: Container(
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(
                            color: palette.honeyGold.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(1),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Container(
                        height: 1,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              palette.honeyGold.withValues(alpha: 0.6),
                              palette.honeyGold.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: isCompact ? 8 : 12),

              // Slide Subtitle
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 312),
                child: Text(
                  slide.subtitle,
                  textAlign: TextAlign.center,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: palette.mutedSepia,
                    height: 1.58,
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

/// Interactive 3D book-page turning stage combining native 1:1 finger-tracked
/// [PageView] gestures with a GPU-composited physical page fold & shadow layer.
///
/// - In **Arabic (RTL)** the book spine is on the right edge: pages lift from
///   the left and fold smoothly rightward around the spine.
/// - In **English (LTR)** the book spine is on the left edge: pages lift from
///   the right and fold smoothly leftward around the spine.
class _BookPageTurnStage extends StatelessWidget {
  const _BookPageTurnStage({
    required this.pageController,
    required this.currentPage,
    required this.slides,
    required this.isRtl,
    required this.onPageChanged,
  });

  final PageController pageController;
  final int currentPage;
  final List<_OnboardingSlideData> slides;
  final bool isRtl;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final hingeAlignment = isRtl ? Alignment.centerRight : Alignment.centerLeft;
    final outerAlignment = isRtl ? Alignment.centerLeft : Alignment.centerRight;

    // Cache each slide inside its own RepaintBoundary so turning frames only
    // composite GPU matrices & lightweight gradients without rebuilding subtrees.
    final cachedPages = List<Widget>.generate(
      slides.length,
      (index) => RepaintBoundary(
        child: _BookLeafSurface(
          palette: palette,
          hingeAlignment: hingeAlignment,
          outerAlignment: outerAlignment,
          child: _OnboardingSlideView(
            slide: slides[index],
            slideIndex: index,
          ),
        ),
      ),
      growable: false,
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        // 1. Visual 3D book-page fold layer synced continuously to PageController.
        IgnorePointer(
          child: AnimatedBuilder(
            animation: pageController,
            builder: (context, _) {
              final rawPage =
                  pageController.hasClients &&
                          pageController.position.hasContentDimensions
                      ? (pageController.page ?? currentPage.toDouble())
                      : currentPage.toDouble();
              final clampedPage = rawPage.clamp(
                0.0,
                (slides.length - 1).toDouble(),
              );
              final baseIndex = clampedPage.floor().clamp(0, slides.length - 1);
              final nextIndex = (baseIndex + 1).clamp(0, slides.length - 1);
              final t = (clampedPage - baseIndex).clamp(0.0, 1.0);

              if (t <= 0.001 || baseIndex == nextIndex) {
                return cachedPages[baseIndex];
              }
              if (t >= 0.999) {
                return cachedPages[nextIndex];
              }

              // Smooth sweeping cast shadow projected onto the uncovered page
              // beneath the lifting leaf.
              final revealCurve = Curves.easeOutCubic.transform(t);
              final nextScale = lerpDouble(0.978, 1.0, revealCurve)!;
              final castShadowAlpha = (0.24 * (1.0 - t)).clamp(0.0, 0.25);
              final shadowEdgeStop = (1.0 - t * 0.85).clamp(0.12, 0.98);

              // Top leaf folds physically around the binding spine (0° -> 90°).
              final turnAngle = (isRtl ? -1.0 : 1.0) * t * (math.pi * 0.50);
              final foldMatrix = Matrix4.identity()
                ..setEntry(3, 2, 0.00115)
                ..rotateY(turnAngle);

              // Subtle paper lighting: warm sunlit sheen mid-arc, spine groove
              // shadow near the binding, and soft fade right as leaf goes edge-on.
              final sheetOpacity =
                  t <= 0.86 ? 1.0 : ((1.0 - t) / 0.14).clamp(0.0, 1.0);
              final arcSin = math.sin(t * math.pi);
              final sheenAlpha = (0.11 * arcSin).clamp(0.0, 0.12);
              final innerShadowAlpha = (0.18 * t).clamp(0.0, 0.20);

              return Stack(
                fit: StackFit.expand,
                children: [
                  // Bottom layer: next page resting flat & gently unveiled.
                  Transform.scale(
                    scale: nextScale,
                    alignment: hingeAlignment,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        cachedPages[nextIndex],
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: hingeAlignment,
                              end: outerAlignment,
                              colors: [
                                palette.espressoDark.withValues(
                                  alpha: castShadowAlpha * 1.15,
                                ),
                                palette.espressoDark.withValues(
                                  alpha: castShadowAlpha * 0.48,
                                ),
                                Colors.transparent,
                              ],
                              stops: [
                                0.0,
                                (shadowEdgeStop * 0.55).clamp(0.05, 0.9),
                                shadowEdgeStop,
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Top layer: current page lifting & folding smoothly around spine.
                  Opacity(
                    opacity: sheetOpacity,
                    child: Transform(
                      alignment: hingeAlignment,
                      transform: foldMatrix,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          cachedPages[baseIndex],
                          DecoratedBox(
                            decoration: BoxDecoration(
                              border: BorderDirectional(
                                end: BorderSide(
                                  color: palette.honeyGold.withValues(
                                    alpha: 0.45 * arcSin,
                                  ),
                                  width: 1.4,
                                ),
                              ),
                              gradient: LinearGradient(
                                begin: hingeAlignment,
                                end: outerAlignment,
                                colors: [
                                  palette.espressoDark.withValues(
                                    alpha: innerShadowAlpha,
                                  ),
                                  Colors.white.withValues(alpha: sheenAlpha),
                                  palette.espressoDark.withValues(
                                    alpha: innerShadowAlpha * 0.45,
                                  ),
                                ],
                                stops: const [0.0, 0.34, 1.0],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),

        // 2. Native transparent PageView driving continuous 1:1 touch drag,
        //    RTL/LTR swipe direction, and smooth fling physics.
        PageView.builder(
          key: const ValueKey('onboarding-page-view'),
          controller: pageController,
          physics: const PageScrollPhysics(parent: ClampingScrollPhysics()),
          itemCount: slides.length,
          onPageChanged: onPageChanged,
          itemBuilder: (_, _) => const SizedBox.expand(),
        ),
      ],
    );
  }
}

/// Gives each onboarding slide a subtle tactile warm-parchment leaf surface
/// with a faint spine shadow so the turning sheet reads physically like paper.
class _BookLeafSurface extends StatelessWidget {
  const _BookLeafSurface({
    required this.palette,
    required this.hingeAlignment,
    required this.outerAlignment,
    required this.child,
  });

  final KitabiPalette palette;
  final Alignment hingeAlignment;
  final Alignment outerAlignment;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            palette.warmIvory,
            palette.parchmentCream,
            palette.softBeige.withValues(alpha: 0.58),
          ],
          stops: const [0.0, 0.55, 1.0],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          child,
          // Subtle inner binding crease along the book spine edge.
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: hingeAlignment,
                  end: outerAlignment,
                  colors: [
                    palette.espressoBrown.withValues(alpha: 0.055),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.045],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OnboardingBackdropPainter extends CustomPainter {
  const _OnboardingBackdropPainter({required this.palette});

  final KitabiPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.34);
    final haloPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          palette.honeyGoldLight.withValues(alpha: 0.22),
          palette.honeyGoldSoft.withValues(alpha: 0.12),
          Colors.transparent,
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: size.width * 0.72));
    canvas.drawCircle(center, size.width * 0.72, haloPaint);
  }

  @override
  bool shouldRepaint(covariant _OnboardingBackdropPainter oldDelegate) =>
      oldDelegate.palette != palette;
}
