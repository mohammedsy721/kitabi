import '../models/wallet_models.dart';

/// Domain repository contract for customer digital wallet top-ups and
/// Library Owner transfer verification & approval/rejection.
abstract interface class WalletRepository {
  /// Fetches the authenticated customer's wallet balance, owner transfer info,
  /// top-up requests, and financial ledger (`GET /api/wallet`).
  Future<WalletSummaryModel> getWalletSummary();

  /// Submits a customer wallet top-up request with transfer reference number
  /// (`POST /api/wallet/topup-requests`).
  Future<WalletTopupRequestModel> submitTopupRequest({
    required double amount,
    required String transferReference,
    String? notes,
  });

  /// Lists customer wallet top-up requests for the Library Owner with optional
  /// status filter (`GET /api/owner/wallet/topup-requests`).
  Future<OwnerWalletRequestsResponse> getOwnerTopupRequests({
    WalletTopupStatus? status,
  });

  /// Approves a pending top-up request after verifying the transfer reference
  /// (`POST /api/owner/wallet/topup-requests/{id}/approve`).
  Future<WalletTopupRequestModel> approveTopupRequest(int requestId);

  /// Rejects a pending top-up request with an optional reason shown to the
  /// customer (`POST /api/owner/wallet/topup-requests/{id}/reject`).
  Future<WalletTopupRequestModel> rejectTopupRequest(
    int requestId, {
    String? reason,
  });
}
