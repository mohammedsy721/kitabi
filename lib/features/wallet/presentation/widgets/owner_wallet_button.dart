import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../cubit/owner_wallet_cubit.dart';

/// Header shortcut button placed beside [NotificationBellButton] for the
/// Library Owner to open Customer Wallet Top-Up Requests with a live pending
/// count badge.
class OwnerWalletRequestsButton extends StatelessWidget {
  const OwnerWalletRequestsButton({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;

    var pendingCount = 0;
    try {
      pendingCount = context.watch<OwnerWalletCubit>().state.pendingCount;
    } catch (_) {}

    return Tooltip(
      message: l10n.ownerWalletTitle,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: palette.warmIvory,
            borderRadius: BorderRadius.circular(13),
            child: InkWell(
              onTap: () => context.push(AppRoutes.ownerWalletRequests),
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
          if (pendingCount > 0)
            PositionedDirectional(
              top: -4,
              end: -4,
              child: IgnorePointer(
                child: Container(
                  constraints: const BoxConstraints(
                    minWidth: 18,
                    minHeight: 18,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: palette.warning,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: palette.warmIvory,
                      width: 1.4,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    pendingCount > 99 ? '99+' : '$pendingCount',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: palette.warmIvory,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
