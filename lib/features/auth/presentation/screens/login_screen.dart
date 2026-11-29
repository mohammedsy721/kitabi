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

/// Mobile-first authentication screen with Warm Paper card styling,
/// live AR/EN toggle, error shake validation, and optional mock demo quick-fill.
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

    return BlocListener<AuthCubit, AuthState>(
      listenWhen: (prev, curr) =>
          curr is Unauthenticated && curr.sessionExpiredMessage != null,
      listener: (context, authState) {
        if (authState is Unauthenticated &&
            authState.sessionExpiredMessage != null) {
          _showSessionExpiredSnackBar(authState.sessionExpiredMessage!);
        }
      },
      child: Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: palette.warmPaperGradient),
        child: SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Top bar with Kitabi motif & instant AR/EN switch
                    Row(
                      children: [
                        const KitabiLogoMark(size: 40),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            l10n.appNameDual,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: palette.espressoBrown,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Tooltip(
                          message: l10n.serverConfigTitle,
                          child: Material(
                            color: palette.warmIvory,
                            shape: CircleBorder(
                              side: BorderSide(
                                color: palette.parchmentBorder,
                                width: 1.1,
                              ),
                            ),
                            child: InkWell(
                              key: const ValueKey(
                                'login-server-settings-btn',
                              ),
                              onTap: () => showServerConfigSheet(context),
                              customBorder: const CircleBorder(),
                              child: SizedBox(
                                width: 38,
                                height: 38,
                                child: Icon(
                                  PhosphorIconsRegular.slidersHorizontal,
                                  size: 18,
                                  color: palette.espressoBrown,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const LanguageToggleButton(),
                      ],
                    )
                        .animate()
                        .fadeIn(duration: const Duration(milliseconds: 350)),
                    const SizedBox(height: 26),

                    // Animated welcome header
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: palette.honeyGoldSoft,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: palette.honeyGold.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            PhosphorIconsRegular.bookOpenText,
                            size: 15,
                            color: palette.espressoBrown,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            l10n.appName,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: palette.espressoBrown,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    )
                        .animate(delay: const Duration(milliseconds: 60))
                        .fadeIn(duration: const Duration(milliseconds: 380))
                        .slideY(begin: 0.14, end: 0),
                    const SizedBox(height: 14),
                    Text(
                      l10n.authLoginWelcome,
                      style: theme.textTheme.displaySmall?.copyWith(
                        color: palette.espressoBrown,
                      ),
                    )
                        .animate(delay: const Duration(milliseconds: 110))
                        .fadeIn(duration: const Duration(milliseconds: 420))
                        .slideY(begin: 0.14, end: 0),
                    const SizedBox(height: 8),
                    Text(
                      l10n.authLoginSubtitle,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: palette.mutedSepia,
                      ),
                    )
                        .animate(delay: const Duration(milliseconds: 160))
                        .fadeIn(duration: const Duration(milliseconds: 420))
                        .slideY(begin: 0.12, end: 0),
                    const SizedBox(height: 24),

                    // Paper-styled Login Form Card
                    BlocBuilder<AuthCubit, AuthState>(
                      builder: (context, authState) {
                        final isLoading = authState is AuthLoading;
                        final errorMessage =
                            authState is AuthError ? authState.message : null;

                        return KitabiCard(
                          entranceDelay: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.all(20),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (errorMessage != null) ...[
                                  _InlineErrorBanner(message: errorMessage),
                                  const SizedBox(height: 16),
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
                                    final digits = (value ?? '')
                                        .replaceAll(RegExp(r'[^0-9]'), '');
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
                                const SizedBox(height: 22),
                                KitabiAnimatedButton(
                                  label: l10n.authSignIn,
                                  leadingIcon: PhosphorIconsRegular.signIn,
                                  isLoading: isLoading,
                                  expanded: true,
                                  onPressed: isLoading ? null : _submitLogin,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),

                    Builder(
                      builder: (context) {
                        final registry = context.read<RepositoryRegistry?>();
                        Widget buildDemoCard(bool showDemo) {
                          if (!showDemo) return const SizedBox.shrink();
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const SizedBox(height: 18),
                              KitabiCard(
                        entranceDelay: const Duration(milliseconds: 280),
                        backgroundColor: palette.softBeige.withValues(alpha: 0.7),
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  PhosphorIconsRegular.sparkle,
                                  size: 16,
                                  color: palette.honeyGold,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    l10n.authDemoBarTitle,
                                    style: theme.textTheme.labelMedium?.copyWith(
                                      color: palette.espressoBrown,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _DemoQuickFillChip(
                                  label: l10n.authFillBorrower,
                                  icon: PhosphorIconsRegular.bookOpen,
                                  onTap: () => _fillDemoAccount(
                                    phone: '0911111111',
                                    password: 'password123',
                                  ),
                                ),
                                _DemoQuickFillChip(
                                  label: l10n.authFillOwner,
                                  icon: PhosphorIconsRegular.storefront,
                                  onTap: () => _fillDemoAccount(
                                    phone: '0922222222',
                                    password: 'password123',
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                            ],
                          );
                        }

                        if (registry == null) {
                          return buildDemoCard(AppConfig.activeUseMockData);
                        }
                        return ListenableBuilder(
                          listenable: registry.changes,
                          builder: (context, child) =>
                              buildDemoCard(registry.useMockData),
                        );
                      },
                    ),
                    const SizedBox(height: 20),

                    // Register CTA
                    Center(
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 4,
                        children: [
                          Text(
                            l10n.authNoAccountPrompt,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: palette.mutedSepia,
                            ),
                          ),
                          TextButton(
                            onPressed: () => context.push(AppRoutes.register),
                            child: Text(
                              l10n.authCreateBorrowerCta,
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: palette.espressoBrown,
                                decoration: TextDecoration.underline,
                                decorationColor: palette.honeyGold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                        .animate(delay: const Duration(milliseconds: 340))
                        .fadeIn(duration: const Duration(milliseconds: 350)),
                  ],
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

class _DemoQuickFillChip extends StatefulWidget {
  const _DemoQuickFillChip({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  State<_DemoQuickFillChip> createState() => _DemoQuickFillChipState();
}

class _DemoQuickFillChipState extends State<_DemoQuickFillChip> {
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
        scale: _pressed ? 0.94 : 1.0,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutBack,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: palette.warmIvory,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: _pressed ? palette.honeyGold : palette.parchmentBorder,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(widget.icon, size: 15, color: palette.espressoBrown),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: palette.espressoBrown,
                    fontWeight: FontWeight.w700,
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

class _InlineErrorBanner extends StatelessWidget {
  const _InlineErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: palette.errorSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.error.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          Icon(
            PhosphorIconsRegular.warningCircle,
            size: 18,
            color: palette.error,
          ),
          const SizedBox(width: 8),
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
          hz: 4,
          amount: 4,
          duration: const Duration(milliseconds: 350),
        );
  }
}
