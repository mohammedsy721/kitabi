import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../features/auth/presentation/cubit/auth_cubit.dart';
import '../di/repository_registry.dart';
import '../localization/app_localizations.dart';
import '../routing/app_router.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/kitabi_widgets.dart';
import 'app_config.dart';

/// Opens the runtime Demo Mode vs. Live Laravel API configuration bottom sheet.
Future<void> showServerConfigSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _ServerConfigSheet(),
  );
}

class _ServerConfigSheet extends StatefulWidget {
  const _ServerConfigSheet();

  @override
  State<_ServerConfigSheet> createState() => _ServerConfigSheetState();
}

class _ServerConfigSheetState extends State<_ServerConfigSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _urlController;

  late bool _useMockData;
  bool _isTesting = false;
  bool _isSaving = false;
  ServerHealthResult? _healthResult;

  @override
  void initState() {
    super.initState();
    final registry = context.read<RepositoryRegistry?>();
    _useMockData = registry?.useMockData ?? AppConfig.activeUseMockData;
    _urlController = TextEditingController(
      text: registry?.baseUrl ?? AppConfig.activeBaseUrl,
    );
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  void _applyPreset(String url) {
    setState(() {
      _urlController.text = url;
      _useMockData = false;
      _healthResult = null;
    });
  }

  Future<void> _testConnection() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final registry = context.read<RepositoryRegistry?>();
    if (registry == null) return;

    setState(() {
      _isTesting = true;
      _healthResult = null;
    });

    final result = await registry.testConnection(
      overrideBaseUrl: _urlController.text,
    );

    if (!mounted) return;
    setState(() {
      _isTesting = false;
      _healthResult = result;
    });
  }

  Future<void> _saveAndApply() async {
    FocusScope.of(context).unfocus();
    if (!_useMockData && !(_formKey.currentState?.validate() ?? false)) return;

    final registry = context.read<RepositoryRegistry?>();
    final authCubit = context.read<AuthCubit>();
    final l10n = context.l10n;
    final palette = context.kitabiColors;
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);

    setState(() => _isSaving = true);

    var modeOrServerChanged = false;
    if (registry != null) {
      modeOrServerChanged = await registry.updateServerConfig(
        useMockData: _useMockData,
        baseUrl: _urlController.text,
      );
    }

    if (modeOrServerChanged) {
      await authCubit.resetSession();
    }

    if (!mounted) return;
    Navigator.of(context).pop();

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: palette.espressoBrown,
          content: Row(
            children: [
              Icon(
                PhosphorIconsRegular.checkCircle,
                size: 18,
                color: palette.honeyGoldLight,
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(l10n.serverAppliedToast)),
            ],
          ),
        ),
      );

    if (modeOrServerChanged) {
      router.go(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Container(
      decoration: BoxDecoration(
        color: palette.parchmentCream,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(color: palette.parchmentBorder),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: palette.parchmentBorder,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: palette.honeyGoldSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        PhosphorIconsRegular.hardDrives,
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
                            l10n.serverConfigTitle,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: palette.deepInk,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.serverConfigSubtitle,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: palette.mutedSepia,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Demo Mode vs Live Laravel API switch card
                KitabiCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _useMockData
                                  ? l10n.serverModeDemoTitle
                                  : l10n.serverModeLiveTitle,
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: palette.espressoBrown,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              _useMockData
                                  ? l10n.serverModeDemoSubtitle
                                  : l10n.serverModeLiveSubtitle,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: palette.mutedSepia,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Switch.adaptive(
                        key: const ValueKey('server-mode-switch'),
                        value: !_useMockData,
                        activeThumbColor: palette.warmIvory,
                        activeTrackColor: palette.espressoBrown,
                        onChanged: (isLive) {
                          setState(() {
                            _useMockData = !isLive;
                            _healthResult = null;
                          });
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Editable Base URL field
                KitabiTextField(
                  key: const ValueKey('server-url-field'),
                  controller: _urlController,
                  labelText: l10n.serverUrlLabel,
                  hintText: l10n.serverUrlHint,
                  prefixIcon: PhosphorIconsRegular.link,
                  keyboardType: TextInputType.url,
                  textDirection: TextDirection.ltr,
                  textInputAction: TextInputAction.done,
                  onChanged: (_) {
                    if (_healthResult != null) {
                      setState(() => _healthResult = null);
                    }
                  },
                  validator: (value) {
                    final trimmed = value?.trim() ?? '';
                    if (_useMockData && trimmed.isEmpty) return null;
                    final uri = Uri.tryParse(trimmed);
                    final valid =
                        uri != null &&
                        uri.hasScheme &&
                        (uri.scheme == 'http' || uri.scheme == 'https') &&
                        uri.host.isNotEmpty;
                    return valid ? null : l10n.serverUrlInvalid;
                  },
                ),
                const SizedBox(height: 12),

                // Quick URL Presets
                Text(
                  l10n.serverPresetsLabel,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: palette.mutedSepia,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _PresetChip(
                      key: const ValueKey('server-preset-emulator'),
                      label: l10n.serverPresetEmulator,
                      url: AppConfig.androidEmulatorBaseUrl,
                      selected:
                          _urlController.text.trim() ==
                          AppConfig.androidEmulatorBaseUrl,
                      onTap: () =>
                          _applyPreset(AppConfig.androidEmulatorBaseUrl),
                    ),
                    _PresetChip(
                      key: const ValueKey('server-preset-localhost'),
                      label: l10n.serverPresetLocalhost,
                      url: AppConfig.localhostBaseUrl,
                      selected:
                          _urlController.text.trim() ==
                          AppConfig.localhostBaseUrl,
                      onTap: () => _applyPreset(AppConfig.localhostBaseUrl),
                    ),
                    _PresetChip(
                      key: const ValueKey('server-preset-lan'),
                      label: l10n.serverPresetLan,
                      url: AppConfig.sampleLanBaseUrl,
                      selected:
                          _urlController.text.trim() ==
                          AppConfig.sampleLanBaseUrl,
                      onTap: () => _applyPreset(AppConfig.sampleLanBaseUrl),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Animated Test Connection button + status pill
                Row(
                  children: [
                    Expanded(
                      child: KitabiAnimatedButton(
                        key: const ValueKey('server-test-connection-btn'),
                        label: _isTesting
                            ? l10n.serverTesting
                            : l10n.serverTestConnection,
                        variant: KitabiButtonVariant.secondary,
                        enableShimmer: false,
                        isLoading: _isTesting,
                        leadingIcon: PhosphorIconsRegular.pulse,
                        onPressed: _isTesting ? null : _testConnection,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: KitabiAnimatedButton(
                        key: const ValueKey('server-save-apply-btn'),
                        label: l10n.serverSaveApply,
                        isLoading: _isSaving,
                        leadingIcon: PhosphorIconsRegular.check,
                        onPressed: _isSaving ? null : _saveAndApply,
                      ),
                    ),
                  ],
                ),

                if (_healthResult != null) ...[
                  const SizedBox(height: 12),
                  _HealthStatusBanner(result: _healthResult!),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({
    super.key,
    required this.label,
    required this.url,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String url;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);

    return Material(
      color: selected ? palette.espressoBrown : palette.warmIvory,
      borderRadius: BorderRadius.circular(KitabiTheme.controlRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(KitabiTheme.controlRadius),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(KitabiTheme.controlRadius),
            border: Border.all(
              color: selected
                  ? palette.espressoBrown
                  : palette.parchmentBorder,
            ),
          ),
          child: Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: selected ? palette.warmIvory : palette.espressoBrown,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _HealthStatusBanner extends StatelessWidget {
  const _HealthStatusBanner({required this.result});

  final ServerHealthResult result;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;

    final isOk = result.isConnected;
    final bg = isOk ? palette.successSoft : palette.errorSoft;
    final fg = isOk ? palette.success : palette.error;

    return Container(
      key: const ValueKey('server-health-status'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: fg.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isOk
                ? PhosphorIconsRegular.checkCircle
                : PhosphorIconsRegular.warningCircle,
            size: 18,
            color: fg,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isOk
                      ? l10n.serverConnectedLabel(
                          result.latencyMs,
                          result.endpoint,
                        )
                      : l10n.serverUnreachableLabel,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (!isOk) ...[
                  const SizedBox(height: 2),
                  Text(
                    result.errorMessage != null
                        ? '${l10n.serverUnreachableHint} (${result.errorMessage})'
                        : l10n.serverUnreachableHint,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: palette.deepInk,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
