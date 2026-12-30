// حالات طلبات شحن المحافظ للمالك

import 'package:equatable/equatable.dart';

import '../../data/models/wallet_models.dart';

sealed class OwnerWalletState extends Equatable {
  const OwnerWalletState({
    this.requests = const <WalletTopupRequestModel>[],
    this.statusFilter = WalletTopupStatus.pending,
    this.pendingCount = 0,
    this.approvedCount = 0,
    this.rejectedCount = 0,
  });

  final List<WalletTopupRequestModel> requests;
  final WalletTopupStatus? statusFilter;
  final int pendingCount;
  final int approvedCount;
  final int rejectedCount;

  @override
  List<Object?> get props => [
    requests,
    statusFilter,
    pendingCount,
    approvedCount,
    rejectedCount,
  ];
}

final class OwnerWalletInitial extends OwnerWalletState {
  const OwnerWalletInitial();
}

final class OwnerWalletLoading extends OwnerWalletState {
  const OwnerWalletLoading({
    super.requests,
    super.statusFilter,
    super.pendingCount,
    super.approvedCount,
    super.rejectedCount,
  });
}

final class OwnerWalletLoaded extends OwnerWalletState {
  const OwnerWalletLoaded({
    required super.requests,
    required super.statusFilter,
    required super.pendingCount,
    required super.approvedCount,
    required super.rejectedCount,
    this.isRefreshing = false,
    this.processingRequestId,
    this.actionError,
    this.actionSuccess,
  });

  final bool isRefreshing;
  final int? processingRequestId;
  final String? actionError;
  final String? actionSuccess;

  OwnerWalletLoaded copyWith({
    List<WalletTopupRequestModel>? requests,
    WalletTopupStatus? statusFilter,
    bool clearStatusFilter = false,
    int? pendingCount,
    int? approvedCount,
    int? rejectedCount,
    bool? isRefreshing,
    int? processingRequestId,
    bool clearProcessing = false,
    String? actionError,
    String? actionSuccess,
    bool clearActionError = false,
    bool clearActionSuccess = false,
  }) {
    return OwnerWalletLoaded(
      requests: requests ?? this.requests,
      statusFilter: clearStatusFilter
          ? null
          : (statusFilter ?? this.statusFilter),
      pendingCount: pendingCount ?? this.pendingCount,
      approvedCount: approvedCount ?? this.approvedCount,
      rejectedCount: rejectedCount ?? this.rejectedCount,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      processingRequestId: clearProcessing
          ? null
          : (processingRequestId ?? this.processingRequestId),
      actionError: clearActionError ? null : (actionError ?? this.actionError),
      actionSuccess: clearActionSuccess
          ? null
          : (actionSuccess ?? this.actionSuccess),
    );
  }

  @override
  List<Object?> get props => [
    requests,
    statusFilter,
    pendingCount,
    approvedCount,
    rejectedCount,
    isRefreshing,
    processingRequestId,
    actionError,
    actionSuccess,
  ];
}

final class OwnerWalletError extends OwnerWalletState {
  const OwnerWalletError(
    this.message, {
    super.requests,
    super.statusFilter,
    super.pendingCount,
    super.approvedCount,
    super.rejectedCount,
  });

  final String message;

  @override
  List<Object?> get props => [
    message,
    requests,
    statusFilter,
    pendingCount,
    approvedCount,
    rejectedCount,
  ];
}
