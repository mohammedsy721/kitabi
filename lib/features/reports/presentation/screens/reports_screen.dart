import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/kitabi_widgets.dart';
import '../../../auth/data/models/user_model.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../notifications/presentation/widgets/notification_bell_button.dart';
import '../../../wallet/presentation/widgets/owner_wallet_button.dart';
import '../../data/models/report_models.dart';
import '../../data/services/report_pdf_service.dart';
import '../cubit/reports_cubit.dart';
import '../cubit/reports_state.dart';
import '../widgets/date_range_selector_bar.dart';
import '../widgets/orders_books_bar_chart.dart';
import '../widgets/status_donut_chart.dart';
import '../widgets/top_borrowed_breakdown_card.dart';

/// Interactive Analytics & Borrowing Reports screen supporting both Library
/// Owner (`Tab #3` in shell) and Borrower (`/reports` personal stats).
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({
    super.key,
    this.showBackButton = false,
    this.onExportPdfOverride,
  });

  final bool showBackButton;

  /// Optional test hook replacing native share sheet export.
  final Future<void> Function(LibraryReportSummary summary)?
  onExportPdfOverride;

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  bool _isExportingPdf = false;

  Future<void> _exportReportPdf(
    LibraryReportSummary summary, {
    required String libraryName,
  }) async {
    if (_isExportingPdf) return;
    final palette = context.kitabiColors;
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context);

    setState(() => _isExportingPdf = true);
    try {
      if (widget.onExportPdfOverride != null) {
        await widget.onExportPdfOverride!(summary);
      } else {
        await const ReportPdfService().exportAndShareReport(
          summary: summary,
          l10n: l10n,
          locale: locale,
          libraryName: libraryName,
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: palette.error,
            content: Row(
              children: [
                Icon(
                  PhosphorIconsRegular.warningCircle,
                  size: 18,
                  color: palette.warmIvory,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.reportsExportPdfError,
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
    } finally {
      if (mounted) {
        setState(() => _isExportingPdf = false);
      }
    }
  }
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final user = context.read<AuthCubit>().currentUser;
      final reportsCubit = context.read<ReportsCubit>();
      if (user != null && reportsCubit.state is ReportsInitial) {
        reportsCubit.loadReport(role: user.role, userId: user.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final user = context.watch<AuthCubit>().currentUser;
    final role = user?.role ?? UserRole.borrower;
    final isOwner = role == UserRole.owner;

    return BlocBuilder<ReportsCubit, ReportsState>(
      builder: (context, state) {
        final cubit = context.read<ReportsCubit>();

        final summary = switch (state) {
          ReportsLoaded(:final summary) => summary,
          ReportsLoading(:final previousSummary) => previousSummary,
          ReportsError(:final previousSummary) => previousSummary,
          ReportsInitial() => null,
        };

        final bodyContent = DecoratedBox(
          decoration: BoxDecoration(gradient: palette.warmPaperGradient),
          child: SafeArea(
            bottom: false,
            child: RefreshIndicator(
              color: palette.espressoBrown,
              backgroundColor: palette.warmIvory,
              onRefresh: () =>
                  cubit.refreshReport(role: role, userId: user?.id),
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        20,
                        widget.showBackButton ? 8 : 14,
                        20,
                        0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (!widget.showBackButton) ...[
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        isOwner
                                            ? l10n.reportsTitle
                                            : l10n.reportsBorrowerTitle,
                                        style: theme.textTheme.headlineSmall
                                            ?.copyWith(
                                          color: palette.deepInk,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        isOwner
                                            ? l10n.reportsOwnerSubtitle
                                            : l10n.reportsBorrowerSubtitle,
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                          color: palette.mutedSepia,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (isOwner) ...[
                                  const SizedBox(width: 8),
                                  const OwnerWalletRequestsButton(
                                    key: ValueKey('owner-reports-wallet-btn'),
                                  ),
                                ],
                                const SizedBox(width: 8),
                                const NotificationBellButton(),
                              ],
                            ),
                            const SizedBox(height: 16),
                          ] else ...[
                            Text(
                              l10n.reportsBorrowerSubtitle,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: palette.mutedSepia,
                              ),
                            ),
                            const SizedBox(height: 14),
                          ],

                          DateRangeSelectorBar(
                            activeRange: state.activeRange,
                            onPresetSelected: (preset) => cubit.selectPreset(
                              preset,
                              role: role,
                              userId: user?.id,
                            ),
                            onCustomRangeSelected: (from, to) =>
                                cubit.selectCustomRange(
                                  from,
                                  to,
                                  role: role,
                                  userId: user?.id,
                                ),
                          ),
                          if (isOwner && summary != null) ...[
                            const SizedBox(height: 12),
                            KitabiAnimatedButton(
                              key: const ValueKey('reports-export-pdf-btn'),
                              label: _isExportingPdf
                                  ? l10n.reportsExportPdfGenerating
                                  : l10n.reportsExportPdfBtn,
                              leadingIcon: PhosphorIconsRegular.filePdf,
                              variant: KitabiButtonVariant.primary,
                              expanded: true,
                              isLoading: _isExportingPdf,
                              onPressed: _isExportingPdf
                                  ? null
                                  : () => _exportReportPdf(
                                        summary,
                                        libraryName:
                                            user?.name ?? l10n.appNameDual,
                                      ),
                            ),
                          ],
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  ),

                  if ((state is ReportsInitial || state is ReportsLoading) &&
                      summary == null)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 110),
                      sliver: SliverList.list(
                        children: [
                          Row(
                            children: [
                              Expanded(child: KitabiShimmer.box(height: 92)),
                              const SizedBox(width: 10),
                              Expanded(child: KitabiShimmer.box(height: 92)),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(child: KitabiShimmer.box(height: 92)),
                              const SizedBox(width: 10),
                              Expanded(child: KitabiShimmer.box(height: 92)),
                            ],
                          ),
                          const SizedBox(height: 14),
                          KitabiShimmer.box(height: 260),
                          const SizedBox(height: 14),
                          KitabiShimmer.box(height: 200),
                        ],
                      ),
                    )
                  else if (state is ReportsError && summary == null)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(24, 8, 24, 110),
                          child: KitabiErrorView(
                            message: state.message,
                            onRetry: () => cubit.loadReport(
                              role: role,
                              userId: user?.id,
                            ),
                          ),
                        ),
                      ),
                    )
                  else if (summary != null)
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        0,
                        16,
                        widget.showBackButton ? 32 : 112,
                      ),
                      sliver: SliverList.list(
                        children: [
                          // 2x2 Animated KPI Grid
                          Row(
                            children: [
                              Expanded(
                                child: _AnimatedKpiCard(
                                  key: const ValueKey('reports-kpi-orders'),
                                  index: 0,
                                  icon: PhosphorIconsRegular.receipt,
                                  label: l10n.reportsKpiTotalOrders,
                                  numericValue: summary.totalOrdersCount
                                      .toDouble(),
                                  formatValue: (val) => '${val.round()}',
                                  accentColor: palette.espressoBrown,
                                  softColor: palette.softBeige,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _AnimatedKpiCard(
                                  key: const ValueKey('reports-kpi-books'),
                                  index: 1,
                                  icon: PhosphorIconsRegular.books,
                                  label: l10n.reportsKpiBorrowedBooks,
                                  numericValue: summary.totalBorrowedBooksCount
                                      .toDouble(),
                                  formatValue: (val) => '${val.round()}',
                                  accentColor: palette.espressoDark,
                                  softColor: palette.honeyGoldSoft,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: _AnimatedKpiCard(
                                  key: const ValueKey('reports-kpi-value'),
                                  index: 2,
                                  icon: PhosphorIconsRegular.coins,
                                  label: l10n.reportsKpiTotalValue,
                                  numericValue: summary.totalValue,
                                  formatValue: l10n.formatPrice,
                                  accentColor: palette.info,
                                  softColor: palette.infoSoft,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _AnimatedKpiCard(
                                  key: const ValueKey('reports-kpi-rate'),
                                  index: 3,
                                  icon: PhosphorIconsRegular.checkCircle,
                                  label: isOwner
                                      ? l10n.reportsKpiPaidOrders
                                      : l10n.reportsKpiCompletedOrders,
                                  numericValue:
                                      (isOwner
                                              ? summary.paidOrdersCount
                                              : summary
                                                    .statusBreakdown
                                                    .received)
                                          .toDouble(),
                                  formatValue: (val) => '${val.round()}',
                                  accentColor: palette.success,
                                  softColor: palette.successSoft,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          if (summary.isEmpty)
                            KitabiEmptyView(
                              icon: PhosphorIconsRegular.chartBar,
                              title: l10n.reportsEmptyTitle,
                              subtitle: l10n.reportsEmptySubtitle,
                            )
                          else ...[
                            OrdersBooksBarChart(points: summary.timeSeries),
                            const SizedBox(height: 14),
                            StatusDonutChart(
                              breakdown: summary.statusBreakdown,
                            ),
                            const SizedBox(height: 14),
                            TopBorrowedBreakdownCard(
                              stats: summary.categoryStats,
                            ),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        );

        if (!widget.showBackButton) {
          return bodyContent;
        }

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
            title: Text(
              isOwner ? l10n.reportsTitle : l10n.reportsBorrowerTitle,
            ),
            actions: const [
              Padding(
                padding: EdgeInsetsDirectional.only(end: 12),
                child: NotificationBellButton(),
              ),
            ],
          ),
          body: bodyContent,
        );
      },
    );
  }
}

class _AnimatedKpiCard extends StatelessWidget {
  const _AnimatedKpiCard({
    super.key,
    required this.index,
    required this.icon,
    required this.label,
    required this.numericValue,
    required this.formatValue,
    required this.accentColor,
    required this.softColor,
  });

  final int index;
  final IconData icon;
  final String label;
  final double numericValue;
  final String Function(double) formatValue;
  final Color accentColor;
  final Color softColor;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);

    return StaggeredListItem(
      index: index,
      child: KitabiCard(
        animateEntrance: false,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: softColor,
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 18, color: accentColor),
            ),
            const SizedBox(height: 10),
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: numericValue),
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOutCubic,
              builder: (context, animatedValue, _) {
                return FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    formatValue(animatedValue),
                    maxLines: 1,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: palette.deepInk,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: palette.mutedSepia,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
