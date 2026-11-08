import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:stockcheck_mobile/core/errors/app_exception.dart';
import 'package:stockcheck_mobile/core/network/dio_provider.dart';
import 'package:stockcheck_mobile/features/dashboard/domain/models/dashboard_models.dart';

final dashboardRemoteDataSourceProvider = Provider<DashboardRemoteDataSource>((
  ref,
) {
  return DashboardRemoteDataSource(ref.watch(dioProvider));
});

class DashboardRemoteDataSource {
  const DashboardRemoteDataSource(this._dio);

  final Dio _dio;

  Future<String?> getShopName() async {
    try {
      final response = await _dio.get<List<dynamic>>('shops');
      final list = response.data ?? const [];
      if (list.isEmpty) return null;
      return (list.first as Map<String, dynamic>)['name'] as String?;
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<ProfitSummary> getProfitSummary() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('profit');
      return ProfitSummary.fromJson(response.data ?? const {});
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<List<DailyProfit>> getDailyProfit() async {
    try {
      final response = await _dio.get<List<dynamic>>('profit/daily');
      return (response.data ?? const [])
          .map((e) => DailyProfit.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<List<TenantSummary>> getTenants() async {
    try {
      final response = await _dio.get<List<dynamic>>('admin/tenants');
      return (response.data ?? const [])
          .map((e) => TenantSummary.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }
}
