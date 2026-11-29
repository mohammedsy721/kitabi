import '../../../auth/data/models/user_model.dart';
import '../models/report_models.dart';

/// Analytics & reporting contract shared by mock and Laravel Sanctum APIs.
abstract interface class ReportsRepository {
  Future<LibraryReportSummary> getReportSummary({
    required ReportDateRange range,
    required UserRole role,
    int? userId,
  });
}
