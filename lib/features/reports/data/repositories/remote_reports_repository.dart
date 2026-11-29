import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_response.dart';
import '../../../../core/network/dio_client.dart';
import '../../../auth/data/models/user_model.dart';
import '../models/report_models.dart';
import 'reports_repository.dart';

/// Production Laravel Sanctum REST API implementation of [ReportsRepository].
class RemoteReportsRepository implements ReportsRepository {
  RemoteReportsRepository({required DioClient dioClient})
    : _dioClient = dioClient;

  final DioClient _dioClient;

  @override
  Future<LibraryReportSummary> getReportSummary({
    required ReportDateRange range,
    required UserRole role,
    int? userId,
  }) async {
    final response = await _dioClient.get<dynamic>(
      ApiEndpoints.reportsSummary,
      queryParameters: <String, dynamic>{
        'from': range.formattedApiFrom,
        'to': range.formattedApiTo,
      },
    );

    return LibraryReportSummary.fromJson(
      extractData(response.data, fallbackKey: 'summary'),
    );
  }
}
