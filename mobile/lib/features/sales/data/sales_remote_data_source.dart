import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:stockcheck_mobile/core/errors/app_exception.dart';
import 'package:stockcheck_mobile/core/network/dio_provider.dart';
import 'package:stockcheck_mobile/features/sales/domain/models/sale_model.dart';

final salesRemoteDataSourceProvider = Provider<SalesRemoteDataSource>((ref) {
  return SalesRemoteDataSource(ref.watch(dioProvider));
});

class SalesRemoteDataSource {
  const SalesRemoteDataSource(this._dio);

  final Dio _dio;

  Future<List<SaleModel>> getSales() async {
    try {
      final response = await _dio.get<List<dynamic>>('sales');
      final sales = (response.data ?? const [])
          .map((e) => SaleModel.fromJson(e as Map<String, dynamic>))
          .toList();
      sales.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return sales;
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }
}
