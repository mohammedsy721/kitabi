import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/dio_client.dart';
import '../../data/models/wallet_models.dart';
import '../../data/repositories/wallet_repository.dart';
import 'wallet_state.dart';

/// Manages the authenticated Customer's digital wallet balance, top-up request
/// submissions, and transaction history.
class WalletCubit extends Cubit<WalletState> {
  WalletCubit({
    required WalletRepository walletRepository,
    LocaleCodeProvider? localeProvider,
  }) : _walletRepository = walletRepository,
       _localeProvider = localeProvider ?? (() => AppConfig.defaultLocaleCode),
       super(const WalletInitial());

  final WalletRepository _walletRepository;
  final LocaleCodeProvider _localeProvider;

  int _sessionEpoch = 0;

  double get balance => state.balance;

  Future<void> loadWallet({bool preserveExisting = false}) async {
    final epoch = _sessionEpoch;
    final previous = state.summary;

    if (preserveExisting && state is WalletLoaded) {
      emit((state as WalletLoaded).copyWith(isRefreshing: true));
    } else {
      emit(WalletLoading(summary: previous));
    }

    try {
      final summary = await _walletRepository.getWalletSummary();
      if (isClosed || epoch != _sessionEpoch) return;
      emit(WalletLoaded(summary: summary));
    } on ApiException catch (error) {
      if (isClosed || epoch != _sessionEpoch) return;
      emit(WalletError(error.message, summary: previous));
    } catch (_) {
      if (isClosed || epoch != _sessionEpoch) return;
      emit(
        WalletError(
          AppLocalizations.translateForLocale(
            _localeProvider(),
            'error_unknown',
          ),
          summary: previous,
        ),
      );
    }
  }

  Future<void> refreshWallet() => loadWallet(preserveExisting: true);

  Future<bool> submitTopupRequest({
    required double amount,
    required String transferReference,
    String? notes,
  }) async {
    final epoch = _sessionEpoch;
    final current = state;

    if (current is WalletLoaded) {
      emit(
        current.copyWith(
          isSubmitting: true,
          clearActionError: true,
          clearActionSuccess: true,
        ),
      );
    }

    try {
      final created = await _walletRepository.submitTopupRequest(
        amount: amount,
        transferReference: transferReference,
        notes: notes,
      );
      if (isClosed || epoch != _sessionEpoch) return false;

      final currentSummary =
          state.summary ?? const WalletSummaryModel(balance: 0);
      final updatedRequests = <WalletTopupRequestModel>[
        created,
        ...currentSummary.topupRequests.where((r) => r.id != created.id),
      ];

      emit(
        WalletLoaded(
          summary: currentSummary.copyWith(
            topupRequests: List<WalletTopupRequestModel>.unmodifiable(
              updatedRequests,
            ),
          ),
          actionSuccess: AppLocalizations.translateForLocale(
            _localeProvider(),
            'wallet_topup_submitted_toast',
          ),
        ),
      );
      return true;
    } on ApiException catch (error) {
      if (isClosed || epoch != _sessionEpoch) return false;
      final fallback = state.summary ?? const WalletSummaryModel(balance: 0);
      emit(WalletLoaded(summary: fallback, actionError: error.message));
      return false;
    } catch (_) {
      if (isClosed || epoch != _sessionEpoch) return false;
      final fallback = state.summary ?? const WalletSummaryModel(balance: 0);
      emit(
        WalletLoaded(
          summary: fallback,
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
    if (current is WalletLoaded &&
        (current.actionError != null || current.actionSuccess != null)) {
      emit(
        current.copyWith(clearActionError: true, clearActionSuccess: true),
      );
    }
  }

  void clearSession() {
    _sessionEpoch++;
    emit(const WalletInitial());
  }
}
