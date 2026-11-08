import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/network/dio_provider.dart';
import '../domain/models/auth_response.dart';
import '../domain/models/login_request.dart';
import '../domain/models/user_model.dart';

/// Provider for [AuthRemoteDataSource].
final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>((ref) {
  final dio = ref.watch(dioProvider);
  return AuthRemoteDataSource(dio);
});

/// Remote data source communicating with Spring Boot auth endpoints.
class AuthRemoteDataSource {
  const AuthRemoteDataSource(this._dio);

  final Dio _dio;

  /// Calls POST /api/v1/auth/login.
  Future<AuthResponse> login(LoginRequest request) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        'auth/login',
        data: request.toJson(),
      );

      final data = response.data;
      if (data == null) {
        throw const AppException('Сервер вернул пустой ответ при авторизации');
      }

      return AuthResponse.fromJson(data);
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  /// Calls GET /api/v1/auth/me.
  Future<UserModel> getCurrentUser() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('auth/me');

      final data = response.data;
      if (data == null) {
        throw const AppException('Сервер вернул пустой профиль пользователя');
      }

      return UserModel.fromJson(data);
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }
}
