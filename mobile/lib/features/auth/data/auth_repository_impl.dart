import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/token_storage_service.dart';
import '../domain/models/auth_response.dart';
import '../domain/models/login_request.dart';
import '../domain/models/user_model.dart';
import '../domain/repositories/auth_repository.dart';
import 'auth_remote_data_source.dart';

/// Provider for [AuthRepository].
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final remoteDataSource = ref.watch(authRemoteDataSourceProvider);
  final tokenStorage = ref.watch(tokenStorageServiceProvider);
  return AuthRepositoryImpl(remoteDataSource, tokenStorage);
});

/// Implementation of [AuthRepository] combining remote data source and secure storage.
class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl(this._remoteDataSource, this._tokenStorage);

  final AuthRemoteDataSource _remoteDataSource;
  final TokenStorageService _tokenStorage;

  @override
  Future<AuthResponse> login(LoginRequest request) async {
    final response = await _remoteDataSource.login(request);
    await _tokenStorage.saveToken(response.accessToken);
    return response;
  }

  @override
  Future<UserModel> getCurrentUser() async {
    return _remoteDataSource.getCurrentUser();
  }

  @override
  Future<void> saveToken(String token) async {
    await _tokenStorage.saveToken(token);
  }

  @override
  Future<String?> getToken() async {
    return _tokenStorage.getToken();
  }

  @override
  Future<void> clearSession() async {
    await _tokenStorage.clearToken();
  }

  @override
  Future<bool> hasToken() async {
    return _tokenStorage.hasToken();
  }
}
