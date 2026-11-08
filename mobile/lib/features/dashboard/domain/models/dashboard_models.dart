import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';

import 'package:stockcheck_mobile/core/utils/json_parsers.dart';

/// `GET /profit` (ADMINISTRATOR only). Excludes returned sales.
@immutable
class ProfitSummary {
  const ProfitSummary({
    required this.totalRevenue,
    required this.totalCost,
    required this.totalProfit,
    required this.totalSalesCount,
  });

  final Decimal totalRevenue;
  final Decimal totalCost;
  final Decimal totalProfit;
  final int totalSalesCount;

  factory ProfitSummary.fromJson(Map<String, dynamic> json) => ProfitSummary(
    totalRevenue: parseDecimal(json['totalRevenue']),
    totalCost: parseDecimal(json['totalCost']),
    totalProfit: parseDecimal(json['totalProfit']),
    totalSalesCount: (json['totalSalesCount'] as num?)?.toInt() ?? 0,
  );
}

/// One row of `GET /profit/daily` (ADMINISTRATOR only), profit already net of expenses.
@immutable
class DailyProfit {
  const DailyProfit({
    required this.date,
    required this.revenue,
    required this.cost,
    required this.expenses,
    required this.profit,
    required this.profitPartiallyUnavailable,
  });

  final DateTime date;
  final Decimal revenue;
  final Decimal cost;
  final Decimal expenses;
  final Decimal profit;
  final bool profitPartiallyUnavailable;

  factory DailyProfit.fromJson(Map<String, dynamic> json) => DailyProfit(
    date: parseDateTime(json['date']),
    revenue: parseDecimal(json['revenue']),
    cost: parseDecimal(json['cost']),
    expenses: parseDecimal(json['expenses']),
    profit: parseDecimal(json['profit']),
    profitPartiallyUnavailable:
        json['profitPartiallyUnavailable'] as bool? ?? false,
  );
}

/// One row of `GET /admin/tenants` (SUPER_ADMIN only).
@immutable
class TenantSummary {
  const TenantSummary({
    required this.id,
    required this.name,
    required this.status,
    this.ownerUsername,
  });

  final String id;
  final String name;

  /// ACTIVE, INACTIVE or DELETED.
  final String status;
  final String? ownerUsername;

  bool get isActive => status == 'ACTIVE';

  factory TenantSummary.fromJson(Map<String, dynamic> json) => TenantSummary(
    id: json['id'] as String,
    name: json['name'] as String,
    status: json['status'] as String? ?? 'ACTIVE',
    ownerUsername: json['ownerUsername'] as String?,
  );
}
