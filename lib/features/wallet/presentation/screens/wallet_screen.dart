// شاشة المحفظة الإلكترونية للزبون

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/kitabi_widgets.dart';
import '../../../../core/widgets/sham_cash_widgets.dart';
import '../../data/models/wallet_models.dart';
import '../cubit/wallet_cubit.dart';
import '../cubit/wallet_state.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  int _selectedTab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final cubit = context.read<WalletCubit>();
      cubit.loadWallet(preserveExisting: cubit.state is WalletLoaded);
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

  Future<void> _openTopupSheet(
    BuildContext context,
    WalletSummaryModel summary,
  ) async {
    final walletCubit = context.read<WalletCubit>();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => BlocProvider<WalletCubit>.value(
        value: walletCubit,
        child: _WalletTopupBottomSheet(summary: summary),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;

    return BlocConsumer<WalletCubit, WalletState>(
      listenWhen: (prev, curr) {
        if (curr is! WalletLoaded) return false;
        final prevErr = prev is WalletLoaded ? prev.actionError : null;
        final prevOk = prev is WalletLoaded ? prev.actionSuccess : null;
        return (curr.actionError != null && curr.actionError != prevErr) ||
            (curr.actionSuccess != null && curr.actionSuccess != prevOk);
      },
      listener: (context, state) {
        if (state is! WalletLoaded) return;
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
        context.read<WalletCubit>().clearActionFeedback();
      },
      builder: (context, state) {
        final cubit = context.read<WalletCubit>();
        final summary = state.summary;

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
            title: Text(l10n.walletTitle),
          ),
          body: DecoratedBox(
            decoration: BoxDecoration(gradient: palette.warmPaperGradient),
            child: RefreshIndicator(
              color: palette.espressoBrown,
              backgroundColor: palette.warmIvory,
              onRefresh: () => cubit.refreshWallet(),
              child:
                  (state is WalletInitial || state is WalletLoading) &&
                      summary == null
                  ? ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        KitabiShimmer.box(height: 170, borderRadius: 22),
                        const SizedBox(height: 16),
                        KitabiShimmer.box(height: 46, borderRadius: 14),
                        const SizedBox(height: 14),
                        KitabiShimmer.box(height: 112, borderRadius: 16),
                        const SizedBox(height: 12),
                        KitabiShimmer.box(height: 112, borderRadius: 16),
                      ],
                    )
                  : state is WalletError && summary == null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: KitabiErrorView(
                          message: state.message,
                          onRetry: () => cubit.loadWallet(),
                        ),
                      ),
                    )
                  : CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  l10n.walletSubtitle,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: palette.mutedSepia,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                _WalletBalanceHeroCard(
                                  balance: summary?.balance ?? 0,
                                  onTopupTap: () => _openTopupSheet(
                                    context,
                                    summary ??
                                        const WalletSummaryModel(balance: 0),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                _WalletSegmentedTabs(
                                  selectedIndex: _selectedTab,
                                  requestsCount:
                                      summary?.topupRequests.length ?? 0,
                                  transactionsCount:
                                      summary?.transactions.length ?? 0,
                                  onSelect: (index) {
                                    if (_selectedTab != index) {
                                      setState(() => _selectedTab = index);
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (_selectedTab == 0)
                          ..._buildRequestsSlivers(
                            context,
                            summary?.topupRequests ??
                                const <WalletTopupRequestModel>[],
                          )
                        else
                          ..._buildTransactionsSlivers(
                            context,
                            summary?.transactions ??
                                const <WalletTransactionModel>[],
                          ),
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _buildRequestsSlivers(
    BuildContext context,
    List<WalletTopupRequestModel> requests,
  ) {
    final l10n = context.l10n;
    if (requests.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: KitabiEmptyView(
                icon: PhosphorIconsRegular.wallet,
                title: l10n.walletEmptyRequestsTitle,
                subtitle: l10n.walletEmptyRequestsSubtitle,
              ),
            ),
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
        sliver: SliverList.separated(
          itemCount: requests.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) => _CustomerTopupRequestCard(
            request: requests[index],
            index: index,
            onCopyRef: () {
              Clipboard.setData(
                ClipboardData(text: requests[index].transferReference),
              );
              _showSnackBar(
                context,
                message: l10n.walletTransferRefCopied,
                icon: PhosphorIconsRegular.copy,
                backgroundColor: context.kitabiColors.espressoBrown,
              );
            },
          ),
        ),
      ),
    ];
  }

  List<Widget> _buildTransactionsSlivers(
    BuildContext context,
    List<WalletTransactionModel> transactions,
  ) {
    final l10n = context.l10n;
    if (transactions.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: KitabiEmptyView(
                icon: PhosphorIconsRegular.arrowsLeftRight,
                title: l10n.walletEmptyTxTitle,
                subtitle: l10n.walletEmptyTxSubtitle,
              ),
            ),
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
        sliver: SliverList.separated(
          itemCount: transactions.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) => _WalletTransactionCard(
            transaction: transactions[index],
            index: index,
          ),
        ),
      ),
    ];
  }
}

class _WalletBalanceHeroCard extends StatelessWidget {
  const _WalletBalanceHeroCard({
    required this.balance,
    required this.onTopupTap,
  });

  final double balance;
  final VoidCallback onTopupTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [palette.espressoBrown, palette.espressoDark],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: palette.honeyGold.withValues(alpha: 0.45),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: palette.espressoBrown.withValues(alpha: 0.24),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: palette.honeyGold.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: palette.honeyGold.withValues(alpha: 0.45),
                  ),
                ),
                alignment: Alignment.center,
                child: Icon(
                  PhosphorIconsRegular.wallet,
                  size: 22,
                  color: palette.honeyGoldLight,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.walletBalanceLabel,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: palette.softBeige.withValues(alpha: 0.85),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.formatPrice(balance),
                      key: const ValueKey('wallet-balance-value'),
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: palette.warmIvory,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Material(
            color: palette.honeyGold,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              key: const ValueKey('wallet-open-topup-btn'),
              onTap: onTopupTap,
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 13,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      PhosphorIconsRegular.plusCircle,
                      size: 20,
                      color: palette.espressoDark,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        l10n.walletTopupBtn,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: palette.espressoDark,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: const Duration(milliseconds: 280));
  }
}

class _WalletSegmentedTabs extends StatelessWidget {
  const _WalletSegmentedTabs({
    required this.selectedIndex,
    required this.requestsCount,
    required this.transactionsCount,
    required this.onSelect,
  });

  final int selectedIndex;
  final int requestsCount;
  final int transactionsCount;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final l10n = context.l10n;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: palette.softBeige,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.parchmentBorder),
      ),
      child: Row(
        children: [
          _TabPill(
            key: const ValueKey('wallet-tab-requests'),
            label: '${l10n.walletTabRequests} ($requestsCount)',
            selected: selectedIndex == 0,
            onTap: () => onSelect(0),
          ),
          _TabPill(
            key: const ValueKey('wallet-tab-transactions'),
            label: '${l10n.walletTabTransactions} ($transactionsCount)',
            selected: selectedIndex == 1,
            onTap: () => onSelect(1),
          ),
        ],
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);

    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(11),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
            decoration: BoxDecoration(
              color: selected ? palette.espressoBrown : Colors.transparent,
              borderRadius: BorderRadius.circular(11),
            ),
            alignment: Alignment.center,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: selected ? palette.warmIvory : palette.mutedSepia,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CustomerTopupRequestCard extends StatelessWidget {
  const _CustomerTopupRequestCard({
    required this.request,
    required this.index,
    required this.onCopyRef,
  });

  final WalletTopupRequestModel request;
  final int index;
  final VoidCallback onCopyRef;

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
        key: ValueKey('wallet-request-card-${request.id}'),
        animateEntrance: false,
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.formatPrice(request.amount),
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: palette.espressoBrown,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        DateFormat.yMMMd(
                          locale.languageCode,
                        ).add_Hm().format(request.createdAt),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: palette.mutedSepia,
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
                      Icon(request.status.icon, size: 14, color: statusColor),
                      const SizedBox(width: 5),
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
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: palette.parchmentCream.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: palette.parchmentBorder),
              ),
              child: Row(
                children: [
                  Icon(
                    PhosphorIconsRegular.hash,
                    size: 15,
                    color: palette.espressoBrown,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${l10n.walletTransferRefLabel}: ${request.transferReference}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.deepInk,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: onCopyRef,
                    visualDensity: VisualDensity.compact,
                    tooltip: l10n.shamCashRefCopyBtn,
                    icon: Icon(
                      PhosphorIconsRegular.copy,
                      size: 16,
                      color: palette.espressoBrown,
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
                key: ValueKey('wallet-rejection-reason-${request.id}'),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: palette.errorSoft.withValues(alpha: 0.82),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: palette.error.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      PhosphorIconsRegular.warningCircle,
                      size: 16,
                      color: palette.error,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${l10n.walletRejectionReasonLabel}: ${request.rejectionReason!}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.deepInk,
                          fontWeight: FontWeight.w600,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _WalletTransactionCard extends StatelessWidget {
  const _WalletTransactionCard({
    required this.transaction,
    required this.index,
  });

  final WalletTransactionModel transaction;
  final int index;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context);
    final accent = transaction.isCredit ? palette.success : palette.error;
    final softBg = transaction.isCredit
        ? palette.successSoft
        : palette.errorSoft;
    final sign = transaction.isCredit ? '+' : '-';

    return StaggeredListItem(
      index: index,
      child: KitabiCard(
        animateEntrance: false,
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: softBg,
                borderRadius: BorderRadius.circular(11),
              ),
              alignment: Alignment.center,
              child: Icon(
                transaction.isCredit
                    ? PhosphorIconsRegular.arrowDownLeft
                    : PhosphorIconsRegular.arrowUpRight,
                size: 19,
                color: accent,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    transaction.localizedDescription(locale),
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: palette.deepInk,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    l10n.walletBalanceAfterLabel(
                      l10n.formatPrice(transaction.balanceAfter),
                    ),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: palette.mutedSepia,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    DateFormat.yMMMd(
                      locale.languageCode,
                    ).add_Hm().format(transaction.createdAt),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: palette.mutedSepia,
                      fontSize: 10.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$sign${l10n.formatPrice(transaction.amount)}',
              style: theme.textTheme.titleSmall?.copyWith(
                color: accent,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WalletTopupBottomSheet extends StatefulWidget {
  const _WalletTopupBottomSheet({required this.summary});

  final WalletSummaryModel summary;

  @override
  State<_WalletTopupBottomSheet> createState() =>
      _WalletTopupBottomSheetState();
}

class _WalletTopupBottomSheetState extends State<_WalletTopupBottomSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _refController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  static const List<int> _quickAmounts = <int>[10000, 25000, 50000, 100000];

  @override
  void dispose() {
    _amountController.dispose();
    _refController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final parsedAmount = double.tryParse(
      _amountController.text.trim().replaceAll(',', ''),
    );
    if (parsedAmount == null || parsedAmount <= 0) return;

    final succeeded = await context.read<WalletCubit>().submitTopupRequest(
      amount: parsedAmount,
      transferReference: _refController.text.trim(),
      notes: _notesController.text.trim(),
    );

    if (succeeded && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final isSubmitting = context.select<WalletCubit, bool>(
      (cubit) =>
          cubit.state is WalletLoaded &&
          (cubit.state as WalletLoaded).isSubmitting,
    );

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.90,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: palette.warmIvory,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          border: Border(top: BorderSide(color: palette.parchmentBorder)),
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
                      height: 4.5,
                      decoration: BoxDecoration(
                        color: palette.parchmentBorder,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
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
                        child: Text(
                          l10n.walletTopupSheetTitle,
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: palette.deepInk,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Icon(
                          PhosphorIconsRegular.x,
                          size: 18,
                          color: palette.mutedSepia,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.walletTopupSheetSubtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: palette.mutedSepia,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 14),

                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: palette.softBeige.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: palette.honeyGold.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l10n.walletOwnerAccountTitle,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: palette.espressoBrown,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (widget.summary.ownerName != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            widget.summary.ownerName!,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: palette.deepInk,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                        if (widget.summary.ownerPhone != null) ...[
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 6,
                            runSpacing: 2,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Icon(
                                PhosphorIconsRegular.phone,
                                size: 14,
                                color: palette.mutedSepia,
                              ),
                              Text(
                                '${l10n.walletOwnerPhoneLabel}:',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: palette.mutedSepia,
                                ),
                              ),
                              Directionality(
                                textDirection: TextDirection.ltr,
                                child: Text(
                                  widget.summary.ownerPhone!,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: palette.espressoDark,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (widget.summary.ownerPaymentInfo != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            widget.summary.ownerPaymentInfo!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: palette.deepInk,
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Text(
                          l10n.shamCashCustomerCardTitle,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: palette.espressoBrown,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ShamCashImageView(
                          key: const ValueKey('wallet-owner-shamcash-image'),
                          imagePath: AppConfig.ownerShamCashAssetPath,
                          height: 230,
                          viewerTitle: l10n.shamCashCustomerCardTitle,
                        ),
                        const SizedBox(height: 5),
                        Text(
                          l10n.shamCashCustomerTapZoom,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: palette.mutedSepia,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final preset in _quickAmounts)
                        ActionChip(
                          backgroundColor: palette.softBeige,
                          side: BorderSide(color: palette.parchmentBorder),
                          label: Text(
                            l10n.formatPrice(preset.toDouble()),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: palette.espressoBrown,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          onPressed: isSubmitting
                              ? null
                              : () => _amountController.text = '$preset',
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  KitabiTextField(
                    key: const ValueKey('wallet-amount-field'),
                    controller: _amountController,
                    labelText: l10n.walletAmountLabel,
                    hintText: l10n.walletAmountHint,
                    prefixIcon: PhosphorIconsRegular.currencyCircleDollar,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: false,
                    ),
                    textInputAction: TextInputAction.next,
                    enabled: !isSubmitting,
                    validator: (value) {
                      final parsed = double.tryParse(
                        (value ?? '').trim().replaceAll(',', ''),
                      );
                      if (parsed == null || parsed <= 0) {
                        return l10n.walletAmountInvalid;
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),

                  KitabiTextField(
                    key: const ValueKey('wallet-ref-field'),
                    controller: _refController,
                    labelText: l10n.walletTransferRefLabel,
                    hintText: l10n.walletTransferRefHint,
                    prefixIcon: PhosphorIconsRegular.hash,
                    textInputAction: TextInputAction.next,
                    enabled: !isSubmitting,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return l10n.walletTransferRefRequired;
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),

                  KitabiTextField(
                    key: const ValueKey('wallet-notes-field'),
                    controller: _notesController,
                    labelText: l10n.walletNotesLabel,
                    hintText: l10n.walletNotesHint,
                    prefixIcon: PhosphorIconsRegular.notePencil,
                    textInputAction: TextInputAction.done,
                    enabled: !isSubmitting,
                    maxLines: 2,
                  ),
                  const SizedBox(height: 18),

                  KitabiAnimatedButton(
                    key: const ValueKey('wallet-submit-topup-btn'),
                    label: l10n.walletSubmitTopupBtn,
                    leadingIcon: PhosphorIconsRegular.paperPlaneTilt,
                    expanded: true,
                    isLoading: isSubmitting,
                    onPressed: isSubmitting ? null : _submit,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
