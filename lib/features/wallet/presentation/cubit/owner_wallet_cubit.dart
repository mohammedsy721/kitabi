import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/dio_client.dart';
import '../../data/models/wallet_models.dart';
import '../../data/repositories/wallet_repository.dart';
import 'owner_wallet_state.dart';

/// Manages Library Owner review, verification, approval, and rejection (with
/// optional reason) of customer wallet top-up requests.
class OwnerWalletCubit extends Cubit<OwnerWalletState> {
  OwnerWalletCubit({
    required WalletRepository walletRepository,
    LocaleCodeProvider? localeProvider,
  }) : _walletRepository = walletRepository,
       _localeProvider = localeProvider ?? (() => AppConfig.defaultLocaleCode),
       super(const OwnerWalletInitial());

  final WalletRepository _walletRepository;
  final LocaleCodeProvider _localeProvider;

  WalletTopupStatus? _statusFilter = WalletTopupStatus.pending;
  int _sessionEpoch = 0;

  Future<void> loadRequests({bool preserveExisting = false}) async {
    final epoch = _sessionEpoch;
    final previous = state;

    if (preserveExisting && previous is OwnerWalletLoaded) {
      emit(previous.copyWith(isRefreshing: true));
    } else {
      emit(
        OwnerWalletLoading(
          requests: previous.requests,
          statusFilter: _statusFilter,
          pendingCount: previous.pendingCount,
          approvedCount: previous.approvedCount,
          rejectedCount: previous.rejectedCount,
        ),
      );
    }

    try {
      final result = await _walletRepository.getOwnerTopupRequests(
        status: _statusFilter,
      );
      if (isClosed || epoch != _sessionEpoch) return;

      emit(
        OwnerWalletLoaded(
          requests: List<WalletTopupRequestModel>.unmodifiable(result.requests),
          statusFilter: _statusFilter,
          pendingCount: result.pendingCount,
          approvedCount: result.approvedCount,
          rejectedCount: result.rejectedCount,
        ),
      );
    } on ApiException catch (error) {
      if (isClosed || epoch != _sessionEpoch) return;
      emit(
        OwnerWalletError(
          error.message,
          requests: previous.requests,
          statusFilter: _statusFilter,
          pendingCount: previous.pendingCount,
          approvedCount: previous.approvedCount,
          rejectedCount: previous.rejectedCount,
        ),
      );
    } catch (_) {
      if (isClosed || epoch != _sessionEpoch) return;
      emit(
        OwnerWalletError(
          AppLocalizations.translateForLocale(
            _localeProvider(),
            'error_unknown',
          ),
          requests: previous.requests,
          statusFilter: _statusFilter,
          pendingCount: previous.pendingCount,
          approvedCount: previous.approvedCount,
          rejectedCount: previous.rejectedCount,
        ),
      );
    }
  }

  Future<void> refreshRequests() => loadRequests(preserveExisting: true);

  Future<void> setStatusFilter(WalletTopupStatus? status) async {
    if (_statusFilter == status && state is OwnerWalletLoaded) return;
    _statusFilter = status;
    await loadRequests(preserveExisting: true);
  }

  Future<bool> approveRequest(int requestId) async {
    final epoch = _sessionEpoch;
    final current = state;

    if (current is OwnerWalletLoaded) {
      emit(
        current.copyWith(
          processingRequestId: requestId,
          clearActionError: true,
          clearActionSuccess: true,
        ),
      );
    }

    try {
      await _walletRepository.approveTopupRequest(requestId);
      final refreshed = await _walletRepository.getOwnerTopupRequests(
        status: _statusFilter,
      );
      if (isClosed || epoch != _sessionEpoch) return false;

      emit(
        OwnerWalletLoaded(
          requests: List<WalletTopupRequestModel>.unmodifiable(
            refreshed.requests,
          ),
          statusFilter: _statusFilter,
          pendingCount: refreshed.pendingCount,
          approvedCount: refreshed.approvedCount,
          rejectedCount: refreshed.rejectedCount,
          actionSuccess: AppLocalizations.translateForLocale(
            _localeProvider(),
            'owner_wallet_approved_toast',
          ),
        ),
      );
      return true;
    } on ApiException catch (error) {
      if (isClosed || epoch != _sessionEpoch) return false;
      emit(
        OwnerWalletLoaded(
          requests: current.requests,
          statusFilter: _statusFilter,
          pendingCount: current.pendingCount,
          approvedCount: current.approvedCount,
          rejectedCount: current.rejectedCount,
          actionError: error.message,
        ),
      );
      return false;
    } catch (_) {
      if (isClosed || epoch != _sessionEpoch) return false;
      emit(
        OwnerWalletLoaded(
          requests: current.requests,
          statusFilter: _statusFilter,
          pendingCount: current.pendingCount,
          approvedCount: current.approvedCount,
          rejectedCount: current.rejectedCount,
          actionError: AppLocalizations.translateForLocale(
            _localeProvider(),
            'error_unknown',
          ),
        ),
      );
      return false;
    }
  }

  Future<bool> rejectRequest(int requestId, {String? reason}) async {
    final epoch = _sessionEpoch;
    final current = state;

    if (current is OwnerWalletLoaded) {
      emit(
        current.copyWith(
          processingRequestId: requestId,
          clearActionError: true,
          clearActionSuccess: true,
        ),
      );
    }

    try {
      await _walletRepository.rejectTopupRequest(requestId, reason: reason);
      final refreshed = await _walletRepository.getOwnerTopupRequests(
        status: _statusFilter,
      );
      if (isClosed || epoch != _sessionEpoch) return false;

      emit(
        OwnerWalletLoaded(
          requests: List<WalletTopupRequestModel>.unmodifiable(
            refreshed.requests,
          ),
          statusFilter: _statusFilter,
          pendingCount: refreshed.pendingCount,
          approvedCount: refreshed.approvedCount,
          rejectedCount: refreshed.rejectedCount,
          actionSuccess: AppLocalizations.translateForLocale(
            _localeProvider(),
            'owner_wallet_rejected_toast',
          ),
        ),
      );
      return true;
    } on ApiException catch (error) {
      if (isClosed || epoch != _sessionEpoch) return false;
      emit(
        OwnerWalletLoaded(
          requests: current.requests,
          statusFilter: _statusFilter,
          pendingCount: current.pendingCount,
          approvedCount: current.approvedCount,
          rejectedCount: current.rejectedCount,
          actionError: error.message,
        ),
      );
      return false;
    } catch (_) {
      if (isClosed || epoch != _sessionEpoch) return false;
      emit(
        OwnerWalletLoaded(
          requests: current.requests,
          statusFilter: _statusFilter,
          pendingCount: current.pendingCount,
          approvedCount: current.approvedCount,
          rejectedCount: current.rejectedCount,
          actionError: AppLocalizations.translateForLocale(
            _localeProvider(),
            'error_unknown',
          ),
        ),
      );
      return false;
    }
  }

  void clearActionFeedback() {
    final current = state;
    if (current is OwnerWalletLoaded &&
        (current.actionError != null || current.actionSuccess != null)) {
      emit(current.copyWith(clearActionError: true, clearActionSuccess: true));
    }
  }

  void clearSession() {
    _sessionEpoch++;
    _statusFilter = WalletTopupStatus.pending;
    emit(const OwnerWalletInitial());
  }
}
