import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:stockcheck_mobile/features/dashboard/data/dashboard_remote_data_source.dart';
import 'package:stockcheck_mobile/features/dashboard/domain/models/dashboard_models.dart';
import 'package:stockcheck_mobile/features/dashboard/domain/repositories/dashboard_repository.dart';

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  return DashboardRepositoryImpl(ref.watch(dashboardRemoteDataSourceProvider));
});

class DashboardRepositoryImpl implements DashboardRepository {
  const DashboardRepositoryImpl(this._dataSource);

  final DashboardRemoteDataSource _dataSource;

  @override
  Future<String?> getShopName() => _dataSource.getShopName();

  @override
  Future<ProfitSummary> getProfitSummary() => _dataSource.getProfitSummary();

  @override
  Future<List<DailyProfit>> getDailyProfit() => _dataSource.getDailyProfit();

  @override
  Future<List<TenantSummary>> getTenants() => _dataSource.getTenants();
}
