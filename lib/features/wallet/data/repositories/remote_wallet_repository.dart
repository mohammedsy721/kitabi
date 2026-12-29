import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_response.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/utils/json_parsers.dart';
import '../models/wallet_models.dart';
import 'wallet_repository.dart';

/// Production Laravel Sanctum REST API implementation of [WalletRepository].
class RemoteWalletRepository implements WalletRepository {
  RemoteWalletRepository({required DioClient dioClient})
    : _dioClient = dioClient;

  final DioClient _dioClient;

  @override
  Future<WalletSummaryModel> getWalletSummary() async {
    final response = await _dioClient.get<dynamic>(ApiEndpoints.wallet);
    return WalletSummaryModel.fromJson(
      extractData(response.data, fallbackKey: 'wallet'),
    );
  }

  @override
  Future<WalletTopupRequestModel> submitTopupRequest({
    required double amount,
    required String transferReference,
    String? notes,
  }) async {
    final trimmedNotes = notes?.trim();
    final response = await _dioClient.post<dynamic>(
      ApiEndpoints.walletTopupRequests,
      data: <String, dynamic>{
        'amount': amount,
        'transfer_reference': transferReference.trim(),
        if (trimmedNotes != null && trimmedNotes.isNotEmpty)
          'notes': trimmedNotes,
      },
    );

    return WalletTopupRequestModel.fromJson(
      extractData(response.data, fallbackKey: 'topup_request'),
    );
  }

  @override
  Future<OwnerWalletRequestsResponse> getOwnerTopupRequests({
    WalletTopupStatus? status,
  }) async {
    final response = await _dioClient.get<dynamic>(
      ApiEndpoints.ownerWalletTopupRequests,
      queryParameters: <String, dynamic>{
        if (status != null) 'status': status.apiValue,
      },
    );

    final rawList = extractList(response.data, fallbackKey: 'topup_requests');
    final requests = rawList
        .map(WalletTopupRequestModel.fromJson)
        .toList(growable: false);

    final meta = response.data is Map<String, dynamic>
        ? (response.data as Map<String, dynamic>)['meta']
        : null;
    final metaMap = meta is Map<dynamic, dynamic>
        ? meta.map((k, v) => MapEntry(k.toString(), v))
        : const <String, dynamic>{};

    return OwnerWalletRequestsResponse(
      requests: requests,
      pendingCount: JsonParsers.parseInt(
        metaMap['pending_count'] ??
            requests.where((r) => r.status == WalletTopupStatus.pending).length,
      ),
      approvedCount: JsonParsers.parseInt(
        metaMap['approved_count'] ??
            requests
                .where((r) => r.status == WalletTopupStatus.approved)
                .length,
      ),
      rejectedCount: JsonParsers.parseInt(
        metaMap['rejected_count'] ??
            requests
                .where((r) => r.status == WalletTopupStatus.rejected)
                .length,
      ),
    );
  }

  @override
  Future<WalletTopupRequestModel> approveTopupRequest(int requestId) async {
    final response = await _dioClient.post<dynamic>(
      ApiEndpoints.ownerApproveWalletTopup(requestId),
    );
    return WalletTopupRequestModel.fromJson(
      extractData(response.data, fallbackKey: 'topup_request'),
    );
  }

  @override
  Future<WalletTopupRequestModel> rejectTopupRequest(
    int requestId, {
    String? reason,
  }) async {
    final trimmedReason = reason?.trim();
    final response = await _dioClient.post<dynamic>(
      ApiEndpoints.ownerRejectWalletTopup(requestId),
      data: <String, dynamic>{
        if (trimmedReason != null && trimmedReason.isNotEmpty)
          'reason': trimmedReason,
      },
    );
    return WalletTopupRequestModel.fromJson(
      extractData(response.data, fallbackKey: 'topup_request'),
    );
  }
}
