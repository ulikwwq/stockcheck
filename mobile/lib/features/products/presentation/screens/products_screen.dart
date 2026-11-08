import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:stockcheck_mobile/core/theme/app_palette.dart';
import 'package:stockcheck_mobile/core/widgets/app_bottom_nav.dart';
import 'package:stockcheck_mobile/core/widgets/primary_button.dart';
import 'package:stockcheck_mobile/core/widgets/state_views.dart';
import 'package:stockcheck_mobile/features/products/presentation/controllers/products_controller.dart';
import 'package:stockcheck_mobile/features/products/presentation/controllers/products_state.dart';
import 'package:stockcheck_mobile/features/products/presentation/widgets/product_card.dart';

/// Product catalog screen.
///
/// Displays a searchable, category-filterable list of product cards.
/// All filtering is performed locally — the backend has no search or filter API.
class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({super.key});

  @override
  ConsumerState<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends ConsumerState<ProductsScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Restore the visible text if filters survived a tab switch.
    _searchController.text = ref.read(productsControllerProvider).searchQuery;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(productsControllerProvider);
    final controller = ref.read(productsControllerProvider.notifier);
    final p = context.palette;
    final theme = Theme.of(context);

    // A failed refresh keeps the list; tell the user instead of replacing it.
    ref.listen<ProductsState>(productsControllerProvider, (previous, next) {
      if (next.isLoaded &&
          next.errorMessage != null &&
          next.errorMessage != previous?.errorMessage) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(next.errorMessage!)));
      }
    });

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ──────────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
            child: Row(
              children: [
                Expanded(child: Text('Товары', style: theme.textTheme.headlineLarge)),
                if (state.isLoaded)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: p.surfaceElevated,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${state.filteredProducts.length}',
                      style: theme.textTheme.labelLarge?.copyWith(color: p.textSecondary),
                    ),
                  ),
              ],
            ),
          ),

          // ── Search ──────────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: ValueListenableBuilder<TextEditingValue>(
              valueListenable: _searchController,
              builder: (context, value, _) => TextField(
                controller: _searchController,
                textInputAction: TextInputAction.search,
                onChanged: controller.setSearchQuery,
                decoration: InputDecoration(
                  hintText: 'Поиск по названию или артикулу',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: value.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close_rounded),
                          tooltip: 'Очистить поиск',
                          onPressed: () {
                            _searchController.clear();
                            controller.setSearchQuery('');
                          },
                        ),
                ),
              ),
            ),
          ),

          // ── Category chips ──────────────────────────────────────────────
          if (state.isLoaded && state.availableCategories.isNotEmpty)
            _CategoryFilterBar(
              categories: state.availableCategories,
              selectedCategoryId: state.selectedCategoryId,
              onSelectCategory: controller.setCategoryFilter,
            )
          else
            const SizedBox(height: 12),

          // ── Content ─────────────────────────────────────────────────────
          Expanded(
            child: switch (state.status) {
              ProductsStatus.initial || ProductsStatus.loading =>
                const _ProductSkeletons(),
              ProductsStatus.error => _RefreshableCenter(
                onRefresh: controller.refresh,
                child: AppErrorState(
                  message: state.errorMessage ?? 'Неизвестная ошибка',
                  onRetry: controller.loadProducts,
                ),
              ),
              ProductsStatus.loaded => _ProductList(
                state: state,
                onRefresh: controller.refresh,
                onResetFilters: () {
                  _searchController.clear();
                  controller.resetFilters();
                },
              ),
            },
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Category chips
// ---------------------------------------------------------------------------

class _CategoryFilterBar extends StatelessWidget {
  const _CategoryFilterBar({
    required this.categories,
    required this.selectedCategoryId,
    required this.onSelectCategory,
  });

  final List<({String id, String name})> categories;
  final String? selectedCategoryId;
  final void Function(String? categoryId) onSelectCategory;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 60,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        scrollDirection: Axis.horizontal,
        children: [
          _CategoryChip(
            label: 'Все',
            selected: selectedCategoryId == null,
            onTap: () => onSelectCategory(null),
          ),
          for (final cat in categories)
            _CategoryChip(
              label: cat.name,
              selected: selectedCategoryId == cat.id,
              onTap: () =>
                  onSelectCategory(selectedCategoryId == cat.id ? null : cat.id),
            ),
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        excludeSemantics: true,
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            alignment: Alignment.center,
            constraints: const BoxConstraints(minHeight: 40),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: selected ? p.textPrimary : p.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: selected ? p.textPrimary : p.border),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: selected ? p.surface : p.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// List / loading / empty
// ---------------------------------------------------------------------------

class _ProductList extends StatelessWidget {
  const _ProductList({
    required this.state,
    required this.onRefresh,
    required this.onResetFilters,
  });

  final ProductsState state;
  final Future<void> Function() onRefresh;
  final VoidCallback onResetFilters;

  @override
  Widget build(BuildContext context) {
    final products = state.filteredProducts;

    if (products.isEmpty) {
      final noProductsAtAll = state.allProducts.isEmpty;
      return _RefreshableCenter(
        onRefresh: onRefresh,
        child: AppEmptyState(
          icon: noProductsAtAll
              ? Icons.inventory_2_outlined
              : Icons.search_off_rounded,
          title: noProductsAtAll ? 'Товаров пока нет' : 'Ничего не найдено',
          message: noProductsAtAll
              ? 'Каталог магазина пока пуст.'
              : 'Попробуйте изменить поисковый запрос или фильтр.',
          action: noProductsAtAll
              ? null
              : PrimaryButton(
                  label: 'Сбросить фильтры',
                  expanded: false,
                  onPressed: onResetFilters,
                ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(20, 4, 20, kScreenBottomPadding),
        itemCount: products.length,
        separatorBuilder: (context, index) => const SizedBox(height: 8),
        itemBuilder: (context, index) =>
            ProductCard(key: ValueKey(products[index].id), product: products[index]),
      ),
    );
  }
}

class _ProductSkeletons extends StatelessWidget {
  const _ProductSkeletons();

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 4, 20, kScreenBottomPadding),
      itemCount: 6,
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemBuilder: (context, index) => const SkeletonBox(height: 88, radius: 14),
    );
  }
}

/// Centers [child] inside a pull-to-refresh friendly scroll view.
class _RefreshableCenter extends StatelessWidget {
  const _RefreshableCenter({required this.child, required this.onRefresh});

  final Widget child;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}
