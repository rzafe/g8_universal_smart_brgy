import 'package:equatable/equatable.dart';
import '../../domain/entities/signup_data.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

class CheckAuthStatus extends AuthEvent {}

class LoginRequested extends AuthEvent {
  final String mobileNumber;
  final String mpin;
  const LoginRequested({required this.mobileNumber, required this.mpin});

  @override
  List<Object> get props => [mobileNumber, mpin];
}

class SignupRequested extends AuthEvent {
  final SignupData data;

  const SignupRequested(this.data);

  @override
  List<Object?> get props => [data];
}

class LogoutRequested extends AuthEvent {}
