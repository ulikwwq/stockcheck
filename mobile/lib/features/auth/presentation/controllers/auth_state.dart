import '../../domain/models/user_model.dart';

/// Status of the authentication state lifecycle.
enum AuthStatus { initial, loading, authenticated, unauthenticated }

/// Immutable state holder for authentication.
class AuthState {
  const AuthState({required this.status, this.user, this.errorMessage});

  final AuthStatus status;
  final UserModel? user;
  final String? errorMessage;

  bool get isLoading =>
      status == AuthStatus.loading || status == AuthStatus.initial;
  bool get isAuthenticated =>
      status == AuthStatus.authenticated && user != null;
  bool get isUnauthenticated => status == AuthStatus.unauthenticated;

  factory AuthState.initial() => const AuthState(status: AuthStatus.initial);

  factory AuthState.loading({UserModel? previousUser}) =>
      AuthState(status: AuthStatus.loading, user: previousUser);

  factory AuthState.authenticated(UserModel user) =>
      AuthState(status: AuthStatus.authenticated, user: user);

  factory AuthState.unauthenticated({String? errorMessage}) =>
      AuthState(status: AuthStatus.unauthenticated, errorMessage: errorMessage);

  AuthState copyWith({
    AuthStatus? status,
    UserModel? user,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: user ?? this.user,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}
