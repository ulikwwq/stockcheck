import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';

import 'package:stockcheck_mobile/core/utils/json_parsers.dart';

/// Line of a sale. [purchasePrice] and [profit] are `null` for SELLER callers
/// (the backend masks them) and when the product had no purchase price.
@immutable
class SaleItemModel {
  const SaleItemModel({
    required this.id,
    required this.productName,
    required this.quantity,
    this.purchasePrice,
    this.salePrice,
    this.profit,
  });

  final String id;
  final String productName;
  final int quantity;
  final Decimal? purchasePrice;
  final Decimal? salePrice;
  final Decimal? profit;

  factory SaleItemModel.fromJson(Map<String, dynamic> json) => SaleItemModel(
    id: json['id'] as String,
    productName: (json['productName'] as String?) ?? 'Товар',
    quantity: (json['quantity'] as num?)?.toInt() ?? 0,
    purchasePrice: parseDecimalOrNull(json['purchasePrice']),
    salePrice: parseDecimalOrNull(json['salePrice']),
    profit: parseDecimalOrNull(json['profit']),
  );
}

/// A completed sale from `GET /sales`.
@immutable
class SaleModel {
  const SaleModel({
    required this.id,
    this.sellerName,
    required this.totalAmount,
    required this.returned,
    required this.items,
    required this.createdAt,
  });

  final String id;
  final String? sellerName;
  final Decimal totalAmount;
  final bool returned;
  final List<SaleItemModel> items;
  final DateTime createdAt;

  /// False when every line was sold without a known price (total is not 0, it is unknown).
  bool get hasKnownTotal =>
      items.isEmpty || items.any((item) => item.salePrice != null);

  /// Sum of line profits, or `null` if any line has an unknown/hidden profit.
  Decimal? get totalProfit {
    if (items.isEmpty || items.any((item) => item.profit == null)) return null;
    return items.fold<Decimal>(Decimal.zero, (sum, item) => sum + item.profit!);
  }

  factory SaleModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    return SaleModel(
      id: json['id'] as String,
      sellerName: json['sellerName'] as String?,
      totalAmount: parseDecimal(json['totalAmount']),
      returned: json['returned'] as bool? ?? false,
      items: rawItems is List
          ? rawItems
                .map((e) => SaleItemModel.fromJson(e as Map<String, dynamic>))
                .toList()
          : const [],
      createdAt: parseDateTime(json['createdAt']),
    );
  }
}
