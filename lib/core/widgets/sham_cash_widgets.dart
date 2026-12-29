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

/// Displays the Library Owner's fixed Sham Cash account / QR image cleanly
/// from a bundled Flutter asset, a local file, or a remote URL, with
/// tap-to-enlarge support.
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
    final isAsset = AppConfig.isAssetPath(resolved);
    final isLocalFile = !kIsWeb && !isAsset && AppConfig.isLocalFilePath(resolved);

    Widget buildImage() {
      if (isAsset) {
        return Image.asset(
          resolved,
          fit: BoxFit.contain,
          width: double.infinity,
          height: height,
          errorBuilder: (_, _, _) => _ShamCashFallbackGraphic(height: height),
        );
      }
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

/// Interactive zoom dialog allowing customers to inspect the Library Owner's
/// Sham Cash QR/account image in full clarity while topping up their wallet.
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

/// Customer-facing payment selector offering **Cash on Delivery** and
/// **Pay with Wallet** (showing live wallet balance and quick top-up link when
/// balance is insufficient).
class PaymentMethodSelectorSection extends StatelessWidget {
  const PaymentMethodSelectorSection({
    super.key,
    required this.selectedMethod,
    required this.onMethodChanged,
    this.enabled = true,
    this.keyPrefix = 'payment',
    this.showHeader = true,
    this.walletBalance = 0.0,
    this.requiredOrderTotal,
    this.onTopupWalletTap,
  });

  final OrderPaymentMethod selectedMethod;
  final ValueChanged<OrderPaymentMethod> onMethodChanged;
  final bool enabled;
  final String keyPrefix;
  final bool showHeader;
  final double walletBalance;
  final double? requiredOrderTotal;
  final VoidCallback? onTopupWalletTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final effectiveMethod = selectedMethod.isWallet
        ? OrderPaymentMethod.wallet
        : OrderPaymentMethod.cashOnDelivery;
    final isWalletInsufficient =
        requiredOrderTotal != null &&
        walletBalance + 0.0001 < requiredOrderTotal!;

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
          selected: effectiveMethod == OrderPaymentMethod.cashOnDelivery,
          onTap: enabled
              ? () => onMethodChanged(OrderPaymentMethod.cashOnDelivery)
              : null,
        ),
        const SizedBox(height: 10),
        _PaymentChoiceCard(
          key: ValueKey('$keyPrefix-payment-wallet'),
          icon: PhosphorIconsRegular.wallet,
          title: l10n.paymentMethodWalletTitle,
          subtitle:
              '${l10n.paymentMethodWalletBalanceBadge(l10n.formatPrice(walletBalance))} • ${l10n.paymentMethodWalletSubtitle}',
          selected: effectiveMethod == OrderPaymentMethod.wallet,
          onTap: enabled
              ? () => onMethodChanged(OrderPaymentMethod.wallet)
              : null,
        ),
        if (effectiveMethod.isWallet && isWalletInsufficient) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: palette.warningSoft,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: palette.warning.withValues(alpha: 0.4),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      PhosphorIconsRegular.warningCircle,
                      size: 17,
                      color: palette.warning,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.paymentMethodWalletInsufficient,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.deepInk,
                          fontWeight: FontWeight.w600,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
                if (onTopupWalletTap != null) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton.icon(
                      key: ValueKey('$keyPrefix-wallet-topup-link'),
                      onPressed: onTopupWalletTap,
                      icon: Icon(
                        PhosphorIconsRegular.plusCircle,
                        size: 16,
                        color: palette.espressoBrown,
                      ),
                      label: Text(
                        l10n.paymentMethodWalletTopupLink,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: palette.espressoBrown,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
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
