import 'package:equatable/equatable.dart';

abstract class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

class AuthInitial extends AuthState {}

class AuthLoading extends AuthState {}

class AuthAuthenticated extends AuthState {
  final Map<String, dynamic> userData;
  final String userProfileId;
  final String username;

  const AuthAuthenticated({
    required this.userData,
    required this.userProfileId,
    required this.username,
  });

  @override
  List<Object> get props => [userProfileId, username];
}

class AuthUnauthenticated extends AuthState {}

/// Account created successfully but NOT logged in. The sign-up wizard shows its
/// success screen on this state; the resident logs in afterwards with their new
/// mobile number + MPIN.
class AuthRegistered extends AuthState {
  final String username;
  const AuthRegistered({required this.username});

  @override
  List<Object> get props => [username];
}

class AuthError extends AuthState {
  final String message;
  const AuthError(this.message);

  @override
  List<Object> get props => [message];
}
