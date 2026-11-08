import 'package:stockcheck_mobile/features/dashboard/domain/models/dashboard_models.dart';

abstract class DashboardRepository {
  /// Name of the business' shop (`GET /shops`, available to all roles).
  Future<String?> getShopName();

  /// ADMINISTRATOR only.
  Future<ProfitSummary> getProfitSummary();

  /// ADMINISTRATOR only. Most recent day first.
  Future<List<DailyProfit>> getDailyProfit();

  /// SUPER_ADMIN only.
  Future<List<TenantSummary>> getTenants();
}
