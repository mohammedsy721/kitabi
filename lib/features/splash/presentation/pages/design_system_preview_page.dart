import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/locale_cubit.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/kitabi_widgets.dart';

/// Temporary Step 1 verification dashboard showcasing Kitabi's Warm Paper theme,
/// instant bilingual AR/EN RTL/LTR switching, typography, tactile animated
/// widgets, shimmer loaders, and Laravel-ready networking configuration.
class DesignSystemPreviewPage extends StatefulWidget {
  const DesignSystemPreviewPage({super.key});

  @override
  State<DesignSystemPreviewPage> createState() =>
      _DesignSystemPreviewPageState();
}

class _DesignSystemPreviewPageState extends State<DesignSystemPreviewPage> {
  final TextEditingController _emailController = TextEditingController();
  bool _isLoadingButton = false;
  bool _showFieldError = false;
  int _selectedBookTapCount = 0;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _simulateLoading() async {
    if (_isLoadingButton) return;
    setState(() => _isLoadingButton = true);
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    if (!mounted) return;
    setState(() => _isLoadingButton = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.kitabiColors;
    final l10n = context.l10n;
    final dioClient = context.read<DioClient?>();
    final localeState = context.watch<LocaleCubit>().state;

    final swatches = <({String label, Color color, Color textColor})>[
      (
        label: l10n.previewColorParchment,
        color: palette.parchmentCream,
        textColor: palette.deepInk,
      ),
      (
        label: l10n.previewColorIvory,
        color: palette.warmIvory,
        textColor: palette.deepInk,
      ),
      (
        label: l10n.previewColorBeige,
        color: palette.softBeige,
        textColor: palette.deepInk,
      ),
      (
        label: l10n.previewColorEspresso,
        color: palette.espressoBrown,
        textColor: palette.warmIvory,
      ),
      (
        label: l10n.previewColorGold,
        color: palette.honeyGold,
        textColor: palette.deepInk,
      ),
      (
        label: l10n.previewColorSuccess,
        color: palette.success,
        textColor: palette.warmIvory,
      ),
      (
        label: l10n.previewColorWarning,
        color: palette.warning,
        textColor: palette.warmIvory,
      ),
      (
        label: l10n.previewColorError,
        color: palette.error,
        textColor: palette.warmIvory,
      ),
      (
        label: l10n.previewColorInfo,
        color: palette.info,
        textColor: palette.warmIvory,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            const KitabiLogoMark(size: 36, showEmblemRing: true),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                l10n.appNameDual,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: const [
          Padding(
            padding: EdgeInsetsDirectional.only(end: 16),
            child: LanguageToggleButton(),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          StaggeredListItem(
            index: 0,
            child: KitabiCard(
              backgroundColor: palette.softBeige.withValues(alpha: 0.65),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        PhosphorIconsRegular.sparkle,
                        color: palette.honeyGold,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.previewTitle,
                          style: theme.textTheme.headlineMedium,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.previewSubtitle,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: palette.mutedSepia,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Typography Section
          _SectionHeading(
            icon: PhosphorIconsRegular.bookOpenText,
            title: l10n.previewSectionTypography,
          ),
          const SizedBox(height: 10),
          StaggeredListItem(
            index: 1,
            child: KitabiCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.previewBookTitleSample,
                    style: theme.textTheme.displaySmall,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.previewBookAuthorSample,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: palette.honeyGold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l10n.previewBookDescSample,
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: palette.softBeige,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      l10n.previewFontCaption,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: palette.espressoBrown,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Palette Swatches Section
          _SectionHeading(
            icon: PhosphorIconsRegular.compass,
            title: l10n.previewSectionPalette,
          ),
          const SizedBox(height: 10),
          StaggeredListItem(
            index: 2,
            child: KitabiCard(
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                children: swatches
                    .map(
                      (s) => Container(
                        width: 104,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: s.color,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: palette.parchmentBorder),
                        ),
                        child: Text(
                          s.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: s.textColor,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Tactile Animated Buttons
          _SectionHeading(
            icon: PhosphorIconsRegular.books,
            title: l10n.previewSectionButtons,
          ),
          const SizedBox(height: 10),
          StaggeredListItem(
            index: 3,
            child: KitabiCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  KitabiAnimatedButton(
                    label: l10n.previewBtnPrimary,
                    leadingIcon: PhosphorIconsRegular.bookOpen,
                    isLoading: _isLoadingButton,
                    expanded: true,
                    onPressed: _simulateLoading,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: KitabiAnimatedButton(
                          label: l10n.previewBtnSecondary,
                          variant: KitabiButtonVariant.secondary,
                          leadingIcon: PhosphorIconsRegular.bookmarkSimple,
                          onPressed: _simulateLoading,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: KitabiAnimatedButton(
                          label: l10n.previewBtnAccent,
                          variant: KitabiButtonVariant.accent,
                          leadingIcon: PhosphorIconsRegular.sparkle,
                          onPressed: _simulateLoading,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Animated Input & Error Shake
          _SectionHeading(
            icon: PhosphorIconsRegular.envelopeSimple,
            title: l10n.previewSectionInputs,
          ),
          const SizedBox(height: 10),
          StaggeredListItem(
            index: 4,
            child: KitabiCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  KitabiTextField(
                    controller: _emailController,
                    labelText: l10n.previewInputLabel,
                    hintText: l10n.previewInputHint,
                    prefixIcon: PhosphorIconsRegular.envelope,
                    keyboardType: TextInputType.emailAddress,
                    errorText:
                        _showFieldError ? l10n.previewInputErrorSample : null,
                  ),
                  const SizedBox(height: 12),
                  KitabiAnimatedButton(
                    label: _showFieldError
                        ? l10n.previewBtnClearError
                        : l10n.previewBtnTriggerError,
                    variant: KitabiButtonVariant.secondary,
                    leadingIcon: PhosphorIconsRegular.warningCircle,
                    enableShimmer: false,
                    onPressed: () {
                      setState(() => _showFieldError = !_showFieldError);
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Cards & Shimmer
          _SectionHeading(
            icon: PhosphorIconsRegular.bookmarkSimple,
            title: l10n.previewSectionCards,
          ),
          const SizedBox(height: 10),
          StaggeredListItem(
            index: 5,
            child: KitabiCard(
              onTap: () => setState(() => _selectedBookTapCount++),
              child: Row(
                children: [
                  Container(
                    width: 64,
                    height: 88,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          palette.espressoBrown,
                          palette.espressoLight,
                        ],
                      ),
                    ),
                    child: Icon(
                      PhosphorIconsRegular.bookOpenText,
                      color: palette.honeyGoldLight,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.previewBookTitleSample,
                          style: theme.textTheme.titleLarge,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.previewBookAuthorSample,
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: palette.successSoft,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                l10n.commonAvailable,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: palette.success,
                                ),
                              ),
                            ),
                            if (_selectedBookTapCount > 0) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: palette.honeyGoldSoft,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '$_selectedBookTapCount',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: palette.espressoDark,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          _SectionHeading(
            icon: PhosphorIconsRegular.sparkle,
            title: l10n.previewSectionShimmer,
          ),
          const SizedBox(height: 10),
          const StaggeredListItem(
            index: 6,
            child: KitabiShimmerBookCard(),
          ),
          const SizedBox(height: 20),

          // Networking & Config Status
          _SectionHeading(
            icon: PhosphorIconsRegular.database,
            title: l10n.previewSectionNetwork,
          ),
          const SizedBox(height: 10),
          StaggeredListItem(
            index: 7,
            child: KitabiCard(
              child: Column(
                children: [
                  _MetadataRow(
                    icon: PhosphorIconsRegular.database,
                    label: l10n.previewNetworkModeLabel,
                    value: AppConfig.useMockData
                        ? l10n.commonMockMode
                        : l10n.commonLiveApi,
                    valueColor:
                        AppConfig.useMockData ? palette.info : palette.success,
                  ),
                  const Divider(height: 20),
                  _MetadataRow(
                    icon: PhosphorIconsRegular.cloudCheck,
                    label: l10n.previewNetworkUrlLabel,
                    value: AppConfig.baseUrl,
                  ),
                  const Divider(height: 20),
                  _MetadataRow(
                    icon: PhosphorIconsRegular.globe,
                    label: l10n.previewNetworkLangLabel,
                    value: dioClient
                            ?.effectiveStaticHeaders['Accept-Language'] ??
                        localeState.languageCode,
                    valueColor: palette.espressoBrown,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.icon,
    required this.title,
  });

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);

    return Row(
      children: [
        Icon(icon, size: 18, color: palette.espressoBrown),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              color: palette.espressoBrown,
            ),
          ),
        ),
      ],
    );
  }
}

class _MetadataRow extends StatelessWidget {
  const _MetadataRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);

    return Row(
      children: [
        Icon(icon, size: 17, color: palette.mutedSepia),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodySmall,
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelMedium?.copyWith(
              color: valueColor ?? palette.deepInk,
            ),
          ),
        ),
      ],
    );
  }
}
