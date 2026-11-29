import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/dio_client.dart';
import '../../../auth/data/models/user_model.dart';
import '../../data/models/report_models.dart';
import '../../data/repositories/reports_repository.dart';
import 'reports_state.dart';

/// Coordinates role-scoped analytics loading and date-range preset/custom
/// switching across Borrower and Library Owner report views.
class ReportsCubit extends Cubit<ReportsState> {
  ReportsCubit({
    required ReportsRepository reportsRepository,
    LocaleCodeProvider? localeProvider,
  }) : _reportsRepository = reportsRepository,
       _localeProvider = localeProvider ?? (() => AppConfig.defaultLocaleCode),
       super(ReportsInitial());

  final ReportsRepository _reportsRepository;
  final LocaleCodeProvider _localeProvider;

  ReportDateRange _activeRange = ReportDateRange.fromPreset(
    ReportDatePreset.last30Days,
  );
  int _sessionEpoch = 0;

  ReportDateRange get activeRange => _activeRange;

  /// Loads analytics metrics for [role] over [range] (defaults to active range).
  Future<void> loadReport({
    required UserRole role,
    int? userId,
    ReportDateRange? range,
    bool preserveExisting = false,
  }) async {
    final epoch = _sessionEpoch;
    if (range != null) {
      _activeRange = range;
    }

    final previousSummary = switch (state) {
      ReportsLoaded(:final summary) => summary,
      ReportsLoading(:final previousSummary) => previousSummary,
      ReportsError(:final previousSummary) => previousSummary,
      ReportsInitial() => null,
    };

    if (preserveExisting && state is ReportsLoaded) {
      emit(
        (state as ReportsLoaded).copyWith(
          activeRange: _activeRange,
          isRefreshing: true,
        ),
      );
    } else {
      emit(
        ReportsLoading(
          activeRange: _activeRange,
          previousSummary: previousSummary,
        ),
      );
    }

    try {
      final summary = await _reportsRepository.getReportSummary(
        range: _activeRange,
        role: role,
        userId: userId,
      );
      if (isClosed || epoch != _sessionEpoch) return;

      emit(
        ReportsLoaded(
          summary: summary,
          activeRange: _activeRange,
        ),
      );
    } on ApiException catch (error) {
      if (isClosed || epoch != _sessionEpoch) return;
      emit(
        ReportsError(
          error.message,
          activeRange: _activeRange,
          previousSummary: previousSummary,
        ),
      );
    } catch (_) {
      if (isClosed || epoch != _sessionEpoch) return;
      emit(
        ReportsError(
          AppLocalizations.translateForLocale(
            _localeProvider(),
            'error_unknown',
          ),
          activeRange: _activeRange,
          previousSummary: previousSummary,
        ),
      );
    }
  }

  Future<void> selectPreset(
    ReportDatePreset preset, {
    required UserRole role,
    int? userId,
  }) {
    final nextRange = ReportDateRange.fromPreset(preset);
    return loadReport(
      role: role,
      userId: userId,
      range: nextRange,
      preserveExisting: state is ReportsLoaded,
    );
  }

  Future<void> selectCustomRange(
    DateTime from,
    DateTime to, {
    required UserRole role,
    int? userId,
  }) {
    final normalizedFrom = DateTime(from.year, from.month, from.day);
    final normalizedTo = DateTime(to.year, to.month, to.day);
    final nextRange = ReportDateRange(
      preset: ReportDatePreset.custom,
      from: normalizedFrom,
      to: normalizedTo.isBefore(normalizedFrom)
          ? normalizedFrom
          : normalizedTo,
    );
    return loadReport(
      role: role,
      userId: userId,
      range: nextRange,
      preserveExisting: state is ReportsLoaded,
    );
  }

  Future<void> refreshReport({required UserRole role, int? userId}) =>
      loadReport(role: role, userId: userId, preserveExisting: true);

  void clearSession() {
    _sessionEpoch++;
    _activeRange = ReportDateRange.fromPreset(ReportDatePreset.last30Days);
    emit(ReportsInitial(activeRange: _activeRange));
  }
}
