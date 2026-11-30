import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/network/auth_event_bus.dart';
import '../../data/auth_repository_impl.dart';
import '../../domain/models/login_request.dart';
import '../../domain/repositories/auth_repository.dart';
import 'auth_state.dart';

/// Provider for [AuthController] managing authentication lifecycle.
final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);

/// Controller handling login, session restoration, logout, and unauthorized events.
class AuthController extends Notifier<AuthState> {
  StreamSubscription<void>? _unauthorizedSubscription;

  AuthRepository get _authRepository => ref.read(authRepositoryProvider);

  @override
  AuthState build() {
    _unauthorizedSubscription = authUnauthorizedEventBus.stream.listen((_) {
      handleUnauthorized();
    });

    ref.onDispose(() {
      _unauthorizedSubscription?.cancel();
    });

    // Initiate startup session restoration
    Future.microtask(restoreSession);

    return AuthState.initial();
  }

  /// Restores session on startup using GET /auth/me if a JWT token exists.
  Future<void> restoreSession() async {
    state = AuthState.loading();
    try {
      final hasToken = await _authRepository.hasToken();
      if (!hasToken) {
        state = AuthState.unauthenticated();
        return;
      }

      final user = await _authRepository.getCurrentUser();
      state = AuthState.authenticated(user);
    } catch (_) {
      // If token expired, invalid, or /auth/me failed
      await _authRepository.clearSession();
      state = AuthState.unauthenticated();
    }
  }

  /// Authenticates using [username] and [password].
  Future<bool> login({
    required String username,
    required String password,
  }) async {
    state = AuthState.loading();
    try {
      final response = await _authRepository.login(
        LoginRequest(username: username.trim(), password: password),
      );
      state = AuthState.authenticated(response.user);
      return true;
    } on AppException catch (e) {
      state = AuthState.unauthenticated(errorMessage: e.message);
      return false;
    } catch (_) {
      state = AuthState.unauthenticated(
        errorMessage: 'Произошла непредвиденная ошибка при авторизации',
      );
      return false;
    }
  }

  /// Logs out the user, clearing JWT storage and authentication state.
  Future<void> logout() async {
    state = AuthState.loading(previousUser: state.user);
    await _authRepository.clearSession();
    state = AuthState.unauthenticated();
  }

  /// Triggered on HTTP 401 Unauthorized from authenticated endpoints.
  Future<void> handleUnauthorized() async {
    await _authRepository.clearSession();
    state = AuthState.unauthenticated(
      errorMessage: 'Сессия истекла. Пожалуйста, выполните вход повторно.',
    );
  }

  /// Clears any active error message without modifying status.
  void clearError() {
    state = state.copyWith(clearError: true);
  }
}
