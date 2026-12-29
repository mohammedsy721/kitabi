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
import '../../data/repositories/auth_repository.dart';
import '../cubit/register_cubit.dart';
import '../cubit/register_state.dart';
import '../widgets/auth_editorial_components.dart';
import '../widgets/otp_success_celebration.dart';
import '../widgets/paper_page_otp_field.dart';
import 'login_screen.dart';

/// Calm, Laravel-ready 2-step registration screen exclusively for new
/// **Customers (Borrowers)**:
/// 1. Enter full name, mobile number, password, and confirmation (`POST /api/register/send-otp`)
/// 2. Verify 6-digit OTP inside artisanal paper-page cells (`POST /api/register/verify-otp`),
///    play the book-seal verification celebration, and navigate cleanly to
///    [LoginScreen] with a confirmation banner and pre-filled mobile number.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  final FocusNode _otpFocusNode = FocusNode();

  String? _localOtpError;

  @override
  void initState() {
    super.initState();
    _passwordController.addListener(_onPasswordChanged);
    _confirmPasswordController.addListener(_onPasswordChanged);
  }

  void _onPasswordChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  bool get _passwordsMatch =>
      _passwordController.text.length >= 6 &&
      _confirmPasswordController.text.isNotEmpty &&
      _confirmPasswordController.text == _passwordController.text;

  @override
  void dispose() {
    _passwordController.removeListener(_onPasswordChanged);
    _confirmPasswordController.removeListener(_onPasswordChanged);
    _nameController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _otpController.dispose();
    _otpFocusNode.dispose();
    super.dispose();
  }

  void _handleBack(BuildContext blocContext, RegisterState state) {
    if (state.step == RegisterStep.verifyOtp && !state.isOtpVerified) {
      _otpController.clear();
      setState(() => _localOtpError = null);
      blocContext.read<RegisterCubit>().goBackToDetails();
      return;
    }
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.login);
    }
  }

  Future<void> _submitDetails(BuildContext blocContext) async {
    FocusScope.of(blocContext).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final normalizedPhone = normalizeOtpDigits(_phoneController.text.trim());
    final sent = await blocContext.read<RegisterCubit>().sendRegistrationOtp(
          name: _nameController.text.trim(),
          phone: normalizedPhone,
          password: _passwordController.text,
        );
    if (sent && mounted) {
      _otpController.clear();
      setState(() => _localOtpError = null);
    }
  }

  Future<void> _submitOtp(BuildContext blocContext) async {
    FocusScope.of(blocContext).unfocus();
    final l10n = blocContext.l10n;
    final normalizedOtp = normalizeOtpDigits(
      _otpController.text,
    ).replaceAll(RegExp(r'[^0-9]'), '');

    if (normalizedOtp.length < 6) {
      setState(() => _localOtpError = l10n.authErrorOtpRequired);
      return;
    }
    if (_localOtpError != null) {
      setState(() => _localOtpError = null);
    }

    await blocContext.read<RegisterCubit>().verifyOtp(normalizedOtp);
  }

  void _navigateToLoginAfterSuccess(BuildContext blocContext, String phone) {
    if (!mounted) return;
    final l10n = blocContext.l10n;
    final args = LoginScreenArgs(
      initialPhone: phone,
      successMessage: l10n.authRegisterOtpSuccessLogin,
    );

    if (blocContext.canPop()) {
      blocContext.pop<LoginScreenArgs>(args);
    } else {
      blocContext.go(AppRoutes.login, extra: args);
    }
  }

  void _showInfoToast(BuildContext context, String message) {
    final palette = context.kitabiColors;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: palette.espressoBrown,
          content: Row(
            children: [
              Icon(
                PhosphorIconsRegular.paperPlaneTilt,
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

  @override
  Widget build(BuildContext context) {
    final authRepository = context.read<AuthRepository>();
    final localeCode = Localizations.localeOf(context).languageCode;

    return BlocProvider<RegisterCubit>(
      create: (_) => RegisterCubit(
        authRepository: authRepository,
        localeProvider: () => localeCode,
      ),
      child: BlocConsumer<RegisterCubit, RegisterState>(
        listenWhen: (previous, current) =>
            previous.infoMessage != current.infoMessage &&
            current.infoMessage != null,
        listener: (blocContext, state) {
          if (state.infoMessage != null) {
            _showInfoToast(blocContext, state.infoMessage!);
            blocContext.read<RegisterCubit>().clearInfoMessage();
          }
        },
        builder: (blocContext, state) {
          final theme = Theme.of(blocContext);
          final palette = blocContext.kitabiColors;
          final l10n = blocContext.l10n;

          final (String heading, String subtitle) = switch (state.step) {
            RegisterStep.enterDetails => (
              l10n.authRegisterTitle,
              l10n.authRegisterSubtitle,
            ),
            RegisterStep.verifyOtp => (
              l10n.authRegisterOtpTitle,
              l10n.authRegisterOtpSubtitle(state.phone),
            ),
          };

          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.dark.copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: palette.parchmentCream,
              systemNavigationBarIconBrightness: Brightness.dark,
            ),
            child: Scaffold(
              body: AuthCalmBackdrop(
                child: SafeArea(
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(22, 12, 22, 32),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 460),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Minimal top row: calm back button & centered crest.
                            Row(
                              children: [
                                AuthCalmIconButton(
                                  onTap: () => _handleBack(blocContext, state),
                                  icon: const BackButtonIcon(),
                                ),
                                const Expanded(
                                  child: Center(
                                    child: KitabiLogoMark(size: 38),
                                  ),
                                ),
                                const SizedBox(width: 40),
                              ],
                            ).animate().fadeIn(
                                  duration: const Duration(milliseconds: 300),
                                ),

                            const SizedBox(height: 16),

                            // 2-step editorial progress bar
                            _RegisterStepBar(
                              currentStep: state.step,
                              isCompleted: state.isOtpVerified,
                            ),

                            const SizedBox(height: 18),

                            // Serene centered title & subtitle.
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 220),
                              child: Column(
                                key: ValueKey(state.step),
                                children: [
                                  Text(
                                    heading,
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.headlineMedium
                                        ?.copyWith(
                                      color: palette.espressoBrown,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                    ),
                                    child: Text(
                                      subtitle,
                                      textAlign: TextAlign.center,
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                        color: palette.mutedSepia,
                                        height: 1.55,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 22),

                            // Clean Cotton-Paper Sheet transitioning between Details,
                            // Paper-Page OTP, and Book-Seal Celebration.
                            AuthCalmSheet(
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 260),
                                switchInCurve: Curves.easeOutCubic,
                                switchOutCurve: Curves.easeInCubic,
                                child: switch (state.step) {
                                  RegisterStep.enterDetails =>
                                    _buildDetailsStep(blocContext, state),
                                  RegisterStep.verifyOtp =>
                                    state.isOtpVerified
                                        ? OtpSuccessCelebration(
                                            key: const ValueKey(
                                              'register-otp-success-celebration',
                                            ),
                                            title: l10n.authOtpVerifiedTitle,
                                            subtitle: l10n
                                                .authOtpVerifiedRegisterSubtitle,
                                            onCompleted: () =>
                                                _navigateToLoginAfterSuccess(
                                                  blocContext,
                                                  state.phone,
                                                ),
                                          )
                                        : _buildOtpStep(blocContext, state),
                                },
                              ),
                            ),

                            const SizedBox(height: 24),

                            // Quiet Footer Switch to Login.
                            AuthCalmFooterPrompt(
                              prompt: l10n.authHaveAccountPrompt,
                              actionLabel: l10n.authLoginCta,
                              onTap: () {
                                if (blocContext.canPop()) {
                                  blocContext.pop();
                                } else {
                                  blocContext.go(AppRoutes.login);
                                }
                              },
                            )
                                .animate(
                                  delay: const Duration(milliseconds: 180),
                                )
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
          );
        },
      ),
    );
  }

  Widget _buildDetailsStep(BuildContext blocContext, RegisterState state) {
    final theme = Theme.of(blocContext);
    final palette = blocContext.kitabiColors;
    final l10n = blocContext.l10n;
    final isLoading = state.isLoading;

    final hasFieldSpecificError =
        state.fieldError('name') != null ||
        state.fieldError('phone') != null ||
        state.fieldError('password') != null;

    return Form(
      key: _formKey,
      child: Column(
        key: const ValueKey('register-step-details'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (state.errorMessage != null && !hasFieldSpecificError) ...[
            AuthErrorBanner(message: state.errorMessage!),
            const SizedBox(height: 18),
          ],

          // Full Name.
          KitabiTextField(
            key: const ValueKey('register-name-field'),
            controller: _nameController,
            labelText: l10n.authFullNameLabel,
            hintText: l10n.authFullNameLabel,
            errorText: state.fieldError('name'),
            prefixIcon: PhosphorIconsRegular.user,
            textInputAction: TextInputAction.next,
            enabled: !isLoading,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return l10n.authErrorNameRequired;
              }
              return null;
            },
          ),
          const SizedBox(height: 15),

          // Mobile Number.
          KitabiTextField(
            key: const ValueKey('register-phone-field'),
            controller: _phoneController,
            labelText: l10n.authPhoneLabel,
            hintText: l10n.authPhoneLabel,
            errorText: state.fieldError('phone'),
            prefixIcon: PhosphorIconsRegular.phone,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            textDirection: TextDirection.ltr,
            enabled: !isLoading,
            inputFormatters: <TextInputFormatter>[
              FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩۰-۹+\-\s]')),
            ],
            validator: (value) {
              final digits = normalizeOtpDigits(
                value ?? '',
              ).replaceAll(RegExp(r'[^0-9]'), '');
              if (digits.isEmpty) {
                return l10n.authErrorPhoneRequired;
              }
              if (digits.length < 9) {
                return l10n.authErrorPhoneInvalid;
              }
              return null;
            },
          ),
          const SizedBox(height: 15),

          // Password + Minimal Strength Hairline.
          KitabiTextField(
            key: const ValueKey('register-password-field'),
            controller: _passwordController,
            labelText: l10n.authPasswordLabel,
            hintText: l10n.authPasswordLabel,
            errorText: state.fieldError('password'),
            prefixIcon: PhosphorIconsRegular.lock,
            obscureText: true,
            textInputAction: TextInputAction.next,
            enabled: !isLoading,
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
          AuthPasswordStrengthMeter(password: _passwordController.text),
          const SizedBox(height: 15),

          // Confirm Password + Quiet Match Hint.
          KitabiTextField(
            key: const ValueKey('register-confirm-password-field'),
            controller: _confirmPasswordController,
            labelText: l10n.authConfirmPasswordLabel,
            hintText: l10n.authConfirmPasswordLabel,
            prefixIcon: PhosphorIconsRegular.lock,
            obscureText: true,
            textInputAction: TextInputAction.done,
            enabled: !isLoading,
            onFieldSubmitted: (_) => _submitDetails(blocContext),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return l10n.authErrorPasswordRequired;
              }
              if (value != _passwordController.text) {
                return l10n.authErrorPasswordMismatch;
              }
              return null;
            },
          ),
          if (_passwordsMatch)
            Padding(
              padding: const EdgeInsets.only(top: 7, left: 4, right: 4),
              child: Row(
                children: [
                  Icon(
                    PhosphorIconsFill.checkCircle,
                    size: 14,
                    color: palette.success,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    l10n.authPasswordMatch,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: palette.success,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 24),
          KitabiAnimatedButton(
            key: const ValueKey('register-send-otp-btn'),
            label: l10n.authRegister,
            leadingIcon: PhosphorIconsRegular.paperPlaneTilt,
            isLoading: isLoading,
            enableShimmer: false,
            expanded: true,
            height: 52,
            onPressed: isLoading ? null : () => _submitDetails(blocContext),
          ),
        ],
      ),
    );
  }

  Widget _buildOtpStep(BuildContext blocContext, RegisterState state) {
    final l10n = blocContext.l10n;
    final palette = blocContext.kitabiColors;
    final theme = Theme.of(blocContext);
    final otpError = _localOtpError ?? state.fieldError('otp');

    return Column(
      key: const ValueKey('register-step-otp'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.errorMessage != null && otpError == null) ...[
          AuthErrorBanner(message: state.errorMessage!),
          const SizedBox(height: 14),
        ],

        // 6 artisanal folded paper-page OTP cells (code is delivered strictly on backend)
        PaperPageOtpField(
          fieldKey: const ValueKey('register-otp-field'),
          controller: _otpController,
          focusNode: _otpFocusNode,
          enabled: !state.isLoading,
          hasError: otpError != null,
          isVerified: state.isOtpVerified,
          onChanged: (value) {
            final normalized = normalizeOtpDigits(
              value,
            ).replaceAll(RegExp(r'[^0-9]'), '');
            if (normalized != value) {
              _otpController.value = TextEditingValue(
                text: normalized,
                selection: TextSelection.collapsed(offset: normalized.length),
              );
            }
            if (_localOtpError != null) {
              setState(() => _localOtpError = null);
            } else {
              setState(() {});
            }
          },
          onSubmitted: (_) => _submitOtp(blocContext),
        ),

        if (otpError != null) ...[
          const SizedBox(height: 8),
          Text(
            otpError,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: palette.error,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],

        const SizedBox(height: 14),

        // Resend countdown / action & Edit Details button
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 4,
          children: [
            state.resendSecondsRemaining > 0
                ? Text(
                    l10n.authOtpResendWait(state.resendSecondsRemaining),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: palette.mutedSepia,
                      fontWeight: FontWeight.w600,
                    ),
                  )
                : TextButton.icon(
                    key: const ValueKey('register-resend-otp-btn'),
                    onPressed: state.canResend
                        ? () => blocContext.read<RegisterCubit>().resendOtp()
                        : null,
                    style: TextButton.styleFrom(
                      foregroundColor: palette.espressoBrown,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      minimumSize: const Size(0, 36),
                    ),
                    icon: const Icon(
                      PhosphorIconsRegular.arrowsClockwise,
                      size: 15,
                    ),
                    label: Text(
                      l10n.authOtpResendBtn,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: palette.espressoBrown,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
            TextButton(
              key: const ValueKey('register-edit-details-btn'),
              onPressed: state.isLoading
                  ? null
                  : () {
                      _otpController.clear();
                      setState(() => _localOtpError = null);
                      blocContext.read<RegisterCubit>().goBackToDetails();
                    },
              style: TextButton.styleFrom(
                foregroundColor: palette.mutedSepia,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                minimumSize: const Size(0, 36),
              ),
              child: Text(
                l10n.authRegisterEditDetails,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: palette.mutedSepia,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 18),
        KitabiAnimatedButton(
          key: const ValueKey('register-verify-otp-btn'),
          label: l10n.authRegisterOtpVerifyBtn,
          leadingIcon: PhosphorIconsRegular.shieldCheck,
          isLoading: state.isLoading,
          enableShimmer: false,
          expanded: true,
          height: 52,
          onPressed: state.isLoading ? null : () => _submitOtp(blocContext),
        ),
      ],
    );
  }
}

class _RegisterStepBar extends StatelessWidget {
  const _RegisterStepBar({
    required this.currentStep,
    required this.isCompleted,
  });

  final RegisterStep currentStep;
  final bool isCompleted;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final activeIdx = isCompleted ? 2 : currentStep.index;

    final labels = <String>[
      l10n.authRegisterStepDetails,
      l10n.authRegisterStepOtp,
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < labels.length; i++) ...[
            if (i > 0)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 240),
                    height: 1.5,
                    margin: const EdgeInsets.symmetric(horizontal: 10),
                    color: i <= activeIdx
                        ? (isCompleted ? palette.success : palette.honeyGold)
                        : palette.parchmentBorder,
                  ),
                ),
              ),
            Flexible(
              flex: 0,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 110),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i < activeIdx
                            ? palette.success
                            : (i == activeIdx
                                  ? palette.espressoBrown
                                  : palette.softBeige),
                        border: Border.all(
                          color: i < activeIdx
                              ? palette.success
                              : (i == activeIdx
                                    ? palette.espressoBrown
                                    : palette.parchmentBorder),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: i < activeIdx
                          ? Icon(
                              PhosphorIconsRegular.check,
                              size: 13,
                              color: palette.warmIvory,
                            )
                          : Text(
                              '${i + 1}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: i == activeIdx
                                    ? palette.warmIvory
                                    : palette.mutedSepia,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      labels[i],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: i == activeIdx
                            ? palette.espressoBrown
                            : (i < activeIdx
                                  ? palette.success
                                  : palette.mutedSepia),
                        fontWeight: (i == activeIdx || i < activeIdx)
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
