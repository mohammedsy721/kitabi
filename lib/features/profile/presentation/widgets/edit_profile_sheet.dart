import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/kitabi_widgets.dart';
import '../../../../core/widgets/library_map_widgets.dart';
import '../../../../core/widgets/sham_cash_widgets.dart';
import '../../../auth/data/models/user_model.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/cubit/auth_state.dart';
import '../../../books/presentation/cubit/books_cubit.dart';
import '../../../orders/data/models/order_enums.dart';

/// Warm parchment modal bottom sheet allowing users to edit their display name,
/// delivery/library address, and preferred payment method or Sham Cash account.
class EditProfileSheet extends StatefulWidget {
  const EditProfileSheet({
    super.key,
    required this.user,
    this.shamCashImagePicker,
  });

  final UserModel user;
  final Future<String?> Function()? shamCashImagePicker;

  static Future<void> show(
    BuildContext context, {
    required UserModel user,
    Future<String?> Function()? shamCashImagePicker,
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
        child: EditProfileSheet(
          user: user,
          shamCashImagePicker: shamCashImagePicker,
        ),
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
  PickedMapLocation? _pickedMapLocation;
  bool _clearedMapLocation = false;
  String? _shamCashImagePath;
  bool _clearedShamCashImage = false;
  bool _isPickingShamCash = false;
  late OrderPaymentMethod _preferredBorrowerPayment;
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user.name);
    _locationController = TextEditingController(
      text: widget.user.location ?? '',
    );
    _preferredBorrowerPayment = OrderPaymentMethod.fromValue(
      null,
      fallbackPaymentInfo: widget.user.paymentInfo,
    );
    _shamCashImagePath = widget.user.resolvedShamCashImageUrl;
    if (widget.user.hasMapLocation) {
      _pickedMapLocation = PickedMapLocation(
        latitude: widget.user.latitude!,
        longitude: widget.user.longitude!,
      );
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _openMapPicker() async {
    FocusScope.of(context).unfocus();
    final picked = await LibraryMapPickerSheet.show(
      context,
      initialLatitude: _pickedMapLocation?.latitude,
      initialLongitude: _pickedMapLocation?.longitude,
      initialSearchQuery: _locationController.text.trim(),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _pickedMapLocation = picked;
      _clearedMapLocation = false;
      if (_locationController.text.trim().isEmpty &&
          picked.suggestedAddress != null &&
          picked.suggestedAddress!.trim().isNotEmpty) {
        _locationController.text = picked.suggestedAddress!.trim();
      }
    });
  }

  void _clearMapLocation() {
    setState(() {
      _pickedMapLocation = null;
      _clearedMapLocation = true;
    });
  }

  Future<String?> _defaultPickShamCash() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 90,
      maxWidth: 1600,
    );
    return picked?.path;
  }

  Future<void> _pickShamCashImage() async {
    if (_isPickingShamCash) return;
    FocusScope.of(context).unfocus();
    setState(() => _isPickingShamCash = true);
    try {
      final pickerFn = widget.shamCashImagePicker ?? _defaultPickShamCash;
      final pickedPath = await pickerFn();
      if (!mounted) return;
      if (pickedPath != null && pickedPath.trim().isNotEmpty) {
        setState(() {
          _shamCashImagePath = pickedPath.trim();
          _clearedShamCashImage = false;
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isPickingShamCash = false);
      }
    }
  }

  void _clearShamCashImage() {
    setState(() {
      _shamCashImagePath = null;
      _clearedShamCashImage = true;
    });
  }

  Future<void> _saveChanges() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final l10n = context.l10n;
    final resolvedPaymentInfo = widget.user.isOwner
        ? widget.user.paymentInfo
        : _preferredBorrowerPayment.localizedLabel(l10n);

    setState(() => _submitted = true);
    await context.read<AuthCubit>().updateProfile(
          name: _nameController.text.trim(),
          location: _locationController.text.trim(),
          paymentInfo: resolvedPaymentInfo,
          latitude: _pickedMapLocation?.latitude,
          longitude: _pickedMapLocation?.longitude,
          clearCoordinates: _clearedMapLocation && _pickedMapLocation == null,
          shamCashImageUrl: _shamCashImagePath,
          clearShamCashImage:
              _clearedShamCashImage && _shamCashImagePath == null,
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
          child: Container(
            decoration: BoxDecoration(
              color: palette.parchmentCream.withValues(alpha: 0.97),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
              border: Border(
                top: BorderSide(color: palette.parchmentBorder, width: 1.2),
                left: BorderSide(color: palette.parchmentBorder, width: 1.2),
                right: BorderSide(color: palette.parchmentBorder, width: 1.2),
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
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                      // Sheet drag handle
                      Center(
                        child: Container(
                          width: 44,
                          height: 4,
                          decoration: BoxDecoration(
                            color: palette.parchmentBorder,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.profileEditSheetTitle,
                            style: theme.textTheme.headlineMedium?.copyWith(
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
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: palette.error.withValues(alpha: 0.45),
                            ),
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
                                  errorMessage,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: palette.error,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      KitabiTextField(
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
                        textInputAction: TextInputAction.next,
                        enabled: !isLoading,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return widget.user.isOwner
                                ? l10n.authErrorLibraryNameRequired
                                : l10n.authErrorNameRequired;
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      KitabiTextField(
                        controller: _locationController,
                        labelText: widget.user.isOwner
                            ? l10n.authLibraryAddressOptionalLabel
                            : l10n.authLocationLabel,
                        hintText: widget.user.isOwner
                            ? l10n.authLibraryAddressHint
                            : l10n.authLocationHint,
                        prefixIcon: PhosphorIconsRegular.mapPin,
                        textInputAction: TextInputAction.next,
                        enabled: !isLoading,
                      ),
                      if (widget.user.isOwner) ...[
                        const SizedBox(height: 14),
                        if (_pickedMapLocation != null) ...[
                          LibraryMapPreviewCard(
                            latitude: _pickedMapLocation!.latitude,
                            longitude: _pickedMapLocation!.longitude,
                            height: 132,
                            onTap: isLoading ? null : _openMapPicker,
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: isLoading ? null : _openMapPicker,
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(0, 42),
                                  ),
                                  icon: const Icon(
                                    PhosphorIconsRegular.mapPin,
                                    size: 16,
                                  ),
                                  label: Text(l10n.mapChangeLocationCta),
                                ),
                              ),
                              const SizedBox(width: 8),
                              TextButton.icon(
                                onPressed:
                                    isLoading ? null : _clearMapLocation,
                                style: TextButton.styleFrom(
                                  foregroundColor: palette.error,
                                ),
                                icon: const Icon(
                                  PhosphorIconsRegular.trash,
                                  size: 16,
                                ),
                                label: Text(l10n.mapRemoveLocationCta),
                              ),
                            ],
                          ),
                        ] else
                          OutlinedButton.icon(
                            onPressed: isLoading ? null : _openMapPicker,
                            icon: const Icon(
                              PhosphorIconsRegular.mapPinArea,
                              size: 18,
                            ),
                            label: Text(l10n.mapPickLocationCta),
                          ),
                      ],
                      const SizedBox(height: 14),
                      if (widget.user.isOwner) ...[
                        Text(
                          l10n.shamCashOwnerSectionTitle,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: palette.espressoBrown,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ShamCashOwnerUploadSection(
                          imagePath: _shamCashImagePath,
                          isBusy: isLoading || _isPickingShamCash,
                          pickButtonKey: const ValueKey(
                            'edit-profile-pick-shamcash-btn',
                          ),
                          removeButtonKey: const ValueKey(
                            'edit-profile-clear-shamcash-btn',
                          ),
                          onPickImage: _pickShamCashImage,
                          onRemoveImage: _clearShamCashImage,
                        ),
                      ] else
                        PaymentMethodSelectorSection(
                          selectedMethod: _preferredBorrowerPayment,
                          onMethodChanged: (method) => setState(
                            () => _preferredBorrowerPayment = method,
                          ),
                          enabled: !isLoading,
                          requireTransactionRef: false,
                          showShamCashDetails: false,
                          keyPrefix: 'profile',
                        ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                      decoration: BoxDecoration(
                        color: palette.parchmentCream.withValues(alpha: 0.98),
                        border: Border(
                          top: BorderSide(color: palette.parchmentBorder),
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
                              onPressed: isLoading ? null : _saveChanges,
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
