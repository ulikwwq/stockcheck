import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:stockcheck_mobile/core/state/load_state.dart';
import 'package:stockcheck_mobile/core/theme/app_palette.dart';
import 'package:stockcheck_mobile/core/utils/formatters.dart';
import 'package:stockcheck_mobile/core/widgets/app_bottom_nav.dart';
import 'package:stockcheck_mobile/core/widgets/app_card.dart';
import 'package:stockcheck_mobile/core/widgets/fade_slide_in.dart';
import 'package:stockcheck_mobile/core/widgets/section_header.dart';
import 'package:stockcheck_mobile/core/widgets/state_views.dart';
import 'package:stockcheck_mobile/core/widgets/status_badge.dart';
import 'package:stockcheck_mobile/features/auth/domain/models/user_model.dart';
import 'package:stockcheck_mobile/features/auth/presentation/controllers/auth_controller.dart';
import 'package:stockcheck_mobile/features/auth/presentation/controllers/auth_state.dart';
import 'package:stockcheck_mobile/features/dashboard/domain/models/dashboard_models.dart';
import 'package:stockcheck_mobile/features/dashboard/presentation/controllers/dashboard_controllers.dart';
import 'package:stockcheck_mobile/features/home/presentation/widgets/dashboard_header.dart';
import 'package:stockcheck_mobile/features/home/presentation/widgets/dashboard_sections.dart';
import 'package:stockcheck_mobile/features/home/presentation/widgets/revenue_chart.dart';
import 'package:stockcheck_mobile/features/home/presentation/widgets/summary_card.dart';
import 'package:stockcheck_mobile/features/products/domain/models/inventory_stats.dart';
import 'package:stockcheck_mobile/features/products/domain/models/product_model.dart';
import 'package:stockcheck_mobile/features/products/presentation/controllers/products_controller.dart';
import 'package:stockcheck_mobile/features/products/presentation/controllers/products_state.dart';
import 'package:stockcheck_mobile/features/sales/domain/models/sale_model.dart';
import 'package:stockcheck_mobile/features/sales/presentation/controllers/sales_controller.dart';

/// Role-aware business dashboard (owner, seller, or platform administrator).
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authControllerProvider);
    final user = authState.user;

    // Session is still being resolved on startup.
    if (user == null || authState.status == AuthStatus.initial) {
      return const Center(child: CircularProgressIndicator());
    }

    return SafeArea(
      bottom: false,
      child: user.isSuperAdmin
          ? _SuperAdminDashboard(user: user)
          : _BusinessDashboard(user: user),
    );
  }
}

LoadState<List<ProductModel>> _productsAsLoadState(ProductsState s) {
  switch (s.status) {
    case ProductsStatus.loaded:
      return LoadState<List<ProductModel>>.success(s.allProducts);
    case ProductsStatus.error:
      return LoadState<List<ProductModel>>.failure(
        s.errorMessage ?? 'Не удалось загрузить товары',
      );
    case ProductsStatus.initial:
    case ProductsStatus.loading:
      return LoadState<List<ProductModel>>.loading();
  }
}

// ---------------------------------------------------------------------------
// Owner / seller
// ---------------------------------------------------------------------------

class _BusinessDashboard extends ConsumerWidget {
  const _BusinessDashboard({required this.user});

  final UserModel user;

  Future<void> _refresh(WidgetRef ref) {
    return Future.wait([
      ref.read(productsControllerProvider.notifier).refresh(),
      ref.read(salesControllerProvider.notifier).load(),
      ref.read(shopNameControllerProvider.notifier).load(),
      ref.read(profitSummaryControllerProvider.notifier).load(),
      ref.read(dailyProfitControllerProvider.notifier).load(),
    ]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOwner = user.isAdministrator;
    final products = _productsAsLoadState(ref.watch(productsControllerProvider));
    final sales = ref.watch(salesControllerProvider);
    final shop = ref.watch(shopNameControllerProvider);
    final summary = ref.watch(profitSummaryControllerProvider);
    final daily = ref.watch(dailyProfitControllerProvider);
    final productsNotifier = ref.read(productsControllerProvider.notifier);

    var section = 0;
    Widget animated(Widget child) => FadeSlideIn(index: section++, child: child);

    final actions = <QuickAction>[
      (
        icon: Icons.inventory_2_outlined,
        label: 'Товары',
        onTap: () => context.go('/products'),
      ),
      (
        icon: Icons.receipt_long_outlined,
        label: 'Продажи',
        onTap: () => context.go('/sales'),
      ),
      if (isOwner)
        (
          icon: Icons.group_outlined,
          label: 'Продавцы',
          onTap: () => context.go('/sellers'),
        ),
    ];

    return RefreshIndicator(
      onRefresh: () => _refresh(ref),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, kScreenBottomPadding),
        children: [
          animated(
            DashboardHeader(
              user: user,
              identityLabel: shop.dataOrNullSafe,
              identityLoading: shop.isLoading && !shop.hasData,
              onAvatarTap: () => context.go('/profile'),
            ),
          ),
          const SizedBox(height: 20),

          // Key figure
          animated(
            isOwner
                ? LoadStateView<List<DailyProfit>>(
                    state: daily,
                    loadingHeight: 170,
                    onRetry: ref.read(dailyProfitControllerProvider.notifier).load,
                    builder: (context, days) => _OwnerSummary(days: days),
                  )
                : LoadStateView<List<ProductModel>>(
                    state: products,
                    loadingHeight: 170,
                    onRetry: productsNotifier.loadProducts,
                    builder: (context, list) =>
                        _SellerSummary(stats: InventoryStats.from(list)),
                  ),
          ),
          const SizedBox(height: 12),
          animated(QuickActions(actions: actions)),

          if (isOwner) ...[
            if (daily.hasData && daily.data.isNotEmpty) ...[
              const SizedBox(height: 28),
              animated(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionHeader(title: 'Динамика по дням'),
                    const SizedBox(height: 8),
                    RevenueChart(days: daily.data),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 28),
            animated(
              LoadStateView<ProfitSummary>(
                state: summary,
                loadingHeight: 200,
                onRetry: ref.read(profitSummaryControllerProvider.notifier).load,
                builder: (context, data) => _OwnerTotals(summary: data),
              ),
            ),
          ],

          const SizedBox(height: 28),
          animated(
            LoadStateView<List<ProductModel>>(
              state: products,
              loadingHeight: 170,
              onRetry: productsNotifier.loadProducts,
              builder: (context, list) => InventoryOverview(
                stats: InventoryStats.from(list, includeCost: isOwner),
                showCost: isOwner,
              ),
            ),
          ),
          const SizedBox(height: 28),
          animated(
            LoadStateView<List<ProductModel>>(
              state: products,
              loadingHeight: 120,
              builder: (context, list) => LowStockSection(
                products: list,
                onSeeAll: () => context.go('/products'),
              ),
            ),
          ),
          const SizedBox(height: 28),
          animated(
            LoadStateView<List<SaleModel>>(
              state: sales,
              loadingHeight: 180,
              onRetry: ref.read(salesControllerProvider.notifier).load,
              builder: (context, list) => RecentSalesSection(
                sales: list,
                canViewProfit: isOwner,
                onSeeAll: () => context.go('/sales'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OwnerSummary extends StatelessWidget {
  const _OwnerSummary({required this.days});

  final List<DailyProfit> days;

  @override
  Widget build(BuildContext context) {
    if (days.isEmpty) {
      return const SummaryCard(
        label: 'Прибыль',
        value: '—',
        note: 'Данных о продажах пока нет',
      );
    }

    // Backend returns the most recent day first.
    final day = days.first;
    final p = context.palette;
    final profit = day.profit.toDouble();
    final isToday = isSameDay(day.date, DateTime.now());

    return SummaryCard(
      label: isToday ? 'Прибыль за сегодня' : 'Прибыль за ${formatDate(day.date)}',
      value: '${profit > 0 ? '+' : ''}${formatMoney(profit)}',
      valueColor: profit < 0 ? p.error : null,
      note: day.profitPartiallyUnavailable
          ? 'Для части товаров не указана цена закупки — прибыль по ним не рассчитана'
          : 'С учётом расходов',
      details: [
        (label: 'Выручка', value: formatDecimalMoney(day.revenue)),
        (label: 'Расходы', value: formatDecimalMoney(day.expenses)),
      ],
    );
  }
}

class _SellerSummary extends StatelessWidget {
  const _SellerSummary({required this.stats});

  final InventoryStats stats;

  @override
  Widget build(BuildContext context) {
    return SummaryCard(
      label: 'Товаров на складе',
      value: '${formatCount(stats.totalUnits)} шт.',
      details: [
        (label: 'Позиций', value: formatCount(stats.positions)),
        (label: 'Нет в наличии', value: formatCount(stats.outOfStock)),
      ],
    );
  }
}

class _OwnerTotals extends StatelessWidget {
  const _OwnerTotals({required this.summary});

  final ProfitSummary summary;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final profit = summary.totalProfit.toDouble();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Итоги'),
        Text(
          'Все продажи, без учёта возвратов',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: p.textSecondary,
          ),
        ),
        const SizedBox(height: 10),
        TotalsList(
          rows: [
            (
              label: 'Выручка',
              value: formatDecimalMoney(summary.totalRevenue),
              color: null,
            ),
            (
              label: 'Себестоимость',
              value: formatDecimalMoney(summary.totalCost),
              color: null,
            ),
            (
              label: 'Прибыль',
              value: formatDecimalMoney(summary.totalProfit),
              color: profit < 0 ? p.error : p.success,
            ),
            (
              label: 'Количество продаж',
              value: formatCount(summary.totalSalesCount),
              color: null,
            ),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Platform administrator
// ---------------------------------------------------------------------------

class _SuperAdminDashboard extends ConsumerWidget {
  const _SuperAdminDashboard({required this.user});

  final UserModel user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tenants = ref.watch(tenantsControllerProvider);
    final notifier = ref.read(tenantsControllerProvider.notifier);
    final p = context.palette;
    final theme = Theme.of(context);

    return RefreshIndicator(
      onRefresh: notifier.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, kScreenBottomPadding),
        children: [
          FadeSlideIn(
            child: DashboardHeader(
              user: user,
              onAvatarTap: () => context.go('/profile'),
            ),
          ),
          const SizedBox(height: 20),
          FadeSlideIn(
            index: 1,
            child: LoadStateView<List<TenantSummary>>(
              state: tenants,
              loadingHeight: 170,
              onRetry: notifier.load,
              builder: (context, list) {
                final active = list.where((t) => t.isActive).length;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SummaryCard(
                      label: 'Бизнесов на платформе',
                      value: formatCount(list.length),
                      details: [
                        (label: 'Активных', value: formatCount(active)),
                        (
                          label: 'Заблокированных',
                          value: formatCount(list.length - active),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    const SectionHeader(title: 'Бизнесы'),
                    const SizedBox(height: 8),
                    if (list.isEmpty)
                      Text(
                        'Бизнесов пока нет',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: p.textSecondary,
                        ),
                      )
                    else
                      GroupedList(
                        children: [
                          for (final tenant in list)
                            ListRow(
                              title: tenant.name,
                              subtitle: tenant.ownerUsername == null
                                  ? null
                                  : '@${tenant.ownerUsername}',
                              trailing: StatusBadge(
                                label: tenant.isActive
                                    ? 'Активен'
                                    : tenant.status == 'DELETED'
                                    ? 'Удалён'
                                    : 'Заблокирован',
                                color: tenant.isActive ? p.success : p.warning,
                              ),
                            ),
                        ],
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
