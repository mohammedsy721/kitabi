// نافذة تعديل بيانات الملف الشخصي

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/kitabi_widgets.dart';
import '../../../auth/data/models/user_model.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/cubit/auth_state.dart';
import '../../../books/presentation/cubit/books_cubit.dart';

class EditProfileSheet extends StatefulWidget {
  const EditProfileSheet({super.key, required this.user});

  final UserModel user;

  static Future<void> show(
    BuildContext context, {
    required UserModel user,
  }) async {
    final authCubit = context.read<AuthCubit>();
    BooksCubit? booksCubit;
    try {
      booksCubit = context.read<BooksCubit>();
    } catch (_) {
      booksCubit = null;
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider<AuthCubit>.value(
        value: authCubit,
        child: EditProfileSheet(user: user),
      ),
    );
    authCubit.restoreAuthenticatedIfNeeded();
    if (user.isOwner && booksCubit != null && !booksCubit.isClosed) {
      booksCubit.refreshCatalog();
    }
  }

  @override
  State<EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<EditProfileSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _locationController;
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user.name);
    _locationController = TextEditingController(
      text: widget.user.location ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _saveChanges() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _submitted = true);
    await context.read<AuthCubit>().updateProfile(
      name: _nameController.text.trim(),
      location: widget.user.isOwner
          ? _locationController.text.trim()
          : widget.user.location,
      paymentInfo: widget.user.paymentInfo,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return BlocConsumer<AuthCubit, AuthState>(
      listener: (context, state) {
        if (_submitted && state is Authenticated && mounted) {
          final messenger = ScaffoldMessenger.of(context);
          Navigator.of(context).pop();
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
                    Expanded(child: Text(l10n.profileUpdatedSuccess)),
                  ],
                ),
              ),
            );
        }
      },
      builder: (context, authState) {
        final isLoading = authState is AuthLoading;
        final errorMessage = authState is AuthError ? authState.message : null;

        return AnimatedPadding(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          padding: EdgeInsets.only(bottom: bottomInset),
          child:
              Container(
                    decoration: BoxDecoration(
                      color: palette.parchmentCream.withValues(alpha: 0.97),
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(24),
                      ),
                      border: Border(
                        top: BorderSide(
                          color: palette.parchmentBorder,
                          width: 1.2,
                        ),
                        left: BorderSide(
                          color: palette.parchmentBorder,
                          width: 1.2,
                        ),
                        right: BorderSide(
                          color: palette.parchmentBorder,
                          width: 1.2,
                        ),
                      ),
                      boxShadow: palette.cardShadows,
                    ),
                    child: SafeArea(
                      top: false,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Flexible(
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.fromLTRB(
                                  20,
                                  12,
                                  20,
                                  16,
                                ),
                                child: Form(
                                  key: _formKey,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Center(
                                        child: Container(
                                          width: 44,
                                          height: 4,
                                          decoration: BoxDecoration(
                                            color: palette.parchmentBorder,
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            l10n.profileEditSheetTitle,
                                            style: theme
                                                .textTheme
                                                .headlineMedium
                                                ?.copyWith(
                                                  color: palette.espressoBrown,
                                                ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            l10n.profileEditSheetSubtitle,
                                            style: theme.textTheme.bodySmall,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 18),
                                      if (errorMessage != null) ...[
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 10,
                                          ),
                                          decoration: BoxDecoration(
                                            color: palette.errorSoft,
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                            border: Border.all(
                                              color: palette.error.withValues(
                                                alpha: 0.45,
                                              ),
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              Icon(
                                                PhosphorIconsRegular
                                                    .warningCircle,
                                                size: 18,
                                                color: palette.error,
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  errorMessage,
                                                  style: theme
                                                      .textTheme
                                                      .bodySmall
                                                      ?.copyWith(
                                                        color: palette.error,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 14),
                                      ],
                                      KitabiTextField(
                                        key: const ValueKey(
                                          'edit-profile-name-field',
                                        ),
                                        controller: _nameController,
                                        labelText: widget.user.isOwner
                                            ? l10n.authLibraryNameLabel
                                            : l10n.authFullNameLabel,
                                        hintText: widget.user.isOwner
                                            ? l10n.authLibraryNameHint
                                            : l10n.authFullNameHint,
                                        prefixIcon: widget.user.isOwner
                                            ? PhosphorIconsRegular.storefront
                                            : PhosphorIconsRegular.user,
                                        textInputAction: widget.user.isOwner
                                            ? TextInputAction.next
                                            : TextInputAction.done,
                                        enabled: !isLoading,
                                        validator: (value) {
                                          if (value == null ||
                                              value.trim().isEmpty) {
                                            return widget.user.isOwner
                                                ? l10n.authErrorLibraryNameRequired
                                                : l10n.authErrorNameRequired;
                                          }
                                          return null;
                                        },
                                      ),
                                      if (widget.user.isOwner) ...[
                                        const SizedBox(height: 14),
                                        KitabiTextField(
                                          key: const ValueKey(
                                            'edit-profile-location-field',
                                          ),
                                          controller: _locationController,
                                          labelText: l10n
                                              .authLibraryAddressOptionalLabel,
                                          hintText: l10n.authLibraryAddressHint,
                                          prefixIcon:
                                              PhosphorIconsRegular.mapPin,
                                          textInputAction: TextInputAction.done,
                                          enabled: !isLoading,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.fromLTRB(
                                20,
                                12,
                                20,
                                16,
                              ),
                              decoration: BoxDecoration(
                                color: palette.parchmentCream.withValues(
                                  alpha: 0.98,
                                ),
                                border: Border(
                                  top: BorderSide(
                                    color: palette.parchmentBorder,
                                  ),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: KitabiAnimatedButton(
                                      label: l10n.commonCancel,
                                      variant: KitabiButtonVariant.secondary,
                                      enableShimmer: false,
                                      onPressed: isLoading
                                          ? null
                                          : () => Navigator.of(context).pop(),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    flex: 2,
                                    child: KitabiAnimatedButton(
                                      label: l10n.commonSave,
                                      leadingIcon: PhosphorIconsRegular.check,
                                      enableShimmer: false,
                                      isLoading: isLoading,
                                      onPressed: isLoading
                                          ? null
                                          : _saveChanges,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                  .animate()
                  .fadeIn(duration: const Duration(milliseconds: 220))
                  .slideY(
                    begin: 0.08,
                    end: 0,
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                  ),
        );
      },
    );
  }
}
