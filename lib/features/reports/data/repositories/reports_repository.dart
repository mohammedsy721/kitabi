// واجهة مستودع التقارير

import '../../../auth/data/models/user_model.dart';
import '../models/report_models.dart';

abstract interface class ReportsRepository {
  Future<LibraryReportSummary> getReportSummary({
    required ReportDateRange range,
    required UserRole role,
    int? userId,
  });
}
