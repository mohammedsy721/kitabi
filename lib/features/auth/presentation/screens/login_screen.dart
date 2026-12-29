import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/kitabi_widgets.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';
import '../widgets/auth_editorial_components.dart';

/// Optional navigation arguments forwarded to [LoginScreen] (for example,
/// pre-filling a newly registered phone number and displaying a confirmation
/// banner after OTP verification).
class LoginScreenArgs {
  const LoginScreenArgs({
    this.initialPhone,
    this.successMessage,
  });

  final String? initialPhone;
  final String? successMessage;
}

/// Calm, minimalist editorial login screen built on Kitabi's warm cotton-paper
/// aesthetic with generous whitespace, quiet typography, subtle server config
/// access, and optional demo account quick-fill pills.
class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    this.initialPhone,
    this.initialSuccessMessage,
  });

  final String? initialPhone;
  final String? initialSuccessMessage;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _phoneController;
  final TextEditingController _passwordController = TextEditingController();
  String? _shownSessionExpiredMessage;
  String? _successBannerMessage;

  @override
  void initState() {
    super.initState();
    _phoneController = TextEditingController(
      text: widget.initialPhone?.trim() ?? '',
    );
    _successBannerMessage = widget.initialSuccessMessage?.trim().isNotEmpty == true
        ? widget.initialSuccessMessage!.trim()
        : null;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_successBannerMessage != null) {
        _showSuccessSnackBar(_successBannerMessage!);
      }
      final authState = context.read<AuthCubit>().state;
      if (authState is Unauthenticated &&
          authState.sessionExpiredMessage != null) {
        _showSessionExpiredSnackBar(authState.sessionExpiredMessage!);
      }
    });
  }

  @override
  void didUpdateWidget(covariant LoginScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialPhone != oldWidget.initialPhone &&
        widget.initialPhone != null &&
        widget.initialPhone!.trim().isNotEmpty) {
      _phoneController.text = widget.initialPhone!.trim();
    }
    if (widget.initialSuccessMessage != oldWidget.initialSuccessMessage &&
        widget.initialSuccessMessage != null &&
        widget.initialSuccessMessage!.trim().isNotEmpty) {
      _successBannerMessage = widget.initialSuccessMessage!.trim();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _successBannerMessage != null) {
          _showSuccessSnackBar(_successBannerMessage!);
        }
      });
    }
  }

  void _applyReturnedArgs(LoginScreenArgs args) {
    if (!mounted) return;
    setState(() {
      if (args.initialPhone != null && args.initialPhone!.trim().isNotEmpty) {
        _phoneController.text = args.initialPhone!.trim();
        _passwordController.clear();
      }
      if (args.successMessage != null &&
          args.successMessage!.trim().isNotEmpty) {
        _successBannerMessage = args.successMessage!.trim();
      }
    });
    if (args.successMessage != null && args.successMessage!.trim().isNotEmpty) {
      _showSuccessSnackBar(args.successMessage!.trim());
    }
  }

  void _showSuccessSnackBar(String message) {
    if (!mounted || message.trim().isEmpty) return;
    final palette = context.kitabiColors;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: palette.success,
          content: Row(
            children: [
              Icon(
                PhosphorIconsRegular.checkCircle,
                size: 18,
                color: palette.warmIvory,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    color: palette.warmIvory,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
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
                        // Minimal top bar with quiet centered brand signature.
                        Text(
                          l10n.appNameDual,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: palette.espressoBrown
                                .withValues(alpha: 0.78),
                            fontWeight: FontWeight.w600,
                          ),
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
                                    if (_successBannerMessage != null &&
                                        errorMessage == null) ...[
                                      AuthSuccessBanner(
                                        key: const ValueKey(
                                          'login-register-success-banner',
                                        ),
                                        message: _successBannerMessage!,
                                      ),
                                      const SizedBox(height: 18),
                                    ],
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
                                    const SizedBox(height: 6),
                                    Align(
                                      alignment:
                                          AlignmentDirectional.centerEnd,
                                      child: TextButton(
                                        key: const ValueKey(
                                          'login-forgot-password-btn',
                                        ),
                                        onPressed: isLoading
                                            ? null
                                            : () async {
                                                final resetPhone =
                                                    await context.push<String>(
                                                      AppRoutes.forgotPassword,
                                                      extra: _phoneController
                                                          .text
                                                          .trim(),
                                                    );
                                                if (resetPhone != null &&
                                                    resetPhone.isNotEmpty &&
                                                    mounted) {
                                                  setState(() {
                                                    _phoneController.text =
                                                        resetPhone;
                                                    _passwordController.clear();
                                                  });
                                                }
                                              },
                                        style: TextButton.styleFrom(
                                          foregroundColor:
                                              palette.espressoBrown,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 4,
                                          ),
                                          minimumSize: const Size(0, 32),
                                          tapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap,
                                        ),
                                        child: Text(
                                          l10n.authForgotPasswordCta,
                                          style: theme.textTheme.labelMedium
                                              ?.copyWith(
                                            color: palette.espressoBrown,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 18),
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

                        const SizedBox(height: 26),

                        // Quiet Footer Switch to Register.
                        AuthCalmFooterPrompt(
                          prompt: l10n.authNoAccountPrompt,
                          actionLabel: l10n.authCreateBorrowerCta,
                          onTap: () async {
                            final result = await context.push<LoginScreenArgs>(
                              AppRoutes.register,
                            );
                            if (result != null && mounted) {
                              _applyReturnedArgs(result);
                            }
                          },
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
