import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:stockcheck_mobile/core/errors/app_exception.dart';
import 'package:stockcheck_mobile/features/auth/presentation/controllers/auth_controller.dart';
import 'package:stockcheck_mobile/features/products/data/product_repository_impl.dart';
import 'package:stockcheck_mobile/features/products/domain/repositories/product_repository.dart';
import 'package:stockcheck_mobile/features/products/presentation/controllers/products_state.dart';

/// Riverpod 3 [Notifier] managing the product catalog state.
///
/// Responsibilities:
/// - Fetching products from [ProductRepository].
/// - Local filtering by search query and category.
/// - Exposing refresh and filter controls to the UI.
class ProductsController extends Notifier<ProductsState> {
  int _generation = 0;

  @override
  ProductsState build() {
    _generation++;
    // Rebuild (and reset) whenever the signed-in user changes so one account
    // never sees another account's cached catalog (e.g. purchase prices).
    final userId = ref.watch(authControllerProvider.select((s) => s.user?.id));
    if (userId == null) return const ProductsState();

    // Trigger an initial load as soon as the provider is first read.
    Future.microtask(loadProducts);
    return const ProductsState();
  }

  ProductRepository get _repository => ref.read(productRepositoryProvider);

  // ---------------------------------------------------------------------------
  // Public API
  // ---------------------------------------------------------------------------

  /// Loads (or reloads) the product list from the remote API.
  ///
  /// When products are already on screen they stay visible during a refresh,
  /// and a failed refresh keeps them and only reports [ProductsState.errorMessage].
  Future<void> loadProducts() async {
    final generation = _generation;
    final hasData = state.allProducts.isNotEmpty;

    state = state.copyWith(
      status: hasData ? ProductsStatus.loaded : ProductsStatus.loading,
      errorMessage: null,
    );

    try {
      final products = await _repository.getProducts();
      if (!ref.mounted || generation != _generation) return;
      state = state.copyWith(
        status: ProductsStatus.loaded,
        allProducts: products,
        errorMessage: null,
      );
    } on AppException catch (e) {
      if (!ref.mounted || generation != _generation) return;
      _fail(e.message, hasData);
    } catch (e) {
      if (!ref.mounted || generation != _generation) return;
      _fail('Не удалось загрузить товары', hasData);
    }
  }

  void _fail(String message, bool hasData) {
    state = state.copyWith(
      status: hasData ? ProductsStatus.loaded : ProductsStatus.error,
      errorMessage: message,
    );
  }

  /// Refreshes the product list (alias for [loadProducts]).
  Future<void> refresh() => loadProducts();

  /// Updates the local search query filter.
  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  /// Updates the local category filter.
  ///
  /// Pass `null` to clear the filter (show all categories).
  void setCategoryFilter(String? categoryId) {
    state = state.copyWith(selectedCategoryId: categoryId);
  }

  /// Clears search text and category filter.
  void resetFilters() {
    state = state.copyWith(searchQuery: '', selectedCategoryId: null);
  }
}

/// Provider for [ProductsController].
final productsControllerProvider =
    NotifierProvider<ProductsController, ProductsState>(ProductsController.new);
