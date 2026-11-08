import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../storage/token_storage_service.dart';
import 'auth_event_bus.dart';

typedef OnUnauthorizedCallback = void Function();

/// Interceptor that attaches the stored JWT token as a Bearer authorization header
/// and broadcasts a 401 Unauthorized event to end the session (except during login).
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._tokenStorage, {this.onUnauthorized});

  final TokenStorageService _tokenStorage;
  final OnUnauthorizedCallback? onUnauthorized;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    // Only attach authorization if not already explicitly provided.
    if (!options.headers.containsKey('Authorization')) {
      final token = await _tokenStorage.getToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (err.response?.statusCode == 401) {
      final requestPath = err.requestOptions.path;
      final isLoginRequest = requestPath.endsWith('auth/login');
      // Do not trigger global logout on failed login attempts on /auth/login.
      if (!isLoginRequest) {
        _tokenStorage.clearToken();
        authUnauthorizedEventBus.add(null);
        onUnauthorized?.call();
      }
    }
    // Note: HTTP 403 Forbidden is intentionally NOT logged out per requirements.
    handler.next(err);
  }
}

/// Provider for [AuthInterceptor].
final authInterceptorProvider = Provider<AuthInterceptor>((ref) {
  final tokenStorage = ref.watch(tokenStorageServiceProvider);
  return AuthInterceptor(tokenStorage);
});
