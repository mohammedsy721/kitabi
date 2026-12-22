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
import '../../data/models/user_model.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';
import '../widgets/auth_editorial_components.dart';

/// Calm, minimalist role-aware registration screen allowing new users to join
/// either as a **Customer (Borrower)** (full name, mobile, password, confirm
/// password) or as a **Library Owner** (library name, mobile, password,
/// confirm password, and optional library address).
///
/// Library Owners can pin their real map location anytime from Profile
/// settings.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _libraryAddressController =
      TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  UserRole _selectedRole = UserRole.borrower;

  bool get _isOwner => _selectedRole == UserRole.owner;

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
    _libraryAddressController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _selectRole(UserRole role) {
    if (_selectedRole == role) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _selectedRole = role;
    });
  }

  void _handleBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.login);
    }
  }

  Future<void> _submitRegister() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final l10n = context.l10n;
    final palette = context.kitabiColors;
    final messenger = ScaffoldMessenger.of(context);
    final isOwnerRole = _isOwner;
    final trimmedAddress = _libraryAddressController.text.trim();

    final succeeded = await context.read<AuthCubit>().register(
          name: _nameController.text.trim(),
          phone: _phoneController.text.trim(),
          password: _passwordController.text,
          role: _selectedRole,
          location: isOwnerRole && trimmedAddress.isNotEmpty
              ? trimmedAddress
              : null,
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
                Expanded(
                  child: Text(
                    isOwnerRole
                        ? l10n.authOwnerRegisterSuccess
                        : l10n.authRegisterSuccess,
                  ),
                ),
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
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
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
                            onTap: _handleBack,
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

                      const SizedBox(height: 18),

                      // Serene centered title & subtitle.
                      Text(
                        l10n.authRegisterTitle,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: palette.espressoBrown,
                          fontWeight: FontWeight.w700,
                        ),
                      )
                          .animate(delay: const Duration(milliseconds: 50))
                          .fadeIn(duration: const Duration(milliseconds: 360))
                          .slideY(begin: 0.05, end: 0),
                      const SizedBox(height: 6),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          child: Text(
                            _isOwner
                                ? l10n.authOwnerRegisterSubtitle
                                : l10n.authRegisterSubtitle,
                            key: ValueKey(_selectedRole),
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: palette.mutedSepia,
                              height: 1.55,
                            ),
                          ),
                        ),
                      )
                          .animate(delay: const Duration(milliseconds: 80))
                          .fadeIn(duration: const Duration(milliseconds: 360)),

                      const SizedBox(height: 22),

                      // Clean Cotton-Paper Registration Form Sheet.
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
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // Serene Sliding Segmented Role Selector.
                                  _CalmRoleSegmentedControl(
                                    selectedRole: _selectedRole,
                                    enabled: !isLoading,
                                    onChanged: _selectRole,
                                  ),
                                  const SizedBox(height: 22),

                                  if (errorMessage != null) ...[
                                    AuthErrorBanner(message: errorMessage),
                                    const SizedBox(height: 18),
                                  ],

                                  // Full Name (Borrower) or Library Name (Owner).
                                  KitabiTextField(
                                    controller: _nameController,
                                    labelText: _isOwner
                                        ? l10n.authLibraryNameLabel
                                        : l10n.authFullNameLabel,
                                    hintText: _isOwner
                                        ? l10n.authLibraryNameHint
                                        : l10n.authFullNameHint,
                                    errorText: authState is AuthError
                                        ? authState.fieldError('name')
                                        : null,
                                    prefixIcon: _isOwner
                                        ? PhosphorIconsRegular.storefront
                                        : PhosphorIconsRegular.user,
                                    textInputAction: TextInputAction.next,
                                    enabled: !isLoading,
                                    validator: (value) {
                                      if (value == null ||
                                          value.trim().isEmpty) {
                                        return _isOwner
                                            ? l10n.authErrorLibraryNameRequired
                                            : l10n.authErrorNameRequired;
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 15),

                                  // Mobile Number.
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
                                  const SizedBox(height: 15),

                                  // Password + Minimal Strength Hairline.
                                  KitabiTextField(
                                    controller: _passwordController,
                                    labelText: l10n.authPasswordLabel,
                                    hintText: l10n.authPasswordHint,
                                    errorText: authState is AuthError
                                        ? authState.fieldError('password')
                                        : null,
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
                                  AuthPasswordStrengthMeter(
                                    password: _passwordController.text,
                                  ),
                                  const SizedBox(height: 15),

                                  // Confirm Password + Quiet Match Hint.
                                  KitabiTextField(
                                    controller: _confirmPasswordController,
                                    labelText: l10n.authConfirmPasswordLabel,
                                    hintText: l10n.authConfirmPasswordHint,
                                    prefixIcon: PhosphorIconsRegular.lock,
                                    obscureText: true,
                                    textInputAction: _isOwner
                                        ? TextInputAction.next
                                        : TextInputAction.done,
                                    enabled: !isLoading,
                                    onFieldSubmitted: _isOwner
                                        ? null
                                        : (_) => _submitRegister(),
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
                                      padding: const EdgeInsets.only(
                                        top: 7,
                                        left: 4,
                                        right: 4,
                                      ),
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
                                            style: theme.textTheme.labelSmall
                                                ?.copyWith(
                                              color: palette.success,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),

                                  // Optional Library Address (Owner Only).
                                  AnimatedSize(
                                    duration: const Duration(milliseconds: 240),
                                    curve: Curves.easeOutCubic,
                                    alignment: Alignment.topCenter,
                                    child: _isOwner
                                        ? Padding(
                                            padding:
                                                const EdgeInsets.only(top: 15),
                                            child: KitabiTextField(
                                              controller:
                                                  _libraryAddressController,
                                              labelText: l10n
                                                  .authLibraryAddressOptionalLabel,
                                              hintText:
                                                  l10n.authLibraryAddressHint,
                                              errorText: authState is AuthError
                                                  ? authState
                                                      .fieldError('location')
                                                  : null,
                                              prefixIcon:
                                                  PhosphorIconsRegular.mapPin,
                                              textInputAction:
                                                  TextInputAction.done,
                                              enabled: !isLoading,
                                              onFieldSubmitted: (_) =>
                                                  _submitRegister(),
                                            ),
                                          )
                                        : const SizedBox.shrink(),
                                  ),

                                  const SizedBox(height: 24),
                                  KitabiAnimatedButton(
                                    label: l10n.authRegister,
                                    leadingIcon: PhosphorIconsRegular.check,
                                    isLoading: isLoading,
                                    enableShimmer: false,
                                    expanded: true,
                                    height: 52,
                                    onPressed:
                                        isLoading ? null : _submitRegister,
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),

                      const SizedBox(height: 24),

                      // Quiet Footer Switch to Login.
                      AuthCalmFooterPrompt(
                        prompt: l10n.authHaveAccountPrompt,
                        actionLabel: l10n.authLoginCta,
                        onTap: _handleBack,
                      )
                          .animate(delay: const Duration(milliseconds: 180))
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
  }
}

/// Serene warm-parchment segmented switch to choose between Customer (Borrower)
/// and Library Owner without visual clutter.
class _CalmRoleSegmentedControl extends StatelessWidget {
  const _CalmRoleSegmentedControl({
    required this.selectedRole,
    required this.enabled,
    required this.onChanged,
  });

  final UserRole selectedRole;
  final bool enabled;
  final ValueChanged<UserRole> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final l10n = context.l10n;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: palette.softBeige.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: palette.parchmentBorder.withValues(alpha: 0.85),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: _CalmRoleTab(
              key: const ValueKey('register-role-borrower'),
              label: l10n.authRoleCustomer,
              icon: PhosphorIconsRegular.bookOpen,
              activeIcon: PhosphorIconsFill.bookOpen,
              isSelected: selectedRole == UserRole.borrower,
              onTap: enabled ? () => onChanged(UserRole.borrower) : null,
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _CalmRoleTab(
              key: const ValueKey('register-role-owner'),
              label: l10n.authRoleLibraryOwner,
              icon: PhosphorIconsRegular.storefront,
              activeIcon: PhosphorIconsFill.storefront,
              isSelected: selectedRole == UserRole.owner,
              onTap: enabled ? () => onChanged(UserRole.owner) : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _CalmRoleTab extends StatelessWidget {
  const _CalmRoleTab({
    super.key,
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
        decoration: BoxDecoration(
          color: isSelected ? palette.warmIvory : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: isSelected
              ? Border.all(
                  color: palette.honeyGold.withValues(alpha: 0.45),
                  width: 1.0,
                )
              : null,
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: palette.espressoBrown.withValues(alpha: 0.08),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isSelected ? activeIcon : icon,
              size: 16,
              color: isSelected ? palette.honeyGold : palette.mutedSepia,
            ),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(
                  color:
                      isSelected ? palette.espressoBrown : palette.mutedSepia,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
