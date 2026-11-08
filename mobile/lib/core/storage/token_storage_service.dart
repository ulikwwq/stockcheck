import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Provider for [FlutterSecureStorage] configured with safe reset on error.
final secureStorageProvider = Provider<FlutterSecureStorage>((ref) {
  return const FlutterSecureStorage(
    aOptions: AndroidOptions(resetOnError: true),
  );
});

/// Provider for [TokenStorageService] which handles JWT storage and retrieval.
final tokenStorageServiceProvider = Provider<TokenStorageService>((ref) {
  final storage = ref.watch(secureStorageProvider);
  return TokenStorageService(storage);
});

/// Secure storage service managing the authentication JWT token.
class TokenStorageService {
  const TokenStorageService(this._storage);

  final FlutterSecureStorage _storage;

  static const String _tokenKey = 'auth_jwt_token';

  /// Saves the given JWT [token] to secure storage.
  Future<void> saveToken(String token) async {
    await _storage.write(key: _tokenKey, value: token);
  }

  /// Retrieves the stored JWT token, or `null` if none exists.
  Future<String?> getToken() async {
    return _storage.read(key: _tokenKey);
  }

  /// Deletes the stored JWT token from secure storage.
  Future<void> clearToken() async {
    await _storage.delete(key: _tokenKey);
  }

  /// Checks whether a valid JWT token exists in storage.
  Future<bool> hasToken() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }
}
