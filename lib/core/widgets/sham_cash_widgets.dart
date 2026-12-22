import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../features/orders/data/models/order_enums.dart';
import '../config/app_config.dart';
import '../localization/app_localizations.dart';
import '../theme/app_colors.dart';
import 'kitabi_shimmer.dart';
import 'kitabi_text_field.dart';

/// Displays a Library Owner's Sham Cash account / QR image cleanly from either
/// a local picked file or a remote server URL, with tap-to-enlarge support.
class ShamCashImageView extends StatelessWidget {
  const ShamCashImageView({
    super.key,
    required this.imagePath,
    this.height = 176,
    this.borderRadius = 14,
    this.enableZoomOnTap = true,
    this.viewerTitle,
  });

  final String imagePath;
  final double height;
  final double borderRadius;
  final bool enableZoomOnTap;
  final String? viewerTitle;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final resolved = AppConfig.resolveMediaUrl(imagePath) ?? imagePath.trim();
    final isLocalFile = !kIsWeb && AppConfig.isLocalFilePath(resolved);

    Widget buildImage() {
      if (isLocalFile) {
        return Image.file(
          File(AppConfig.toLocalFilePath(resolved)),
          fit: BoxFit.contain,
          width: double.infinity,
          height: height,
          errorBuilder: (_, _, _) => _ShamCashFallbackGraphic(height: height),
        );
      }
      return CachedNetworkImage(
        imageUrl: resolved,
        fit: BoxFit.contain,
        width: double.infinity,
        height: height,
        placeholder: (_, _) => KitabiShimmer.box(
          width: double.infinity,
          height: height,
          borderRadius: borderRadius,
        ),
        errorWidget: (_, _, _) => _ShamCashFallbackGraphic(height: height),
      );
    }

    final framed = Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: palette.warmIvory,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: palette.parchmentBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: buildImage(),
    );

    if (!enableZoomOnTap) {
      return framed;
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => ShamCashImageViewerDialog.show(
          context,
          imagePath: resolved,
          title: viewerTitle ?? context.l10n.shamCashCustomerCardTitle,
        ),
        borderRadius: BorderRadius.circular(borderRadius),
        child: framed,
      ),
    );
  }
}

class _ShamCashFallbackGraphic extends StatelessWidget {
  const _ShamCashFallbackGraphic({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    return Container(
      height: height,
      width: double.infinity,
      color: palette.softBeige.withValues(alpha: 0.65),
      alignment: Alignment.center,
      child: Icon(
        PhosphorIconsRegular.qrCode,
        size: 46,
        color: palette.espressoBrown.withValues(alpha: 0.7),
      ),
    );
  }
}

/// Interactive zoom dialog allowing customers or owners to inspect the Sham Cash
/// QR/account image in full clarity.
class ShamCashImageViewerDialog extends StatelessWidget {
  const ShamCashImageViewerDialog({
    super.key,
    required this.imagePath,
    required this.title,
  });

  final String imagePath;
  final String title;

  static Future<void> show(
    BuildContext context, {
    required String imagePath,
    required String title,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => ShamCashImageViewerDialog(
        imagePath: imagePath,
        title: title,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;

    return Dialog(
      backgroundColor: palette.warmIvory,
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 28),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: palette.parchmentBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  PhosphorIconsRegular.qrCode,
                  size: 18,
                  color: palette.espressoBrown,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: palette.deepInk,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  tooltip: l10n.commonClose,
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    PhosphorIconsRegular.x,
                    size: 18,
                    color: palette.mutedSepia,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: InteractiveViewer(
                minScale: 1.0,
                maxScale: 4.0,
                child: ShamCashImageView(
                  imagePath: imagePath,
                  height: 320,
                  borderRadius: 14,
                  enableZoomOnTap: false,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Library Owner control for uploading, previewing, changing, or removing their
/// Sham Cash account image from device files.
class ShamCashOwnerUploadSection extends StatelessWidget {
  const ShamCashOwnerUploadSection({
    super.key,
    required this.imagePath,
    required this.isBusy,
    required this.onPickImage,
    required this.onRemoveImage,
    this.pickButtonKey,
    this.removeButtonKey,
  });

  final String? imagePath;
  final bool isBusy;
  final VoidCallback onPickImage;
  final VoidCallback onRemoveImage;
  final Key? pickButtonKey;
  final Key? removeButtonKey;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final hasImage = imagePath != null && imagePath!.trim().isNotEmpty;

    if (!hasImage) {
      return Material(
        color: palette.parchmentCream.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          key: pickButtonKey,
          onTap: isBusy ? null : onPickImage,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: palette.parchmentBorder),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: palette.honeyGoldSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    PhosphorIconsRegular.qrCode,
                    size: 19,
                    color: palette.espressoBrown,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.shamCashOwnerUploadTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: palette.espressoBrown,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.shamCashOwnerUploadSubtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.mutedSepia,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  PhosphorIconsRegular.uploadSimple,
                  size: 17,
                  color: palette.espressoBrown,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.softBeige.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.parchmentBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: palette.successSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        PhosphorIconsRegular.checkCircle,
                        size: 13,
                        color: palette.success,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          l10n.shamCashOwnerReadyBadge,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: palette.success,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ShamCashImageView(
            imagePath: imagePath!,
            height: 150,
            viewerTitle: l10n.shamCashOwnerSectionTitle,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: pickButtonKey,
                  onPressed: isBusy ? null : onPickImage,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  icon: const Icon(
                    PhosphorIconsRegular.arrowsClockwise,
                    size: 15,
                  ),
                  label: Text(
                    l10n.shamCashOwnerChangeBtn,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TextButton.icon(
                key: removeButtonKey,
                onPressed: isBusy ? null : onRemoveImage,
                style: TextButton.styleFrom(
                  foregroundColor: palette.error,
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                icon: const Icon(PhosphorIconsRegular.trash, size: 15),
                label: Text(l10n.shamCashOwnerRemoveBtn),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Customer-facing two-option payment selector (`Cash on Delivery` vs
/// `Electronic Payment (Sham Cash)`). When Electronic Payment is selected,
/// reveals the Library Owner's Sham Cash account image (if uploaded) and the
/// operation/transaction reference number field to confirm payment.
class PaymentMethodSelectorSection extends StatelessWidget {
  const PaymentMethodSelectorSection({
    super.key,
    required this.selectedMethod,
    required this.onMethodChanged,
    this.ownerShamCashImageUrl,
    this.libraryName,
    this.transactionRefController,
    this.onTransactionRefChanged,
    this.requireTransactionRef = true,
    this.showShamCashDetails = true,
    this.enabled = true,
    this.keyPrefix = 'payment',
    this.showHeader = true,
  });

  final OrderPaymentMethod selectedMethod;
  final ValueChanged<OrderPaymentMethod> onMethodChanged;
  final String? ownerShamCashImageUrl;
  final String? libraryName;
  final TextEditingController? transactionRefController;
  final ValueChanged<String>? onTransactionRefChanged;
  final bool requireTransactionRef;
  final bool showShamCashDetails;
  final bool enabled;
  final String keyPrefix;
  final bool showHeader;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final hasOwnerImage =
        ownerShamCashImageUrl != null &&
        ownerShamCashImageUrl!.trim().isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showHeader) ...[
          Text(
            l10n.authPaymentLabel,
            style: theme.textTheme.labelLarge?.copyWith(
              color: palette.espressoBrown,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
        ],
        _PaymentChoiceCard(
          key: ValueKey('$keyPrefix-payment-cod'),
          icon: PhosphorIconsRegular.money,
          title: l10n.paymentMethodCodTitle,
          subtitle: l10n.paymentMethodCodSubtitle,
          selected: selectedMethod == OrderPaymentMethod.cashOnDelivery,
          onTap: enabled
              ? () => onMethodChanged(OrderPaymentMethod.cashOnDelivery)
              : null,
        ),
        const SizedBox(height: 10),
        _PaymentChoiceCard(
          key: ValueKey('$keyPrefix-payment-shamcash'),
          icon: PhosphorIconsRegular.qrCode,
          title: l10n.paymentMethodShamCashTitle,
          subtitle: l10n.paymentMethodShamCashSubtitle,
          selected: selectedMethod == OrderPaymentMethod.electronicShamCash,
          onTap: enabled
              ? () => onMethodChanged(OrderPaymentMethod.electronicShamCash)
              : null,
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: (showShamCashDetails && selectedMethod.isElectronic)
              ? Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: palette.softBeige.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: palette.honeyGold.withValues(alpha: 0.55),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: palette.warmIvory,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: palette.parchmentBorder,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                PhosphorIconsRegular.qrCode,
                                size: 17,
                                color: palette.espressoBrown,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.shamCashCustomerCardTitle,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      color: palette.deepInk,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  if (libraryName != null &&
                                      libraryName!.trim().isNotEmpty)
                                    Text(
                                      libraryName!.trim(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                        color: palette.mutedSepia,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (hasOwnerImage) ...[
                          ShamCashImageView(
                            key: ValueKey('$keyPrefix-shamcash-image'),
                            imagePath: ownerShamCashImageUrl!,
                            height: 185,
                            viewerTitle: libraryName?.trim().isNotEmpty == true
                                ? '${l10n.shamCashCustomerCardTitle} • ${libraryName!.trim()}'
                                : l10n.shamCashCustomerCardTitle,
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                PhosphorIconsRegular.magnifyingGlassPlus,
                                size: 13,
                                color: palette.mutedSepia,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  l10n.shamCashCustomerTapZoom,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: palette.mutedSepia,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ] else
                          Container(
                            key: ValueKey('$keyPrefix-shamcash-not-added'),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: palette.warningSoft,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: palette.warning.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  PhosphorIconsRegular.info,
                                  size: 17,
                                  color: palette.warning,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    l10n.shamCashCustomerNotAdded,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: palette.deepInk,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (transactionRefController != null) ...[
                          const SizedBox(height: 14),
                          KitabiTextField(
                            key: ValueKey('$keyPrefix-shamcash-ref-field'),
                            controller: transactionRefController,
                            labelText: l10n.shamCashRefLabel,
                            hintText: l10n.shamCashRefHint,
                            prefixIcon: PhosphorIconsRegular.hash,
                            enabled: enabled,
                            textInputAction: TextInputAction.done,
                            onChanged: onTransactionRefChanged,
                            validator: (value) {
                              if (!requireTransactionRef ||
                                  !selectedMethod.isElectronic) {
                                return null;
                              }
                              if (value == null || value.trim().isEmpty) {
                                return l10n.shamCashRefRequired;
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 6),
                          Text(
                            l10n.shamCashRefHelper,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: palette.mutedSepia,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

class _PaymentChoiceCard extends StatelessWidget {
  const _PaymentChoiceCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: selected
                ? palette.espressoBrown.withValues(alpha: 0.06)
                : palette.warmIvory,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? palette.espressoBrown
                  : palette.parchmentBorder,
              width: selected ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: selected ? palette.espressoBrown : palette.softBeige,
                  borderRadius: BorderRadius.circular(11),
                ),
                alignment: Alignment.center,
                child: Icon(
                  icon,
                  size: 19,
                  color: selected
                      ? palette.honeyGoldLight
                      : palette.espressoBrown,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: palette.deepInk,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.mutedSepia,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected
                        ? palette.espressoBrown
                        : palette.parchmentBorder,
                    width: selected ? 6 : 1.6,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
