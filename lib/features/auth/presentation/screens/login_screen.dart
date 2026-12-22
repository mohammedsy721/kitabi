import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/config/server_config_sheet.dart';
import '../../../../core/di/repository_registry.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/kitabi_widgets.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';
import '../widgets/auth_editorial_components.dart';

/// Calm, minimalist editorial login screen built on Kitabi's warm cotton-paper
/// aesthetic with generous whitespace, quiet typography, subtle server config
/// access, and optional demo account quick-fill pills.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  String? _shownSessionExpiredMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final authState = context.read<AuthCubit>().state;
      if (authState is Unauthenticated &&
          authState.sessionExpiredMessage != null) {
        _showSessionExpiredSnackBar(authState.sessionExpiredMessage!);
      }
    });
  }

  void _showSessionExpiredSnackBar(String message) {
    if (!mounted || message.trim().isEmpty) return;
    if (_shownSessionExpiredMessage == message) return;
    _shownSessionExpiredMessage = message;
    final palette = context.kitabiColors;
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: palette.error,
          content: Row(
            children: [
              Icon(
                PhosphorIconsRegular.clockCountdown,
                size: 18,
                color: palette.warmIvory,
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(message)),
            ],
          ),
        ),
      );
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _fillDemoAccount({
    required String phone,
    required String password,
  }) {
    _phoneController.text = phone;
    _passwordController.text = password;
    setState(() {});
  }

  Future<void> _submitLogin() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    await context.read<AuthCubit>().login(
          phone: _phoneController.text.trim(),
          password: _passwordController.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.kitabiColors;
    final l10n = context.l10n;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: palette.parchmentCream,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: BlocListener<AuthCubit, AuthState>(
        listenWhen: (prev, curr) =>
            curr is Unauthenticated && curr.sessionExpiredMessage != null,
        listener: (context, authState) {
          if (authState is Unauthenticated &&
              authState.sessionExpiredMessage != null) {
            _showSessionExpiredSnackBar(authState.sessionExpiredMessage!);
          }
        },
        child: Scaffold(
          body: AuthCalmBackdrop(
            child: SafeArea(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(22, 12, 22, 32),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Minimal top bar with quiet brand signature & server config.
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                l10n.appNameDual,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: palette.espressoBrown
                                      .withValues(alpha: 0.78),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            AuthCalmIconButton(
                              buttonKey: const ValueKey(
                                'login-server-settings-btn',
                              ),
                              tooltip: l10n.serverConfigTitle,
                              onTap: () => showServerConfigSheet(context),
                              icon: const Icon(
                                PhosphorIconsRegular.slidersHorizontal,
                                size: 18,
                              ),
                            ),
                          ],
                        ).animate().fadeIn(
                              duration: const Duration(milliseconds: 300),
                            ),

                        const SizedBox(height: 22),

                        // Calm centered crest & welcome typography.
                        Center(
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: palette.warmIvory.withValues(alpha: 0.75),
                              border: Border.all(
                                color: palette.parchmentBorder
                                    .withValues(alpha: 0.8),
                              ),
                            ),
                            child: const KitabiLogoMark(size: 66),
                          ),
                        )
                            .animate(delay: const Duration(milliseconds: 40))
                            .fadeIn(duration: const Duration(milliseconds: 380))
                            .scale(
                              begin: const Offset(0.94, 0.94),
                              end: const Offset(1.0, 1.0),
                              curve: Curves.easeOutCubic,
                            ),
                        const SizedBox(height: 18),
                        Text(
                          l10n.authLoginWelcome,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineMedium?.copyWith(
                            color: palette.espressoBrown,
                            fontWeight: FontWeight.w700,
                          ),
                        )
                            .animate(delay: const Duration(milliseconds: 70))
                            .fadeIn(duration: const Duration(milliseconds: 360))
                            .slideY(begin: 0.05, end: 0),
                        const SizedBox(height: 8),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Text(
                            l10n.authLoginSubtitle,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: palette.mutedSepia,
                              height: 1.55,
                            ),
                          ),
                        )
                            .animate(delay: const Duration(milliseconds: 100))
                            .fadeIn(duration: const Duration(milliseconds: 360)),

                        const SizedBox(height: 26),

                        // Clean Cotton-Paper Login Form Sheet.
                        BlocBuilder<AuthCubit, AuthState>(
                          builder: (context, authState) {
                            final isLoading = authState is AuthLoading;
                            final errorMessage = authState is AuthError
                                ? authState.message
                                : null;

                            return AuthCalmSheet(
                              child: Form(
                                key: _formKey,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    if (errorMessage != null) ...[
                                      AuthErrorBanner(message: errorMessage),
                                      const SizedBox(height: 18),
                                    ],
                                    KitabiTextField(
                                      controller: _phoneController,
                                      labelText: l10n.authPhoneLabel,
                                      hintText: l10n.authPhoneHint,
                                      errorText: authState is AuthError
                                          ? authState.fieldError('phone')
                                          : null,
                                      prefixIcon: PhosphorIconsRegular.phone,
                                      keyboardType: TextInputType.phone,
                                      textInputAction: TextInputAction.next,
                                      textDirection: TextDirection.ltr,
                                      enabled: !isLoading,
                                      inputFormatters: <TextInputFormatter>[
                                        FilteringTextInputFormatter.allow(
                                          RegExp(r'[0-9+\-\s]'),
                                        ),
                                      ],
                                      validator: (value) {
                                        final digits = (value ?? '').replaceAll(
                                          RegExp(r'[^0-9]'),
                                          '',
                                        );
                                        if (digits.isEmpty) {
                                          return l10n.authErrorPhoneRequired;
                                        }
                                        if (digits.length < 9) {
                                          return l10n.authErrorPhoneInvalid;
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 16),
                                    KitabiTextField(
                                      controller: _passwordController,
                                      labelText: l10n.authPasswordLabel,
                                      hintText: l10n.authPasswordHint,
                                      errorText: authState is AuthError
                                          ? authState.fieldError('password')
                                          : null,
                                      prefixIcon: PhosphorIconsRegular.lock,
                                      obscureText: true,
                                      textInputAction: TextInputAction.done,
                                      enabled: !isLoading,
                                      onFieldSubmitted: (_) => _submitLogin(),
                                      validator: (value) {
                                        if (value == null || value.isEmpty) {
                                          return l10n.authErrorPasswordRequired;
                                        }
                                        if (value.length < 6) {
                                          return l10n.authErrorPasswordShort;
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 24),
                                    KitabiAnimatedButton(
                                      label: l10n.authSignIn,
                                      leadingIcon: PhosphorIconsRegular.signIn,
                                      isLoading: isLoading,
                                      enableShimmer: false,
                                      expanded: true,
                                      height: 52,
                                      onPressed:
                                          isLoading ? null : _submitLogin,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),

                        // Quiet Demo Quick-Fill Strip (Mock Mode only).
                        Builder(
                          builder: (context) {
                            final registry =
                                context.read<RepositoryRegistry?>();

                            Widget buildDemoStrip(bool showDemo) {
                              if (!showDemo) return const SizedBox.shrink();
                              return Padding(
                                padding: const EdgeInsets.only(top: 20),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Divider(
                                            color: palette.parchmentBorder
                                                .withValues(alpha: 0.7),
                                          ),
                                        ),
                                        Flexible(
                                          flex: 3,
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                            ),
                                            child: Text(
                                              l10n.authDemoBarTitle,
                                              textAlign: TextAlign.center,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                color: palette.mutedSepia,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          child: Divider(
                                            color: palette.parchmentBorder
                                                .withValues(alpha: 0.7),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _CalmDemoPill(
                                            label: l10n.authFillBorrower,
                                            icon: PhosphorIconsRegular.bookOpen,
                                            onTap: () => _fillDemoAccount(
                                              phone: '0911111111',
                                              password: 'password123',
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: _CalmDemoPill(
                                            label: l10n.authFillOwner,
                                            icon:
                                                PhosphorIconsRegular.storefront,
                                            onTap: () => _fillDemoAccount(
                                              phone: '0922222222',
                                              password: 'password123',
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              )
                                  .animate(
                                    delay: const Duration(milliseconds: 170),
                                  )
                                  .fadeIn(
                                    duration: const Duration(milliseconds: 340),
                                  );
                            }

                            if (registry == null) {
                              return buildDemoStrip(
                                AppConfig.activeUseMockData,
                              );
                            }
                            return ListenableBuilder(
                              listenable: registry.changes,
                              builder: (context, child) =>
                                  buildDemoStrip(registry.useMockData),
                            );
                          },
                        ),

                        const SizedBox(height: 26),

                        // Quiet Footer Switch to Register.
                        AuthCalmFooterPrompt(
                          prompt: l10n.authNoAccountPrompt,
                          actionLabel: l10n.authCreateBorrowerCta,
                          onTap: () => context.push(AppRoutes.register),
                        )
                            .animate(delay: const Duration(milliseconds: 210))
                            .fadeIn(
                              duration: const Duration(milliseconds: 320),
                            ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CalmDemoPill extends StatefulWidget {
  const _CalmDemoPill({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  State<_CalmDemoPill> createState() => _CalmDemoPillState();
}

class _CalmDemoPillState extends State<_CalmDemoPill> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 130),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            color: _pressed
                ? palette.honeyGoldSoft.withValues(alpha: 0.7)
                : palette.warmIvory.withValues(alpha: 0.88),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _pressed
                  ? palette.honeyGold.withValues(alpha: 0.7)
                  : palette.parchmentBorder.withValues(alpha: 0.9),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                widget.icon,
                size: 16,
                color: palette.espressoBrown.withValues(alpha: 0.85),
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: palette.espressoBrown,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
