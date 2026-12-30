// واجهة مستودع المحفظة

import '../models/wallet_models.dart';

abstract interface class WalletRepository {
  Future<WalletSummaryModel> getWalletSummary();

  Future<WalletTopupRequestModel> submitTopupRequest({
    required double amount,
    required String transferReference,
    String? notes,
  });

  Future<OwnerWalletRequestsResponse> getOwnerTopupRequests({
    WalletTopupStatus? status,
  });

  Future<WalletTopupRequestModel> approveTopupRequest(int requestId);

  Future<WalletTopupRequestModel> rejectTopupRequest(
    int requestId, {
    String? reason,
  });
}
