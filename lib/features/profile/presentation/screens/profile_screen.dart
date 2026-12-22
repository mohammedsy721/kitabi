import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/config/server_config_sheet.dart';
import '../../../../core/di/repository_registry.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/kitabi_widgets.dart';
import '../../../../core/widgets/library_map_widgets.dart';
import '../../../../core/widgets/sham_cash_widgets.dart';
import '../../../auth/data/models/user_model.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/cubit/auth_state.dart';
import '../../../books/presentation/cubit/books_cubit.dart';
import '../widgets/edit_profile_sheet.dart';

/// User profile & preferences screen featuring animated monogram header,
/// role badge, delivery & payment cards, live AR/EN toggle, and logout flow.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    this.shamCashImagePicker,
  });

  /// Optional image picker override for uploading the Owner's Sham Cash
  /// account image (defaults to device gallery via `image_picker`).
  final Future<String?> Function()? shamCashImagePicker;

  Future<void> _confirmLogout(BuildContext context) async {
    final authCubit = context.read<AuthCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => const _LogoutConfirmationDialog(),
    );

    if (confirmed == true && context.mounted) {
      await authCubit.logout();
    }
  }

  Future<void> _pickOwnerMapLocation(
    BuildContext context,
    UserModel user,
  ) async {
    final l10n = context.l10n;
    final palette = context.kitabiColors;
    final authCubit = context.read<AuthCubit>();
    final messenger = ScaffoldMessenger.of(context);

    final picked = await LibraryMapPickerSheet.show(
      context,
      initialLatitude: user.latitude,
      initialLongitude: user.longitude,
      initialSearchQuery: user.location,
    );
    if (picked == null || !context.mounted) return;

    final resolvedLocation =
        (user.location != null && user.location!.trim().isNotEmpty)
            ? user.location
            : picked.suggestedAddress;

    final succeeded = await authCubit.updateProfile(
      name: user.name,
      location: resolvedLocation,
      paymentInfo: user.paymentInfo,
      latitude: picked.latitude,
      longitude: picked.longitude,
    );

    if (succeeded && context.mounted) {
      _refreshBooksCatalogSafely(context);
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
  }

  Future<void> _clearOwnerMapLocation(
    BuildContext context,
    UserModel user,
  ) async {
    final l10n = context.l10n;
    final palette = context.kitabiColors;
    final authCubit = context.read<AuthCubit>();
    final messenger = ScaffoldMessenger.of(context);

    final succeeded = await authCubit.updateProfile(
      name: user.name,
      location: user.location,
      paymentInfo: user.paymentInfo,
      clearCoordinates: true,
    );

    if (succeeded && context.mounted) {
      _refreshBooksCatalogSafely(context);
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
  }

  void _refreshBooksCatalogSafely(BuildContext context) {
    try {
      context.read<BooksCubit>().refreshCatalog();
    } catch (_) {
      // ProfileScreen may be mounted in standalone auth tests without BooksCubit.
    }
  }

  Future<String?> _defaultPickShamCashImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 90,
      maxWidth: 1600,
    );
    return picked?.path;
  }

  Future<void> _pickOwnerShamCashImage(
    BuildContext context,
    UserModel user,
  ) async {
    final l10n = context.l10n;
    final palette = context.kitabiColors;
    final authCubit = context.read<AuthCubit>();
    final messenger = ScaffoldMessenger.of(context);

    String? pickedPath;
    try {
      final pickerFn = shamCashImagePicker ?? _defaultPickShamCashImage;
      pickedPath = await pickerFn();
    } catch (_) {
      if (!context.mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            backgroundColor: palette.error,
            content: Text(l10n.shamCashOwnerPickError),
          ),
        );
      return;
    }

    if (pickedPath == null || pickedPath.trim().isEmpty || !context.mounted) {
      return;
    }

    final succeeded = await authCubit.updateProfile(
      name: user.name,
      location: user.location,
      paymentInfo: user.paymentInfo,
      shamCashImageUrl: pickedPath.trim(),
    );

    if (succeeded && context.mounted) {
      _refreshBooksCatalogSafely(context);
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
  }

  Future<void> _clearOwnerShamCashImage(
    BuildContext context,
    UserModel user,
  ) async {
    final l10n = context.l10n;
    final palette = context.kitabiColors;
    final authCubit = context.read<AuthCubit>();
    final messenger = ScaffoldMessenger.of(context);

    final succeeded = await authCubit.updateProfile(
      name: user.name,
      location: user.location,
      paymentInfo: user.paymentInfo,
      clearShamCashImage: true,
    );

    if (succeeded && context.mounted) {
      _refreshBooksCatalogSafely(context);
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
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.kitabiColors;
    final l10n = context.l10n;

    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, state) {
        final user = context.read<AuthCubit>().currentUser;
        if (user == null) {
          return const SizedBox.shrink();
        }

        final isOwner = user.role == UserRole.owner;
        final isUpdating = state is AuthLoading;

        return SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 116),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.profileTitle,
                  style: theme.textTheme.displaySmall?.copyWith(
                    color: palette.espressoBrown,
                  ),
                ).animate().fadeIn(duration: const Duration(milliseconds: 300)),
                const SizedBox(height: 16),

                // Rich Warm Parchment Header Card
                KitabiCard(
                  padding: const EdgeInsets.all(20),
                  backgroundColor: palette.warmIvory,
                  child: Column(
                    children: [
                      Container(
                        width: 84,
                        height: 84,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              palette.honeyGoldSoft,
                              palette.softBeige,
                            ],
                          ),
                          border: Border.all(
                            color: palette.honeyGold,
                            width: 2.2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color:
                                  palette.honeyGold.withValues(alpha: 0.24),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: user.resolvedAvatarUrl != null
                            ? ClipOval(
                                child: CachedNetworkImage(
                                  imageUrl: user.resolvedAvatarUrl!,
                                  width: 80,
                                  height: 80,
                                  fit: BoxFit.cover,
                                  placeholder: (context, url) => Text(
                                    user.initials,
                                    style: theme.textTheme.headlineMedium
                                        ?.copyWith(
                                          color: palette.espressoBrown,
                                          fontWeight: FontWeight.w800,
                                        ),
                                  ),
                                  errorWidget: (context, url, error) => Text(
                                    user.initials,
                                    style: theme.textTheme.headlineMedium
                                        ?.copyWith(
                                          color: palette.espressoBrown,
                                          fontWeight: FontWeight.w800,
                                        ),
                                  ),
                                ),
                              )
                            : Text(
                                user.initials,
                                style: theme.textTheme.headlineMedium?.copyWith(
                                  color: palette.espressoBrown,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                      )
                          .animate()
                          .scale(
                            begin: const Offset(0.84, 0.84),
                            end: const Offset(1, 1),
                            duration: const Duration(milliseconds: 420),
                            curve: Curves.easeOutBack,
                          ),
                      const SizedBox(height: 14),
                      Text(
                        user.name,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: palette.deepInk,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Animated Role Badge
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 240),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: isOwner
                              ? palette.honeyGoldSoft
                              : palette.successSoft,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: isOwner
                                ? palette.honeyGold.withValues(alpha: 0.6)
                                : palette.success.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isOwner
                                  ? PhosphorIconsRegular.storefront
                                  : PhosphorIconsRegular.bookOpen,
                              size: 15,
                              color: isOwner
                                  ? palette.espressoDark
                                  : palette.success,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              isOwner ? l10n.roleOwner : l10n.roleBorrower,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: isOwner
                                    ? palette.espressoDark
                                    : palette.success,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ).animate().fadeIn(
                            delay: const Duration(milliseconds: 120),
                            duration: const Duration(milliseconds: 350),
                          ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            PhosphorIconsRegular.phone,
                            size: 15,
                            color: palette.mutedSepia,
                          ),
                          const SizedBox(width: 6),
                          Directionality(
                            textDirection: TextDirection.ltr,
                            child: Text(
                              user.phone,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: palette.mutedSepia,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Account & Delivery Info Section
                _ProfileSectionLabel(title: l10n.profileSectionDetails),
                const SizedBox(height: 10),
                StaggeredListItem(
                  index: 1,
                  child: KitabiCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _ProfileInfoTile(
                          icon: PhosphorIconsRegular.mapPin,
                          label: isOwner
                              ? l10n.authLibraryAddressOptionalLabel
                              : l10n.authLocationLabel,
                          value: (user.location != null &&
                                  user.location!.trim().isNotEmpty)
                              ? user.location!
                              : l10n.commonNotProvided,
                        ),
                        if (isOwner) ...[
                          const SizedBox(height: 12),
                          if (user.hasMapLocation) ...[
                            LibraryMapPreviewCard(
                              latitude: user.latitude!,
                              longitude: user.longitude!,
                              height: 148,
                              onTap: () => LibraryMapViewerSheet.show(
                                context,
                                libraryName: user.name,
                                libraryAddress: user.location,
                                latitude: user.latitude!,
                                longitude: user.longitude!,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    key: const ValueKey('profile-pick-map-btn'),
                                    onPressed: isUpdating
                                        ? null
                                        : () => _pickOwnerMapLocation(
                                              context,
                                              user,
                                            ),
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size(0, 42),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                      ),
                                    ),
                                    icon: const Icon(
                                      PhosphorIconsRegular.mapPin,
                                      size: 16,
                                    ),
                                    label: Text(
                                      l10n.mapChangeLocationCta,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                TextButton.icon(
                                  key: const ValueKey('profile-clear-map-btn'),
                                  onPressed: isUpdating
                                      ? null
                                      : () => _clearOwnerMapLocation(
                                            context,
                                            user,
                                          ),
                                  style: TextButton.styleFrom(
                                    foregroundColor: palette.error,
                                    minimumSize: const Size(0, 42),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                    ),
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
                            Material(
                              color: palette.parchmentCream.withValues(
                                alpha: 0.75,
                              ),
                              borderRadius: BorderRadius.circular(14),
                              child: InkWell(
                                key: const ValueKey('profile-pick-map-btn'),
                                onTap: isUpdating
                                    ? null
                                    : () => _pickOwnerMapLocation(
                                          context,
                                          user,
                                        ),
                                borderRadius: BorderRadius.circular(14),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: palette.parchmentBorder,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 36,
                                        height: 36,
                                        decoration: BoxDecoration(
                                          color: palette.honeyGoldSoft,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Icon(
                                          PhosphorIconsRegular.mapPinArea,
                                          size: 18,
                                          color: palette.espressoBrown,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              l10n.mapPickLocationTitle,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: theme.textTheme.labelLarge
                                                  ?.copyWith(
                                                color: palette.espressoBrown,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              l10n.mapPickLocationSubtitle,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: theme.textTheme.bodySmall
                                                  ?.copyWith(
                                                color: palette.mutedSepia,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Icon(
                                        Directionality.of(context) ==
                                                TextDirection.rtl
                                            ? PhosphorIconsRegular.caretLeft
                                            : PhosphorIconsRegular.caretRight,
                                        size: 16,
                                        color: palette.mutedSepia,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                        ],
                        const Divider(height: 22),
                        if (isOwner) ...[
                          Text(
                            l10n.shamCashOwnerSectionTitle,
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: palette.espressoBrown,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 10),
                          ShamCashOwnerUploadSection(
                            imagePath: user.resolvedShamCashImageUrl,
                            isBusy: isUpdating,
                            pickButtonKey: const ValueKey(
                              'profile-pick-shamcash-btn',
                            ),
                            removeButtonKey: const ValueKey(
                              'profile-clear-shamcash-btn',
                            ),
                            onPickImage: () =>
                                _pickOwnerShamCashImage(context, user),
                            onRemoveImage: () =>
                                _clearOwnerShamCashImage(context, user),
                          ),
                        ] else
                          _ProfileInfoTile(
                            icon: PhosphorIconsRegular.creditCard,
                            label: l10n.authPaymentLabel,
                            value: (user.paymentInfo != null &&
                                    user.paymentInfo!.trim().isNotEmpty)
                                ? user.paymentInfo!
                                : l10n.paymentMethodCodTitle,
                          ),
                        const SizedBox(height: 16),
                        KitabiAnimatedButton(
                          label: l10n.profileEditBtn,
                          variant: KitabiButtonVariant.accent,
                          leadingIcon: PhosphorIconsRegular.pencilSimple,
                          expanded: true,
                          isLoading: isUpdating,
                          onPressed: isUpdating
                              ? null
                              : () => EditProfileSheet.show(
                                    context,
                                    user: user,
                                    shamCashImagePicker: shamCashImagePicker,
                                  ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                // Preferences Section
                _ProfileSectionLabel(title: l10n.profileSectionPreferences),
                const SizedBox(height: 10),
                StaggeredListItem(
                  index: 2,
                  child: KitabiCard(
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: palette.softBeige,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                PhosphorIconsRegular.translate,
                                size: 20,
                                color: palette.espressoBrown,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.profileLanguageLabel,
                                    style: theme.textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    l10n.profileLanguageDesc,
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            const LanguageToggleButton(),
                          ],
                        ),
                        const Divider(height: 22),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: palette.softBeige,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                PhosphorIconsRegular.identificationCard,
                                size: 20,
                                color: palette.espressoBrown,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${l10n.appNameDual} • ${l10n.appVersionLabel} ${AppConfig.appVersion}',
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      color: palette.deepInk,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Builder(
                                    builder: (context) {
                                      final registry = context
                                          .read<RepositoryRegistry?>();
                                      Widget buildModeText(bool isMock) => Text(
                                        '${l10n.profileDataModeLabel}: ${isMock ? l10n.commonMockMode : l10n.commonLiveApi}',
                                        style: theme.textTheme.bodySmall,
                                      );
                                      if (registry == null) {
                                        return buildModeText(
                                          AppConfig.activeUseMockData,
                                        );
                                      }
                                      return ListenableBuilder(
                                        listenable: registry.changes,
                                        builder: (context, child) =>
                                            buildModeText(registry.useMockData),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              key: const ValueKey(
                                'profile-server-settings-btn',
                              ),
                              tooltip: l10n.serverConfigTitle,
                              onPressed: () => showServerConfigSheet(context),
                              icon: Icon(
                                PhosphorIconsRegular.slidersHorizontal,
                                size: 19,
                                color: palette.espressoBrown,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 22),

                if (!isOwner) ...[
                  StaggeredListItem(
                    index: 3,
                    child: KitabiCard(
                      key: const ValueKey('profile-my-reports-card'),
                      onTap: () => context.push(AppRoutes.reports),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: palette.honeyGoldSoft,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              PhosphorIconsRegular.chartBar,
                              size: 20,
                              color: palette.espressoDark,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.reportsProfileCardTitle,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    color: palette.espressoBrown,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  l10n.reportsProfileCardSubtitle,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: palette.mutedSepia,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            Directionality.of(context) == TextDirection.rtl
                                ? PhosphorIconsRegular.caretLeft
                                : PhosphorIconsRegular.caretRight,
                            size: 18,
                            color: palette.mutedSepia,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                ],

                // Prominent Logout Button
                StaggeredListItem(
                  index: isOwner ? 3 : 4,
                  child: Material(
                    color: palette.errorSoft,
                    borderRadius:
                        BorderRadius.circular(KitabiTheme.controlRadius),
                    child: InkWell(
                      onTap: isUpdating ? null : () => _confirmLogout(context),
                      borderRadius:
                          BorderRadius.circular(KitabiTheme.controlRadius),
                      child: Container(
                        height: 52,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        decoration: BoxDecoration(
                          borderRadius:
                              BorderRadius.circular(KitabiTheme.controlRadius),
                          border: Border.all(
                            color: palette.error.withValues(alpha: 0.45),
                            width: 1.2,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              PhosphorIconsRegular.signOut,
                              size: 20,
                              color: palette.error,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              l10n.profileLogoutBtn,
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: palette.error,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ProfileSectionLabel extends StatelessWidget {
  const _ProfileSectionLabel({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.kitabiColors;
    return Text(
      title,
      style: theme.textTheme.titleMedium?.copyWith(
        color: palette.espressoBrown,
      ),
    );
  }
}

class _ProfileInfoTile extends StatelessWidget {
  const _ProfileInfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: palette.softBeige,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 19, color: palette.espressoBrown),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: theme.textTheme.bodySmall),
              const SizedBox(height: 3),
              Text(
                value,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: palette.deepInk,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LogoutConfirmationDialog extends StatelessWidget {
  const _LogoutConfirmationDialog();

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;

    return Dialog(
      backgroundColor: palette.warmIvory,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(KitabiTheme.cardRadius),
        side: BorderSide(color: palette.parchmentBorder, width: 1.2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: palette.errorSoft,
                shape: BoxShape.circle,
                border: Border.all(
                  color: palette.error.withValues(alpha: 0.35),
                ),
              ),
              alignment: Alignment.center,
              child: Icon(
                PhosphorIconsRegular.signOut,
                size: 26,
                color: palette.error,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              l10n.profileLogoutConfirmTitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(
                color: palette.espressoBrown,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.profileLogoutConfirmBody,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: palette.mutedSepia,
              ),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: KitabiAnimatedButton(
                    label: l10n.commonCancel,
                    variant: KitabiButtonVariant.secondary,
                    enableShimmer: false,
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: palette.error,
                      foregroundColor: palette.warmIvory,
                    ),
                    onPressed: () => Navigator.of(context).pop(true),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        l10n.profileLogoutConfirmAction,
                        maxLines: 1,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    )
        .animate()
        .fadeIn(duration: const Duration(milliseconds: 200))
        .scale(
          begin: const Offset(0.92, 0.92),
          end: const Offset(1, 1),
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutBack,
        );
  }
}
