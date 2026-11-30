import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:stockcheck_mobile/core/errors/app_exception.dart';
import 'package:stockcheck_mobile/core/network/dio_provider.dart';
import 'package:stockcheck_mobile/features/products/domain/models/product_model.dart';

/// Remote data source for the products feature.
///
/// Calls `GET /api/v1/products` using the shared [Dio] instance which
/// automatically attaches the Bearer token via [AuthInterceptor].
class ProductRemoteDataSource {
  const ProductRemoteDataSource(this._dio);

  final Dio _dio;

  /// Fetches all active products for the authenticated tenant.
  Future<List<ProductModel>> getProducts() async {
    try {
      final response = await _dio.get<List<dynamic>>('products');
      final data = response.data ?? [];
      return data
          .map((e) => ProductModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }
}

/// Riverpod provider for [ProductRemoteDataSource].
final productRemoteDataSourceProvider = Provider<ProductRemoteDataSource>((
  ref,
) {
  final dio = ref.watch(dioProvider);
  return ProductRemoteDataSource(dio);
});
