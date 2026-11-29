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

/// Borrower account registration screen using mobile number, delivery
/// location, and preferred payment method with staggered field animations.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _paymentController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _locationController.dispose();
    _paymentController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submitRegister() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final l10n = context.l10n;
    final palette = context.kitabiColors;
    final messenger = ScaffoldMessenger.of(context);

    final succeeded = await context.read<AuthCubit>().register(
          name: _nameController.text.trim(),
          phone: _phoneController.text.trim(),
          password: _passwordController.text,
          location: _locationController.text.trim(),
          paymentInfo: _paymentController.text.trim(),
        );

    if (succeeded && mounted) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            backgroundColor: palette.success,
            content: Row(
              children: [
                Icon(
                  PhosphorIconsRegular.checkCircle,
                  size: 18,
                  color: palette.warmIvory,
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(l10n.authRegisterSuccess)),
              ],
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.kitabiColors;
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.login);
            }
          },
          icon: const BackButtonIcon(),
        ),
        title: Text(l10n.authRegisterTitle),
        actions: const [
          Padding(
            padding: EdgeInsetsDirectional.only(end: 16),
            child: LanguageToggleButton(),
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(gradient: palette.warmPaperGradient),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.authRegisterSubtitle,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: palette.mutedSepia,
                      ),
                    )
                        .animate()
                        .fadeIn(duration: const Duration(milliseconds: 350))
                        .slideY(begin: 0.1, end: 0),
                    const SizedBox(height: 18),
                    BlocBuilder<AuthCubit, AuthState>(
                      builder: (context, authState) {
                        final isLoading = authState is AuthLoading;
                        final errorMessage =
                            authState is AuthError ? authState.message : null;

                        return KitabiCard(
                          padding: const EdgeInsets.all(20),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (errorMessage != null) ...[
                                  _RegisterErrorBanner(message: errorMessage),
                                  const SizedBox(height: 16),
                                ],
                                StaggeredListItem(
                                  index: 0,
                                  child: KitabiTextField(
                                    controller: _nameController,
                                    labelText: l10n.authFullNameLabel,
                                    hintText: l10n.authFullNameHint,
                                    errorText: authState is AuthError
                                        ? authState.fieldError('name')
                                        : null,
                                    prefixIcon: PhosphorIconsRegular.user,
                                    textInputAction: TextInputAction.next,
                                    enabled: !isLoading,
                                    validator: (value) {
                                      if (value == null ||
                                          value.trim().isEmpty) {
                                        return l10n.authErrorNameRequired;
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                                const SizedBox(height: 14),
                                StaggeredListItem(
                                  index: 1,
                                  child: KitabiTextField(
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
                                ),
                                const SizedBox(height: 14),
                                StaggeredListItem(
                                  index: 2,
                                  child: KitabiTextField(
                                    controller: _locationController,
                                    labelText: l10n.authLocationLabel,
                                    hintText: l10n.authLocationHint,
                                    errorText: authState is AuthError
                                        ? authState.fieldError('location')
                                        : null,
                                    prefixIcon: PhosphorIconsRegular.mapPin,
                                    textInputAction: TextInputAction.next,
                                    enabled: !isLoading,
                                    validator: (value) {
                                      if (value == null ||
                                          value.trim().isEmpty) {
                                        return l10n.authErrorLocationRequired;
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                                const SizedBox(height: 14),
                                StaggeredListItem(
                                  index: 3,
                                  child: KitabiTextField(
                                    controller: _paymentController,
                                    labelText: l10n.authPaymentLabel,
                                    hintText: l10n.authPaymentHint,
                                    errorText: authState is AuthError
                                        ? authState.fieldError('payment_info')
                                        : null,
                                    prefixIcon: PhosphorIconsRegular.wallet,
                                    textInputAction: TextInputAction.next,
                                    enabled: !isLoading,
                                    validator: (value) {
                                      if (value == null ||
                                          value.trim().isEmpty) {
                                        return l10n.authErrorPaymentRequired;
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                                const SizedBox(height: 14),
                                StaggeredListItem(
                                  index: 4,
                                  child: KitabiTextField(
                                    controller: _passwordController,
                                    labelText: l10n.authPasswordLabel,
                                    errorText: authState is AuthError
                                        ? authState.fieldError('password')
                                        : null,
                                    hintText: l10n.authPasswordHint,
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
                                ),
                                const SizedBox(height: 14),
                                StaggeredListItem(
                                  index: 5,
                                  child: KitabiTextField(
                                    controller: _confirmPasswordController,
                                    labelText: l10n.authConfirmPasswordLabel,
                                    hintText: l10n.authConfirmPasswordHint,
                                    prefixIcon: PhosphorIconsRegular.lock,
                                    obscureText: true,
                                    textInputAction: TextInputAction.done,
                                    enabled: !isLoading,
                                    onFieldSubmitted: (_) => _submitRegister(),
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
                                ),
                                const SizedBox(height: 22),
                                KitabiAnimatedButton(
                                  label: l10n.authRegister,
                                  leadingIcon: PhosphorIconsRegular.check,
                                  isLoading: isLoading,
                                  expanded: true,
                                  onPressed:
                                      isLoading ? null : _submitRegister,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 18),
                    Center(
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 4,
                        children: [
                          Text(
                            l10n.authHaveAccountPrompt,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: palette.mutedSepia,
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              if (context.canPop()) {
                                context.pop();
                              } else {
                                context.go(AppRoutes.login);
                              }
                            },
                            child: Text(
                              l10n.authLoginCta,
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: palette.espressoBrown,
                                decoration: TextDecoration.underline,
                                decorationColor: palette.honeyGold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RegisterErrorBanner extends StatelessWidget {
  const _RegisterErrorBanner({required this.message});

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
