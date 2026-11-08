import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:stockcheck_mobile/core/state/load_state.dart';
import 'package:stockcheck_mobile/features/auth/domain/models/user_model.dart';
import 'package:stockcheck_mobile/features/dashboard/data/dashboard_repository_impl.dart';
import 'package:stockcheck_mobile/features/dashboard/domain/models/dashboard_models.dart';
import 'package:stockcheck_mobile/features/dashboard/domain/repositories/dashboard_repository.dart';

DashboardRepository _repo(Ref ref) => ref.read(dashboardRepositoryProvider);

/// Shop name for business users (not loaded for platform administrators).
class ShopNameController extends LoadNotifier<String?> {
  @override
  bool isEnabledFor(UserModel user) => !user.isSuperAdmin;

  @override
  Future<String?> fetch() => _repo(ref).getShopName();
}

class ProfitSummaryController extends LoadNotifier<ProfitSummary> {
  @override
  bool isEnabledFor(UserModel user) => user.isAdministrator;

  @override
  Future<ProfitSummary> fetch() => _repo(ref).getProfitSummary();
}

class DailyProfitController extends LoadNotifier<List<DailyProfit>> {
  @override
  bool isEnabledFor(UserModel user) => user.isAdministrator;

  @override
  Future<List<DailyProfit>> fetch() => _repo(ref).getDailyProfit();
}

class TenantsController extends LoadNotifier<List<TenantSummary>> {
  @override
  bool isEnabledFor(UserModel user) => user.isSuperAdmin;

  @override
  Future<List<TenantSummary>> fetch() => _repo(ref).getTenants();
}

final shopNameControllerProvider =
    NotifierProvider<ShopNameController, LoadState<String?>>(
      ShopNameController.new,
    );

final profitSummaryControllerProvider =
    NotifierProvider<ProfitSummaryController, LoadState<ProfitSummary>>(
      ProfitSummaryController.new,
    );

final dailyProfitControllerProvider =
    NotifierProvider<DailyProfitController, LoadState<List<DailyProfit>>>(
      DailyProfitController.new,
    );

final tenantsControllerProvider =
    NotifierProvider<TenantsController, LoadState<List<TenantSummary>>>(
      TenantsController.new,
    );
