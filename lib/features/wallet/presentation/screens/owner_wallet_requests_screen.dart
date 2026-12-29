import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/kitabi_widgets.dart';
import '../../data/models/wallet_models.dart';
import '../cubit/owner_wallet_cubit.dart';
import '../cubit/owner_wallet_state.dart';

/// Library Owner dashboard for verifying customer transfer reference numbers
/// and approving or rejecting (with optional reason) wallet top-up requests.
class OwnerWalletRequestsScreen extends StatefulWidget {
  const OwnerWalletRequestsScreen({super.key});

  @override
  State<OwnerWalletRequestsScreen> createState() =>
      _OwnerWalletRequestsScreenState();
}

class _OwnerWalletRequestsScreenState extends State<OwnerWalletRequestsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final cubit = context.read<OwnerWalletCubit>();
      cubit.loadRequests(preserveExisting: cubit.state is OwnerWalletLoaded);
    });
  }

  void _showSnackBar(
    BuildContext context, {
    required String message,
    required IconData icon,
    required Color backgroundColor,
  }) {
    final palette = context.kitabiColors;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: backgroundColor,
          content: Row(
            children: [
              Icon(icon, size: 18, color: palette.warmIvory),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    color: palette.warmIvory,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  Future<void> _confirmApprove(
    BuildContext context,
    WalletTopupRequestModel request,
  ) async {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final cubit = context.read<OwnerWalletCubit>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: palette.warmIvory,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: palette.parchmentBorder),
          ),
          title: Row(
            children: [
              Icon(
                PhosphorIconsRegular.checkCircle,
                size: 22,
                color: palette.success,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.ownerWalletApproveConfirmTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: palette.deepInk,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            l10n.ownerWalletApproveConfirmBody(
              reference: request.transferReference,
              amount: l10n.formatPrice(request.amount),
              customer: request.customerName,
            ),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: palette.mutedSepia,
              height: 1.45,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(
                l10n.commonCancel,
                style: TextStyle(color: palette.mutedSepia),
              ),
            ),
            FilledButton(
              key: const ValueKey('owner-wallet-approve-confirm'),
              style: FilledButton.styleFrom(
                backgroundColor: palette.success,
                foregroundColor: palette.warmIvory,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.ownerWalletApproveBtn),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await cubit.approveRequest(request.id);
    }
  }

  Future<void> _showRejectDialog(
    BuildContext context,
    WalletTopupRequestModel request,
  ) async {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final cubit = context.read<OwnerWalletCubit>();
    final reasonController = TextEditingController();

    final result = await showDialog<String?>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: palette.warmIvory,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: palette.parchmentBorder),
          ),
          title: Row(
            children: [
              Icon(
                PhosphorIconsRegular.xCircle,
                size: 22,
                color: palette.error,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.ownerWalletRejectDialogTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: palette.deepInk,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.ownerWalletRejectDialogBody,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: palette.mutedSepia,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              KitabiTextField(
                key: const ValueKey('owner-wallet-reject-reason-field'),
                controller: reasonController,
                labelText: l10n.ownerWalletRejectReasonLabel,
                hintText: l10n.ownerWalletRejectReasonHint,
                maxLines: 3,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(null),
              child: Text(
                l10n.commonCancel,
                style: TextStyle(color: palette.mutedSepia),
              ),
            ),
            FilledButton(
              key: const ValueKey('owner-wallet-reject-confirm'),
              style: FilledButton.styleFrom(
                backgroundColor: palette.error,
                foregroundColor: palette.warmIvory,
              ),
              onPressed: () =>
                  Navigator.of(dialogContext).pop(reasonController.text.trim()),
              child: Text(l10n.ownerWalletRejectConfirmBtn),
            ),
          ],
        );
      },
    );

    reasonController.dispose();

    // `result == null` means user cancelled the dialog.
    // `result == ''` means user confirmed rejection with no reason (optional).
    if (result != null) {
      await cubit.rejectRequest(
        request.id,
        reason: result.isEmpty ? null : result,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;

    return BlocConsumer<OwnerWalletCubit, OwnerWalletState>(
      listenWhen: (prev, curr) {
        if (curr is! OwnerWalletLoaded) return false;
        final prevErr = prev is OwnerWalletLoaded ? prev.actionError : null;
        final prevOk = prev is OwnerWalletLoaded ? prev.actionSuccess : null;
        return (curr.actionError != null && curr.actionError != prevErr) ||
            (curr.actionSuccess != null && curr.actionSuccess != prevOk);
      },
      listener: (context, state) {
        if (state is! OwnerWalletLoaded) return;
        if (state.actionError != null) {
          _showSnackBar(
            context,
            message: state.actionError!,
            icon: PhosphorIconsRegular.warningCircle,
            backgroundColor: palette.error,
          );
        } else if (state.actionSuccess != null) {
          _showSnackBar(
            context,
            message: state.actionSuccess!,
            icon: PhosphorIconsRegular.checkCircle,
            backgroundColor: palette.success,
          );
        }
        context.read<OwnerWalletCubit>().clearActionFeedback();
      },
      builder: (context, state) {
        final cubit = context.read<OwnerWalletCubit>();
        final requests = state.requests;
        final filter = state.statusFilter;
        final processingId = state is OwnerWalletLoaded
            ? state.processingRequestId
            : null;

        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(AppRoutes.home);
                }
              },
              icon: const BackButtonIcon(),
              tooltip: l10n.commonClose,
            ),
            title: Text(l10n.ownerWalletTitle),
          ),
          body: DecoratedBox(
            decoration: BoxDecoration(gradient: palette.warmPaperGradient),
            child: RefreshIndicator(
              color: palette.espressoBrown,
              backgroundColor: palette.warmIvory,
              onRefresh: () => cubit.refreshRequests(),
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.ownerWalletSubtitle,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: palette.mutedSepia,
                            ),
                          ),
                          const SizedBox(height: 12),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                _OwnerFilterChip(
                                  key: const ValueKey(
                                    'owner-wallet-filter-pending',
                                  ),
                                  label:
                                      '${l10n.ownerWalletFilterPending} (${state.pendingCount})',
                                  selected: filter == WalletTopupStatus.pending,
                                  activeColor: palette.warning,
                                  onTap: () => cubit.setStatusFilter(
                                    WalletTopupStatus.pending,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                _OwnerFilterChip(
                                  key: const ValueKey(
                                    'owner-wallet-filter-all',
                                  ),
                                  label: l10n.ownerWalletFilterAll,
                                  selected: filter == null,
                                  activeColor: palette.espressoBrown,
                                  onTap: () => cubit.setStatusFilter(null),
                                ),
                                const SizedBox(width: 8),
                                _OwnerFilterChip(
                                  key: const ValueKey(
                                    'owner-wallet-filter-approved',
                                  ),
                                  label:
                                      '${l10n.ownerWalletFilterApproved} (${state.approvedCount})',
                                  selected:
                                      filter == WalletTopupStatus.approved,
                                  activeColor: palette.success,
                                  onTap: () => cubit.setStatusFilter(
                                    WalletTopupStatus.approved,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                _OwnerFilterChip(
                                  key: const ValueKey(
                                    'owner-wallet-filter-rejected',
                                  ),
                                  label:
                                      '${l10n.ownerWalletFilterRejected} (${state.rejectedCount})',
                                  selected:
                                      filter == WalletTopupStatus.rejected,
                                  activeColor: palette.error,
                                  onTap: () => cubit.setStatusFilter(
                                    WalletTopupStatus.rejected,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if ((state is OwnerWalletInitial ||
                          state is OwnerWalletLoading) &&
                      requests.isEmpty)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                      sliver: SliverList.separated(
                        itemCount: 3,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (_, _) =>
                            KitabiShimmer.box(height: 150, borderRadius: 16),
                      ),
                    )
                  else if (state is OwnerWalletError && requests.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: KitabiErrorView(
                            message: state.message,
                            onRetry: () => cubit.loadRequests(),
                          ),
                        ),
                      ),
                    )
                  else if (requests.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: KitabiEmptyView(
                            icon: PhosphorIconsRegular.wallet,
                            title: l10n.ownerWalletEmptyTitle,
                            subtitle: l10n.ownerWalletEmptySubtitle,
                          ),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                      sliver: SliverList.separated(
                        itemCount: requests.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final req = requests[index];
                          return _OwnerTopupRequestCard(
                            request: req,
                            index: index,
                            isProcessing: processingId == req.id,
                            onCopyRef: () {
                              Clipboard.setData(
                                ClipboardData(text: req.transferReference),
                              );
                              _showSnackBar(
                                context,
                                message: l10n.walletTransferRefCopied,
                                icon: PhosphorIconsRegular.copy,
                                backgroundColor: palette.espressoBrown,
                              );
                            },
                            onApprove: () => _confirmApprove(context, req),
                            onReject: () => _showRejectDialog(context, req),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _OwnerFilterChip extends StatelessWidget {
  const _OwnerFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? activeColor : palette.warmIvory,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? activeColor : palette.parchmentBorder,
            ),
          ),
          child: Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: selected ? palette.warmIvory : palette.deepInk,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _OwnerTopupRequestCard extends StatelessWidget {
  const _OwnerTopupRequestCard({
    required this.request,
    required this.index,
    required this.isProcessing,
    required this.onCopyRef,
    required this.onApprove,
    required this.onReject,
  });

  final WalletTopupRequestModel request;
  final int index;
  final bool isProcessing;
  final VoidCallback onCopyRef;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context);
    final statusColor = request.status.statusColor(palette);
    final statusBg = request.status.statusSoftColor(palette);

    return StaggeredListItem(
      index: index,
      child: KitabiCard(
        key: ValueKey('owner-wallet-req-${request.id}'),
        animateEntrance: false,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: palette.honeyGoldSoft,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    PhosphorIconsRegular.wallet,
                    size: 20,
                    color: palette.espressoBrown,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        request.customerName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: palette.deepInk,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          request.customerPhone,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: palette.mutedSepia,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: statusColor.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(request.status.icon, size: 13, color: statusColor),
                      const SizedBox(width: 4),
                      Text(
                        request.status.localizedLabel(l10n),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: statusColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Amount + Date strip
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.formatPrice(request.amount),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: palette.espressoBrown,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  DateFormat.yMMMd(locale.languageCode)
                      .add_Hm()
                      .format(request.createdAt),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: palette.mutedSepia,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Prominent copyable Transfer Reference Number box
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: palette.honeyGoldSoft.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: palette.honeyGold.withValues(alpha: 0.55),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    PhosphorIconsRegular.hash,
                    size: 16,
                    color: palette.espressoBrown,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.walletTransferRefLabel,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: palette.mutedSepia,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Directionality(
                          textDirection: TextDirection.ltr,
                          child: Text(
                            request.transferReference,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: palette.espressoDark,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Material(
                    color: palette.warmIvory,
                    borderRadius: BorderRadius.circular(9),
                    child: InkWell(
                      key: ValueKey('owner-wallet-copy-${request.id}'),
                      onTap: onCopyRef,
                      borderRadius: BorderRadius.circular(9),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(color: palette.parchmentBorder),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              PhosphorIconsRegular.copy,
                              size: 13,
                              color: palette.espressoBrown,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              l10n.shamCashRefCopyBtn,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: palette.espressoBrown,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            if (request.notes != null && request.notes!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                request.notes!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: palette.mutedSepia,
                ),
              ),
            ],

            if (request.status == WalletTopupStatus.rejected &&
                request.hasRejectionReason) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: palette.errorSoft.withValues(alpha: 0.78),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: palette.error.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  '${l10n.walletRejectionReasonLabel}: ${request.rejectionReason!}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.deepInk,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],

            if (request.isPending) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      key: ValueKey('owner-wallet-reject-${request.id}'),
                      onPressed: isProcessing ? null : onReject,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: palette.error,
                        side: BorderSide(
                          color: palette.error.withValues(alpha: 0.45),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(PhosphorIconsRegular.xCircle, size: 17),
                      label: Text(
                        l10n.ownerWalletRejectBtn,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      key: ValueKey('owner-wallet-approve-${request.id}'),
                      onPressed: isProcessing ? null : onApprove,
                      style: FilledButton.styleFrom(
                        backgroundColor: palette.success,
                        foregroundColor: palette.warmIvory,
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: isProcessing
                          ? SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: palette.warmIvory,
                              ),
                            )
                          : const Icon(
                              PhosphorIconsRegular.checkCircle,
                              size: 17,
                            ),
                      label: Text(
                        l10n.ownerWalletApproveBtn,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
