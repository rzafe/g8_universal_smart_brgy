import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/repositories/auth_repository.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository _authRepository;

  AuthBloc(this._authRepository) : super(AuthInitial()) {
    on<CheckAuthStatus>(_onCheckAuthStatus);
    on<LoginRequested>(_onLogin);
    on<SignupRequested>(_onSignup);
    on<LogoutRequested>(_onLogout);
  }

  Future<void> _onCheckAuthStatus(
      CheckAuthStatus event, Emitter<AuthState> emit) async {
    await _authRepository.isLoggedIn();
    emit(AuthUnauthenticated());
  }

  Future<void> _onLogin(LoginRequested event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      final response = await _authRepository.login(
        mobileNumber: event.mobileNumber,
        mpin: event.mpin,
      );
      if (response['status'] == true) {
        emit(AuthAuthenticated(
          userData: response['data'] ?? {},
          userProfileId: response['user_profile_id'] ?? '',
          username: event.mobileNumber,
        ));
      } else {
        emit(AuthError(response['message'] ?? 'Login failed'));
      }
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> _onSignup(SignupRequested event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      final response = await _authRepository.register(event.data);
      if (response['status'] == true) {
        // No auto-login: the wizard shows a success screen, then the resident
        // signs in with their new mobile number + MPIN.
        emit(AuthRegistered(username: event.data.username));
      } else {
        emit(AuthError(response['message'] ?? 'Sign up failed'));
      }
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> _onLogout(
      LogoutRequested event, Emitter<AuthState> emit) async {
    await _authRepository.logout();
    emit(AuthUnauthenticated());
  }
}
