import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';

/// Represents a product returned by the backend `GET /api/v1/products` endpoint.
///
/// - [purchasePrice] is `null` for SELLER role (backend omits the value).
/// - [defaultSalePrice], [categoryId], [categoryName], [sku], [description],
///   and [imageUrl] can be `null`.
/// - [imageUrl] is a signed URL that expires after approximately one hour.
@immutable
class ProductModel {
  const ProductModel({
    required this.id,
    required this.shopId,
    required this.shopName,
    this.categoryId,
    this.categoryName,
    required this.name,
    this.sku,
    this.description,
    this.imageUrl,
    this.purchasePrice,
    this.defaultSalePrice,
    required this.quantity,
    required this.active,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String shopId;
  final String shopName;
  final String? categoryId;
  final String? categoryName;
  final String name;
  final String? sku;
  final String? description;
  final String? imageUrl;

  /// Purchase price — `null` when the authenticated user is a SELLER.
  final Decimal? purchasePrice;

  /// Default sale price — may be `null` if not configured.
  final Decimal? defaultSalePrice;

  final int quantity;
  final bool active;
  final DateTime createdAt;
  final DateTime updatedAt;

  // ---------------------------------------------------------------------------
  // Stock helpers
  // ---------------------------------------------------------------------------

  /// True when there is no stock available.
  bool get isOutOfStock => quantity == 0;

  /// True when stock is critically low (1–4 units).
  bool get isLowStock => quantity > 0 && quantity < 5;

  // ---------------------------------------------------------------------------
  // Serialisation
  // ---------------------------------------------------------------------------

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    Decimal? parseDecimal(dynamic value) {
      if (value == null) return null;
      return Decimal.parse(value.toString());
    }

    return ProductModel(
      id: json['id'] as String,
      shopId: json['shopId'] as String,
      shopName: (json['shopName'] as String?) ?? '',
      categoryId: json['categoryId'] as String?,
      categoryName: json['categoryName'] as String?,
      name: json['name'] as String,
      sku: json['sku'] as String?,
      description: json['description'] as String?,
      imageUrl: json['imageUrl'] as String?,
      purchasePrice: parseDecimal(json['purchasePrice']),
      defaultSalePrice: parseDecimal(json['defaultSalePrice']),
      quantity: (json['quantity'] as num).toInt(),
      active: json['active'] as bool? ?? true,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'shopId': shopId,
    'shopName': shopName,
    'categoryId': categoryId,
    'categoryName': categoryName,
    'name': name,
    'sku': sku,
    'description': description,
    'imageUrl': imageUrl,
    'purchasePrice': purchasePrice?.toString(),
    'defaultSalePrice': defaultSalePrice?.toString(),
    'quantity': quantity,
    'active': active,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  // ---------------------------------------------------------------------------
  // Equality
  // ---------------------------------------------------------------------------

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProductModel &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          shopId == other.shopId &&
          shopName == other.shopName &&
          categoryId == other.categoryId &&
          categoryName == other.categoryName &&
          name == other.name &&
          sku == other.sku &&
          description == other.description &&
          imageUrl == other.imageUrl &&
          purchasePrice == other.purchasePrice &&
          defaultSalePrice == other.defaultSalePrice &&
          quantity == other.quantity &&
          active == other.active &&
          createdAt == other.createdAt &&
          updatedAt == other.updatedAt;

  @override
  int get hashCode =>
      id.hashCode ^
      shopId.hashCode ^
      shopName.hashCode ^
      categoryId.hashCode ^
      categoryName.hashCode ^
      name.hashCode ^
      sku.hashCode ^
      description.hashCode ^
      imageUrl.hashCode ^
      purchasePrice.hashCode ^
      defaultSalePrice.hashCode ^
      quantity.hashCode ^
      active.hashCode ^
      createdAt.hashCode ^
      updatedAt.hashCode;
}
