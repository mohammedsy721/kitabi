// حالات المصادقة

import 'package:equatable/equatable.dart';

import '../../data/models/user_model.dart';

sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

final class AuthInitial extends AuthState {
  const AuthInitial();
}

final class AuthLoading extends AuthState {
  const AuthLoading({this.previousUser});

  final UserModel? previousUser;

  @override
  List<Object?> get props => [previousUser];
}

final class Authenticated extends AuthState {
  const Authenticated(this.user);

  final UserModel user;

  @override
  List<Object?> get props => [user];
}

final class Unauthenticated extends AuthState {
  const Unauthenticated({this.sessionExpiredMessage});

  final String? sessionExpiredMessage;

  @override
  List<Object?> get props => [sessionExpiredMessage];
}

final class AuthError extends AuthState {
  const AuthError(this.message, {this.previousUser, this.fieldErrors});

  final String message;
  final UserModel? previousUser;
  final Map<String, List<String>>? fieldErrors;

  String? fieldError(String field) {
    final list = fieldErrors?[field];
    if (list == null || list.isEmpty) return null;
    return list.first;
  }

  @override
  List<Object?> get props => [message, previousUser, fieldErrors];
}
