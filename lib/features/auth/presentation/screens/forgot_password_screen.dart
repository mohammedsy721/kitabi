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
import '../cubit/forgot_password_cubit.dart';
import '../cubit/forgot_password_state.dart';
import '../widgets/auth_editorial_components.dart';
import '../widgets/otp_success_celebration.dart';
import '../widgets/paper_page_otp_field.dart';

/// Calm, Laravel-ready 3-step password recovery screen:
/// 1. Enter registered mobile number (`POST /api/forgot-password`)
/// 2. Verify 6-digit OTP code with resend countdown (`POST /api/verify-otp`)
/// 3. Set & confirm a new password (`POST /api/reset-password`)
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({
    super.key,
    this.initialPhone,
  });

  final String? initialPhone;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final GlobalKey<FormState> _phoneFormKey = GlobalKey<FormState>();
  final GlobalKey<FormState> _resetFormKey = GlobalKey<FormState>();

  late final TextEditingController _phoneController;
  final TextEditingController _otpController = TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  final FocusNode _otpFocusNode = FocusNode();

  String? _localOtpError;

  @override
  void initState() {
    super.initState();
    _phoneController = TextEditingController(
      text: widget.initialPhone?.trim() ?? '',
    );
    _newPasswordController.addListener(_onPasswordChanged);
    _confirmPasswordController.addListener(_onPasswordChanged);
  }

  void _onPasswordChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  bool get _passwordsMatch =>
      _newPasswordController.text.length >= 6 &&
      _confirmPasswordController.text.isNotEmpty &&
      _confirmPasswordController.text == _newPasswordController.text;

  @override
  void dispose() {
    _newPasswordController.removeListener(_onPasswordChanged);
    _confirmPasswordController.removeListener(_onPasswordChanged);
    _phoneController.dispose();
    _otpController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    _otpFocusNode.dispose();
    super.dispose();
  }

  void _handleBack(BuildContext blocContext, ForgotPasswordState state) {
    if (state.step == ForgotPasswordStep.verifyOtp && !state.isOtpVerified) {
      _otpController.clear();
      setState(() => _localOtpError = null);
      blocContext.read<ForgotPasswordCubit>().goBackToPhone();
      return;
    }
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.login);
    }
  }

  Future<void> _submitPhone(BuildContext blocContext) async {
    FocusScope.of(blocContext).unfocus();
    if (!(_phoneFormKey.currentState?.validate() ?? false)) return;

    final normalizedPhone = normalizeOtpDigits(_phoneController.text.trim());
    final sent = await blocContext.read<ForgotPasswordCubit>().sendOtp(
          normalizedPhone,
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

    await blocContext.read<ForgotPasswordCubit>().verifyOtp(normalizedOtp);
  }

  Future<void> _submitNewPassword(BuildContext blocContext) async {
    FocusScope.of(blocContext).unfocus();
    if (!(_resetFormKey.currentState?.validate() ?? false)) return;

    await blocContext
        .read<ForgotPasswordCubit>()
        .submitNewPassword(_newPasswordController.text);
  }

  void _showToast(
    BuildContext context, {
    required String message,
    required Color backgroundColor,
    required IconData icon,
  }) {
    final palette = context.kitabiColors;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: backgroundColor,
          content: Row(
            children: [
              Icon(icon, size: 18, color: palette.warmIvory),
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

    return BlocProvider<ForgotPasswordCubit>(
      create: (_) => ForgotPasswordCubit(
        authRepository: authRepository,
        localeProvider: () => localeCode,
        initialPhone: widget.initialPhone,
      ),
      child: BlocConsumer<ForgotPasswordCubit, ForgotPasswordState>(
        listenWhen: (previous, current) =>
            (!previous.isCompleted && current.isCompleted) ||
            (previous.infoMessage != current.infoMessage &&
                current.infoMessage != null),
        listener: (blocContext, state) {
          final palette = blocContext.kitabiColors;
          final l10n = blocContext.l10n;

          if (state.isCompleted) {
            final messenger = ScaffoldMessenger.of(blocContext);
            if (blocContext.canPop()) {
              blocContext.pop(state.phone);
            } else {
              blocContext.go(AppRoutes.login);
            }
            messenger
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
                          l10n.authResetSuccessToast,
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
            return;
          }

          if (state.infoMessage != null) {
            _showToast(
              blocContext,
              message: state.infoMessage!,
              backgroundColor: palette.espressoBrown,
              icon: PhosphorIconsRegular.paperPlaneTilt,
            );
            blocContext.read<ForgotPasswordCubit>().clearInfoMessage();
          }
        },
        builder: (blocContext, state) {
          final theme = Theme.of(blocContext);
          final palette = blocContext.kitabiColors;
          final l10n = blocContext.l10n;

          final (String heading, String subtitle) = switch (state.step) {
            ForgotPasswordStep.enterPhone => (
              l10n.authForgotTitle,
              l10n.authForgotSubtitle,
            ),
            ForgotPasswordStep.verifyOtp => (
              l10n.authOtpTitle,
              l10n.authOtpSubtitle(state.phone),
            ),
            ForgotPasswordStep.resetPassword => (
              l10n.authResetTitle,
              l10n.authResetSubtitle,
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
                            // Minimal top bar: calm back button & centered crest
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
                                  duration: const Duration(milliseconds: 280),
                                ),

                            const SizedBox(height: 18),

                            // 3-step editorial progress indicator
                            _ForgotPasswordStepBar(currentStep: state.step),
                            const SizedBox(height: 20),

                            // Step title & subtitle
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
                                  const SizedBox(height: 8),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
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

                            // Cotton-Paper Step Card
                            AuthCalmSheet(
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 260),
                                switchInCurve: Curves.easeOutCubic,
                                switchOutCurve: Curves.easeInCubic,
                                child: switch (state.step) {
                                  ForgotPasswordStep.enterPhone =>
                                    _buildPhoneStep(blocContext, state),
                                  ForgotPasswordStep.verifyOtp =>
                                    state.isOtpVerified
                                        ? OtpSuccessCelebration(
                                            key: const ValueKey(
                                              'forgot-otp-success-celebration',
                                            ),
                                            title: l10n.authOtpVerifiedTitle,
                                            subtitle: l10n
                                                .authOtpVerifiedResetSubtitle,
                                            onCompleted: () => blocContext
                                                .read<ForgotPasswordCubit>()
                                                .proceedToResetPassword(),
                                          )
                                        : _buildOtpStep(blocContext, state),
                                  ForgotPasswordStep.resetPassword =>
                                    _buildResetStep(blocContext, state),
                                },
                              ),
                            ),

                            const SizedBox(height: 22),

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

  Widget _buildPhoneStep(BuildContext blocContext, ForgotPasswordState state) {
    final l10n = blocContext.l10n;
    return Form(
      key: _phoneFormKey,
      child: Column(
        key: const ValueKey('forgot-step-phone'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (state.errorMessage != null &&
              state.fieldError('phone') == null) ...[
            AuthErrorBanner(message: state.errorMessage!),
            const SizedBox(height: 16),
          ],
          KitabiTextField(
            key: const ValueKey('forgot-phone-field'),
            controller: _phoneController,
            labelText: l10n.authPhoneLabel,
            hintText: l10n.authPhoneHint,
            errorText: state.fieldError('phone'),
            prefixIcon: PhosphorIconsRegular.phone,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.done,
            textDirection: TextDirection.ltr,
            enabled: !state.isLoading,
            onFieldSubmitted: (_) => _submitPhone(blocContext),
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
          const SizedBox(height: 22),
          KitabiAnimatedButton(
            key: const ValueKey('forgot-send-otp-btn'),
            label: l10n.authForgotSendOtpBtn,
            leadingIcon: PhosphorIconsRegular.paperPlaneTilt,
            isLoading: state.isLoading,
            enableShimmer: false,
            expanded: true,
            height: 52,
            onPressed: state.isLoading ? null : () => _submitPhone(blocContext),
          ),
        ],
      ),
    );
  }

  Widget _buildOtpStep(BuildContext blocContext, ForgotPasswordState state) {
    final l10n = blocContext.l10n;
    final palette = blocContext.kitabiColors;
    final theme = Theme.of(blocContext);
    final otpError = _localOtpError ?? state.fieldError('otp');

    return Column(
      key: const ValueKey('forgot-step-otp'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.errorMessage != null && otpError == null) ...[
          AuthErrorBanner(message: state.errorMessage!),
          const SizedBox(height: 14),
        ],

        // 6-page artisanal parchment OTP input (code is delivered strictly on backend)
        PaperPageOtpField(
          fieldKey: const ValueKey('forgot-otp-field'),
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

        // Resend countdown / action & Edit Phone row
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
                    key: const ValueKey('forgot-resend-otp-btn'),
                    onPressed: state.canResend
                        ? () => blocContext
                            .read<ForgotPasswordCubit>()
                            .resendOtp()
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
              key: const ValueKey('forgot-change-phone-btn'),
              onPressed: state.isLoading
                  ? null
                  : () {
                      _otpController.clear();
                      setState(() => _localOtpError = null);
                      blocContext.read<ForgotPasswordCubit>().goBackToPhone();
                    },
              style: TextButton.styleFrom(
                foregroundColor: palette.mutedSepia,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                minimumSize: const Size(0, 36),
              ),
              child: Text(
                l10n.authOtpChangePhone,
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
          key: const ValueKey('forgot-verify-otp-btn'),
          label: l10n.authOtpVerifyBtn,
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

  Widget _buildResetStep(BuildContext blocContext, ForgotPasswordState state) {
    final l10n = blocContext.l10n;
    final palette = blocContext.kitabiColors;
    final theme = Theme.of(blocContext);

    return Form(
      key: _resetFormKey,
      child: Column(
        key: const ValueKey('forgot-step-reset'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (state.errorMessage != null &&
              state.fieldError('password') == null) ...[
            AuthErrorBanner(message: state.errorMessage!),
            const SizedBox(height: 16),
          ],
          KitabiTextField(
            key: const ValueKey('forgot-new-password-field'),
            controller: _newPasswordController,
            labelText: l10n.authResetNewPasswordLabel,
            hintText: l10n.authResetNewPasswordHint,
            errorText: state.fieldError('password'),
            prefixIcon: PhosphorIconsRegular.lock,
            obscureText: true,
            textInputAction: TextInputAction.next,
            enabled: !state.isLoading,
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
          AuthPasswordStrengthMeter(password: _newPasswordController.text),
          const SizedBox(height: 15),
          KitabiTextField(
            key: const ValueKey('forgot-confirm-password-field'),
            controller: _confirmPasswordController,
            labelText: l10n.authResetConfirmPasswordLabel,
            hintText: l10n.authResetConfirmPasswordHint,
            prefixIcon: PhosphorIconsRegular.lock,
            obscureText: true,
            textInputAction: TextInputAction.done,
            enabled: !state.isLoading,
            onFieldSubmitted: (_) => _submitNewPassword(blocContext),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return l10n.authErrorPasswordRequired;
              }
              if (value != _newPasswordController.text) {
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
          const SizedBox(height: 22),
          KitabiAnimatedButton(
            key: const ValueKey('forgot-reset-submit-btn'),
            label: l10n.authResetSubmitBtn,
            leadingIcon: PhosphorIconsRegular.checkCircle,
            isLoading: state.isLoading,
            enableShimmer: false,
            expanded: true,
            height: 52,
            onPressed:
                state.isLoading ? null : () => _submitNewPassword(blocContext),
          ),
        ],
      ),
    );
  }
}

class _ForgotPasswordStepBar extends StatelessWidget {
  const _ForgotPasswordStepBar({required this.currentStep});

  final ForgotPasswordStep currentStep;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final activeIdx = currentStep.index;

    final labels = <String>[
      l10n.authForgotStepPhone,
      l10n.authForgotStepOtp,
      l10n.authForgotStepReset,
    ];

    return Row(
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
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  color: i <= activeIdx
                      ? palette.honeyGold
                      : palette.parchmentBorder,
                ),
              ),
            ),
          Flexible(
            flex: 0,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 88),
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
                          : palette.mutedSepia,
                      fontWeight: i == activeIdx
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
    );
  }
}
