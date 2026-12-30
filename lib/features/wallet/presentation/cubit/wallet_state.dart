// حالات محفظة الزبون

import 'package:equatable/equatable.dart';

import '../../data/models/wallet_models.dart';

sealed class WalletState extends Equatable {
  const WalletState({this.summary});

  final WalletSummaryModel? summary;

  double get balance => summary?.balance ?? 0.0;

  @override
  List<Object?> get props => [summary];
}

final class WalletInitial extends WalletState {
  const WalletInitial();
}

final class WalletLoading extends WalletState {
  const WalletLoading({super.summary});
}

final class WalletLoaded extends WalletState {
  const WalletLoaded({
    required WalletSummaryModel summary,
    this.isRefreshing = false,
    this.isSubmitting = false,
    this.actionError,
    this.actionSuccess,
  }) : super(summary: summary);

  final bool isRefreshing;
  final bool isSubmitting;
  final String? actionError;
  final String? actionSuccess;

  WalletSummaryModel get data => summary!;

  WalletLoaded copyWith({
    WalletSummaryModel? summary,
    bool? isRefreshing,
    bool? isSubmitting,
    String? actionError,
    String? actionSuccess,
    bool clearActionError = false,
    bool clearActionSuccess = false,
  }) {
    return WalletLoaded(
      summary: summary ?? data,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      actionError: clearActionError ? null : (actionError ?? this.actionError),
      actionSuccess: clearActionSuccess
          ? null
          : (actionSuccess ?? this.actionSuccess),
    );
  }

  @override
  List<Object?> get props => [
    summary,
    isRefreshing,
    isSubmitting,
    actionError,
    actionSuccess,
  ];
}

final class WalletError extends WalletState {
  const WalletError(this.message, {super.summary});

  final String message;

  @override
  List<Object?> get props => [message, summary];
}
