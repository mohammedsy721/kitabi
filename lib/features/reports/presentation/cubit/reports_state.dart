import 'package:equatable/equatable.dart';

import '../../data/models/report_models.dart';

/// States emitted by [ReportsCubit].
sealed class ReportsState extends Equatable {
  const ReportsState({required this.activeRange});

  final ReportDateRange activeRange;

  @override
  List<Object?> get props => [activeRange];
}

final class ReportsInitial extends ReportsState {
  ReportsInitial({ReportDateRange? activeRange})
    : super(
        activeRange:
            activeRange ?? ReportDateRange.fromPreset(ReportDatePreset.last30Days),
      );
}

final class ReportsLoading extends ReportsState {
  const ReportsLoading({
    required super.activeRange,
    this.previousSummary,
  });

  final LibraryReportSummary? previousSummary;

  @override
  List<Object?> get props => [activeRange, previousSummary];
}

final class ReportsLoaded extends ReportsState {
  const ReportsLoaded({
    required this.summary,
    required super.activeRange,
    this.isRefreshing = false,
  });

  final LibraryReportSummary summary;
  final bool isRefreshing;

  ReportsLoaded copyWith({
    LibraryReportSummary? summary,
    ReportDateRange? activeRange,
    bool? isRefreshing,
  }) {
    return ReportsLoaded(
      summary: summary ?? this.summary,
      activeRange: activeRange ?? this.activeRange,
      isRefreshing: isRefreshing ?? this.isRefreshing,
    );
  }

  @override
  List<Object?> get props => [summary, activeRange, isRefreshing];
}

final class ReportsError extends ReportsState {
  const ReportsError(
    this.message, {
    required super.activeRange,
    this.previousSummary,
  });

  final String message;
  final LibraryReportSummary? previousSummary;

  @override
  List<Object?> get props => [message, activeRange, previousSummary];
}
