import '../models/auth_response.dart';
import '../models/login_request.dart';
import '../models/user_model.dart';

/// Contract for authentication operations and session persistence.
abstract class AuthRepository {
  /// Authenticates with username and password.
  Future<AuthResponse> login(LoginRequest request);

  /// Fetches the authenticated user profile using GET /auth/me.
  Future<UserModel> getCurrentUser();

  /// Persists the JWT token to secure storage.
  Future<void> saveToken(String token);

  /// Retrieves the persisted JWT token, if any.
  Future<String?> getToken();

  /// Clears the JWT token and session.
  Future<void> clearSession();

  /// Returns true if a JWT token is present in storage.
  Future<bool> hasToken();
}
