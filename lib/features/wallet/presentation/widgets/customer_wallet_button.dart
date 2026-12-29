import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/app_colors.dart';

/// Top-bar shortcut icon button opening the Customer's digital wallet screen.
class CustomerWalletButton extends StatelessWidget {
  const CustomerWalletButton({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final l10n = context.l10n;

    return Tooltip(
      message: l10n.walletTitle,
      child: Material(
        color: palette.warmIvory,
        borderRadius: BorderRadius.circular(13),
        child: InkWell(
          onTap: () => context.push(AppRoutes.wallet),
          borderRadius: BorderRadius.circular(13),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: palette.parchmentBorder),
            ),
            alignment: Alignment.center,
            child: Icon(
              PhosphorIconsRegular.wallet,
              size: 20,
              color: palette.espressoBrown,
            ),
          ),
        ),
      ),
    );
  }
}
