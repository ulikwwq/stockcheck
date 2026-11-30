import 'package:decimal/decimal.dart';

import 'package:stockcheck_mobile/features/products/domain/models/product_model.dart';

/// Inventory figures derived from the real product list (no extra API calls).
class InventoryStats {
  const InventoryStats({
    required this.positions,
    required this.totalUnits,
    required this.inStock,
    required this.lowStock,
    required this.outOfStock,
    this.stockCost,
    this.positionsWithoutCost = 0,
  });

  final int positions;
  final int totalUnits;
  final int inStock;
  final int lowStock;
  final int outOfStock;

  /// Purchase value of the stock; `null` unless requested and at least one
  /// product has a purchase price.
  final Decimal? stockCost;
  final int positionsWithoutCost;

  factory InventoryStats.from(
    List<ProductModel> products, {
    bool includeCost = false,
  }) {
    var units = 0;
    var low = 0;
    var out = 0;
    var healthy = 0;
    Decimal? cost;
    var withoutCost = 0;

    for (final product in products) {
      units += product.quantity;
      if (product.isOutOfStock) {
        out++;
      } else if (product.isLowStock) {
        low++;
      } else {
        healthy++;
      }

      if (includeCost) {
        final price = product.purchasePrice;
        if (price == null) {
          withoutCost++;
        } else {
          cost = (cost ?? Decimal.zero) + price * Decimal.fromInt(product.quantity);
        }
      }
    }

    return InventoryStats(
      positions: products.length,
      totalUnits: units,
      inStock: healthy,
      lowStock: low,
      outOfStock: out,
      stockCost: cost,
      positionsWithoutCost: withoutCost,
    );
  }

  /// Out-of-stock first, then the lowest remaining quantity.
  static List<ProductModel> attentionList(
    List<ProductModel> products, {
    int limit = 5,
  }) {
    final list = products.where((p) => p.isOutOfStock || p.isLowStock).toList()
      ..sort((a, b) {
        final byQty = a.quantity.compareTo(b.quantity);
        return byQty != 0 ? byQty : a.name.compareTo(b.name);
      });
    return list.take(limit).toList();
  }
}
