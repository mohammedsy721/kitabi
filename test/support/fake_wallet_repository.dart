import 'package:kitabi/core/config/app_config.dart';
import 'package:kitabi/core/localization/app_localizations.dart';
import 'package:kitabi/core/network/api_exception.dart';
import 'package:kitabi/core/network/dio_client.dart';
import 'package:kitabi/features/wallet/data/models/wallet_models.dart';
import 'package:kitabi/features/wallet/data/repositories/wallet_repository.dart';

import 'test_memory_store.dart';

/// In-memory test double for [WalletRepository] used strictly inside `test/`.
class MockWalletRepository implements WalletRepository {
  MockWalletRepository({
    MockDatabase? database,
    LocaleCodeProvider? localeProvider,
    this.simulatedDelay = Duration.zero,
  }) : _db = database ?? MockDatabase.instance,
       _localeProvider = localeProvider ?? (() => AppConfig.defaultLocaleCode);

  final MockDatabase _db;
  final LocaleCodeProvider _localeProvider;
  final Duration simulatedDelay;

  final List<WalletTopupRequestModel> _requests = <WalletTopupRequestModel>[];
  final List<WalletTransactionModel> _transactions = <WalletTransactionModel>[];
  final Map<int, double> _balances = <int, double>{1: 0.0};
  int _nextReqId = 1;
  int _nextTxId = 1;

  Future<void> _delay() async {
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }
  }

  int get _currentUserId {
    final raw = _db.currentUser.value?['id'];
    return raw is int ? raw : int.tryParse('$raw') ?? 1;
  }

  double balanceFor(int userId) => _balances[userId] ?? 0.0;

  @override
  Future<WalletSummaryModel> getWalletSummary() async {
    await _delay();
    _db.ensureSeeded();
    final userId = _currentUserId;
    Map<String, dynamic>? owner;
    for (final u in _db.users.value) {
      if (u['role'] == 'owner') {
        owner = u;
        break;
      }
    }

    return WalletSummaryModel(
      balance: balanceFor(userId),
      ownerName: owner?['name']?.toString(),
      ownerPhone: owner?['phone']?.toString(),
      ownerPaymentInfo: owner?['payment_info']?.toString(),
      ownerShamCashImageUrl: owner?['sham_cash_image_url']?.toString(),
      topupRequests: _requests
          .where((r) => r.userId == userId)
          .toList(growable: false),
      transactions: _transactions.toList(growable: false),
    );
  }

  @override
  Future<WalletTopupRequestModel> submitTopupRequest({
    required double amount,
    required String transferReference,
    String? notes,
  }) async {
    await _delay();
    _db.ensureSeeded();
    final user = _db.currentUser.value;
    final userId = _currentUserId;
    final created = WalletTopupRequestModel(
      id: _nextReqId++,
      userId: userId,
      customerName: user?['name']?.toString() ?? 'Customer',
      customerPhone: user?['phone']?.toString() ?? '0911111111',
      amount: amount,
      transferReference: transferReference.trim(),
      notes: (notes != null && notes.trim().isNotEmpty) ? notes.trim() : null,
      status: WalletTopupStatus.pending,
      createdAt: DateTime.now(),
    );
    _requests.insert(0, created);
    return created;
  }

  @override
  Future<OwnerWalletRequestsResponse> getOwnerTopupRequests({
    WalletTopupStatus? status,
  }) async {
    await _delay();
    final filtered = status == null
        ? _requests
        : _requests.where((r) => r.status == status).toList(growable: false);
    return OwnerWalletRequestsResponse(
      requests: List<WalletTopupRequestModel>.unmodifiable(filtered),
      pendingCount: _requests
          .where((r) => r.status == WalletTopupStatus.pending)
          .length,
      approvedCount: _requests
          .where((r) => r.status == WalletTopupStatus.approved)
          .length,
      rejectedCount: _requests
          .where((r) => r.status == WalletTopupStatus.rejected)
          .length,
    );
  }

  @override
  Future<WalletTopupRequestModel> approveTopupRequest(int requestId) async {
    await _delay();
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx < 0 || !_requests[idx].isPending) {
      throw ApiException(
        type: ApiErrorType.validation,
        statusCode: 422,
        message: AppLocalizations.translateForLocale(
          _localeProvider(),
          'error_validation',
        ),
      );
    }

    final target = _requests[idx];
    final newBalance = balanceFor(target.userId) + target.amount;
    _balances[target.userId] = newBalance;

    final updated = target.copyWith(
      status: WalletTopupStatus.approved,
      clearRejectionReason: true,
      reviewedAt: DateTime.now(),
    );
    _requests[idx] = updated;

    _transactions.insert(
      0,
      WalletTransactionModel(
        id: _nextTxId++,
        type: WalletTransactionType.topup,
        isCredit: true,
        amount: target.amount,
        balanceAfter: newBalance,
        descriptionAr: 'شحن المحفظة (حوالة #${target.transferReference})',
        descriptionEn: 'Wallet top-up (Transfer #${target.transferReference})',
        reference: target.transferReference,
        createdAt: DateTime.now(),
      ),
    );
    return updated;
  }

  @override
  Future<WalletTopupRequestModel> rejectTopupRequest(
    int requestId, {
    String? reason,
  }) async {
    await _delay();
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx < 0 || !_requests[idx].isPending) {
      throw ApiException(
        type: ApiErrorType.validation,
        statusCode: 422,
        message: AppLocalizations.translateForLocale(
          _localeProvider(),
          'error_validation',
        ),
      );
    }

    final cleanReason = reason?.trim();
    final updated = _requests[idx].copyWith(
      status: WalletTopupStatus.rejected,
      rejectionReason: (cleanReason == null || cleanReason.isEmpty)
          ? null
          : cleanReason,
      clearRejectionReason: cleanReason == null || cleanReason.isEmpty,
      reviewedAt: DateTime.now(),
    );
    _requests[idx] = updated;
    return updated;
  }
}
