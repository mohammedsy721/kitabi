import 'package:equatable/equatable.dart';

import '../../data/models/user_model.dart';

/// Authentication states emitted by [AuthCubit].
sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

/// Initial state before checking local Sanctum session storage.
final class AuthInitial extends AuthState {
  const AuthInitial();
}

/// Asynchronous authentication or profile mutation in flight.
///
/// Holds [previousUser] when mutating an already-authenticated session (e.g.
/// updating profile or logging out) so protected screens remain stable.
final class AuthLoading extends AuthState {
  const AuthLoading({this.previousUser});

  final UserModel? previousUser;

  @override
  List<Object?> get props => [previousUser];
}

/// Active authenticated session for [user].
final class Authenticated extends AuthState {
  const Authenticated(this.user);

  final UserModel user;

  @override
  List<Object?> get props => [user];
}

/// Signed-out state with no active Sanctum session.
final class Unauthenticated extends AuthState {
  const Unauthenticated({this.sessionExpiredMessage});

  final String? sessionExpiredMessage;

  @override
  List<Object?> get props => [sessionExpiredMessage];
}

/// Authentication or profile update failure containing a localized [message]
/// and optional Laravel 422 [fieldErrors].
final class AuthError extends AuthState {
  const AuthError(
    this.message, {
    this.previousUser,
    this.fieldErrors,
  });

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
