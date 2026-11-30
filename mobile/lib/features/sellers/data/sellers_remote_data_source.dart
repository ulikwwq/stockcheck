import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:stockcheck_mobile/core/errors/app_exception.dart';
import 'package:stockcheck_mobile/core/network/dio_provider.dart';
import 'package:stockcheck_mobile/features/sellers/domain/models/seller_model.dart';

final sellersRemoteDataSourceProvider = Provider<SellersRemoteDataSource>((ref) {
  return SellersRemoteDataSource(ref.watch(dioProvider));
});

class SellersRemoteDataSource {
  const SellersRemoteDataSource(this._dio);

  final Dio _dio;

  Future<T> _guard<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  SellerModel _seller(Response<Map<String, dynamic>> response) =>
      SellerModel.fromJson(response.data ?? const {});

  Future<List<SellerModel>> getSellers() => _guard(() async {
    final response = await _dio.get<List<dynamic>>('sellers');
    return (response.data ?? const [])
        .map((e) => SellerModel.fromJson(e as Map<String, dynamic>))
        .toList();
  });

  Future<SellerModel> createSeller({
    required String username,
    required String password,
    String? firstName,
    String? lastName,
  }) => _guard(() async {
    final response = await _dio.post<Map<String, dynamic>>(
      'sellers',
      data: {
        'username': username.trim(),
        'password': password,
        if (firstName != null && firstName.trim().isNotEmpty)
          'firstName': firstName.trim(),
        if (lastName != null && lastName.trim().isNotEmpty)
          'lastName': lastName.trim(),
      },
    );
    return _seller(response);
  });

  Future<SellerModel> updateSeller(
    String id, {
    String? firstName,
    String? lastName,
    String? newPassword,
  }) => _guard(() async {
    final response = await _dio.put<Map<String, dynamic>>(
      'sellers/$id',
      data: {
        if (firstName != null) 'firstName': firstName.trim(),
        if (lastName != null) 'lastName': lastName.trim(),
        if (newPassword != null) 'newPassword': newPassword,
      },
    );
    return _seller(response);
  });

  Future<SellerModel> setSellerActive(String id, {required bool active}) =>
      _guard(() async {
        final response = await _dio.patch<Map<String, dynamic>>(
          'sellers/$id/${active ? 'activate' : 'deactivate'}',
        );
        return _seller(response);
      });
}
