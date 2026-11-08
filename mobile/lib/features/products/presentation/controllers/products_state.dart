import 'package:flutter/foundation.dart';

import 'package:stockcheck_mobile/features/products/domain/models/product_model.dart';

/// Loading status for the products feature.
enum ProductsStatus { initial, loading, loaded, error }

/// Immutable state for [ProductsController].
@immutable
class ProductsState {
  const ProductsState({
    this.status = ProductsStatus.initial,
    this.allProducts = const [],
    this.searchQuery = '',
    this.selectedCategoryId,
    this.errorMessage,
  });

  final ProductsStatus status;

  /// Full unfiltered product list fetched from the backend.
  final List<ProductModel> allProducts;

  /// Current text search query (matches product name and SKU/barcode).
  final String searchQuery;

  /// Currently selected category UUID, or `null` for "all categories".
  final String? selectedCategoryId;

  /// Human-readable error message when [status] is [ProductsStatus.error].
  final String? errorMessage;

  // ---------------------------------------------------------------------------
  // Derived state
  // ---------------------------------------------------------------------------

  /// Products after applying the local search and category filters.
  List<ProductModel> get filteredProducts {
    var products = allProducts;

    // Category filter
    if (selectedCategoryId != null) {
      products = products
          .where((p) => p.categoryId == selectedCategoryId)
          .toList();
    }

    // Text search — matches name (case-insensitive) or SKU (contains)
    final q = searchQuery.trim().toLowerCase();
    if (q.isNotEmpty) {
      products = products.where((p) {
        final nameMatch = p.name.toLowerCase().contains(q);
        final skuMatch = p.sku?.toLowerCase().contains(q) ?? false;
        return nameMatch || skuMatch;
      }).toList();
    }

    return products;
  }

  /// Unique categories extracted from the full product list, sorted by name.
  List<({String id, String name})> get availableCategories {
    final seen = <String>{};
    final categories = <({String id, String name})>[];

    for (final product in allProducts) {
      if (product.categoryId != null &&
          product.categoryName != null &&
          seen.add(product.categoryId!)) {
        categories.add((id: product.categoryId!, name: product.categoryName!));
      }
    }

    categories.sort((a, b) => a.name.compareTo(b.name));
    return categories;
  }

  bool get isLoading => status == ProductsStatus.loading;
  bool get hasError => status == ProductsStatus.error;
  bool get isLoaded => status == ProductsStatus.loaded;

  // ---------------------------------------------------------------------------
  // copyWith
  // ---------------------------------------------------------------------------

  ProductsState copyWith({
    ProductsStatus? status,
    List<ProductModel>? allProducts,
    String? searchQuery,
    Object? selectedCategoryId = _sentinel,
    Object? errorMessage = _sentinel,
  }) {
    return ProductsState(
      status: status ?? this.status,
      allProducts: allProducts ?? this.allProducts,
      searchQuery: searchQuery ?? this.searchQuery,
      selectedCategoryId: selectedCategoryId == _sentinel
          ? this.selectedCategoryId
          : selectedCategoryId as String?,
      errorMessage: errorMessage == _sentinel
          ? this.errorMessage
          : errorMessage as String?,
    );
  }
}

/// Sentinel object used by [ProductsState.copyWith] to distinguish between
/// an explicit `null` and an omitted argument.
const Object _sentinel = Object();
