import 'package:flutter/material.dart';

import 'package:stockcheck_mobile/core/theme/app_palette.dart';
import 'package:stockcheck_mobile/core/utils/formatters.dart';
import 'package:stockcheck_mobile/core/widgets/app_card.dart';
import 'package:stockcheck_mobile/core/widgets/icon_container.dart';
import 'package:stockcheck_mobile/core/widgets/section_header.dart';
import 'package:stockcheck_mobile/features/products/domain/models/inventory_stats.dart';
import 'package:stockcheck_mobile/features/products/domain/models/product_model.dart';
import 'package:stockcheck_mobile/features/sales/domain/models/sale_model.dart';
import 'package:stockcheck_mobile/features/sales/presentation/widgets/sale_row.dart';

typedef QuickAction = ({IconData icon, String label, VoidCallback onTap});

/// Contextual shortcuts in the banking "operations" style: round neutral
/// icon with a caption underneath.
class QuickActions extends StatelessWidget {
  const QuickActions({super.key, required this.actions});

  final List<QuickAction> actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
      child: Row(
        children: [
          for (final action in actions)
            Expanded(
              child: Semantics(
                button: true,
                label: action.label,
                excludeSemantics: true,
                child: InkResponse(
                  onTap: action.onTap,
                  radius: 44,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconContainer(icon: action.icon, size: 46, iconSize: 22),
                      const SizedBox(height: 8),
                      Text(
                        action.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelMedium,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Label/value rows in one card.
class TotalsList extends StatelessWidget {
  const TotalsList({super.key, required this.rows});

  final List<({String label, String value, Color? color})> rows;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return GroupedList(
      children: [
        for (final row in rows)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    row.label,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: p.textSecondary,
                    ),
                  ),
                ),
                Text(
                  row.value,
                  style: theme.textTheme.titleSmall?.copyWith(color: row.color),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Counts and a thin stock-health bar derived from the real product list.
class InventoryOverview extends StatelessWidget {
  const InventoryOverview({super.key, required this.stats, required this.showCost});

  final InventoryStats stats;

  /// Purchase value is owner-only information.
  final bool showCost;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);

    final segments = <({int count, Color color})>[
      (count: stats.inStock, color: p.success),
      (count: stats.lowStock, color: p.warning),
      (count: stats.outOfStock, color: p.error),
    ].where((s) => s.count > 0).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Склад'),
        const SizedBox(height: 8),
        AppCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IntrinsicHeight(
                child: Row(
                  children: [
                    _Stat(label: 'Позиций', value: formatCount(stats.positions)),
                    VerticalDivider(width: 24, color: p.border),
                    _Stat(label: 'Единиц', value: formatCount(stats.totalUnits)),
                    VerticalDivider(width: 24, color: p.border),
                    _Stat(
                      label: 'Нет в наличии',
                      value: formatCount(stats.outOfStock),
                      color: stats.outOfStock > 0 ? p.error : null,
                    ),
                  ],
                ),
              ),
              if (segments.isNotEmpty) ...[
                const SizedBox(height: 18),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: SizedBox(
                    height: 6,
                    child: Row(
                      children: [
                        for (final s in segments)
                          Expanded(flex: s.count, child: ColoredBox(color: s.color)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 16,
                  runSpacing: 4,
                  children: [
                    _LegendDot(color: p.success, label: 'В наличии ${stats.inStock}'),
                    _LegendDot(color: p.warning, label: 'Мало ${stats.lowStock}'),
                    _LegendDot(color: p.error, label: 'Нет ${stats.outOfStock}'),
                  ],
                ),
              ],
              if (showCost && stats.stockCost != null) ...[
                const SizedBox(height: 16),
                Divider(color: p.border),
                const SizedBox(height: 12),
                Text(
                  'Стоимость склада по закупке',
                  style: theme.textTheme.bodySmall?.copyWith(color: p.textSecondary),
                ),
                const SizedBox(height: 2),
                Text(formatDecimalMoney(stats.stockCost), style: theme.textTheme.titleLarge),
                if (stats.positionsWithoutCost > 0)
                  Text(
                    'Без учёта позиций без цены закупки: ${stats.positionsWithoutCost}',
                    style: theme.textTheme.labelSmall?.copyWith(color: p.textSecondary),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: theme.textTheme.headlineMedium?.copyWith(color: color),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(color: p.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(fontSize: 12, color: context.palette.textSecondary),
        ),
      ],
    );
  }
}

/// Out-of-stock and low-stock products (threshold: [ProductModel.isLowStock]).
class LowStockSection extends StatelessWidget {
  const LowStockSection({super.key, required this.products, required this.onSeeAll});

  final List<ProductModel> products;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    final attention = InventoryStats.attentionList(products);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: 'Требует внимания',
          actionLabel: attention.isEmpty ? null : 'Все товары',
          onAction: onSeeAll,
        ),
        const SizedBox(height: 8),
        if (attention.isEmpty)
          AppCard(
            child: Row(
              children: [
                Icon(Icons.check_circle_outline_rounded, color: p.success, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Все товары в достаточном количестве',
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          )
        else
          GroupedList(
            children: [
              for (final product in attention)
                ListRow(
                  title: product.name,
                  onTap: onSeeAll,
                  trailing: Text(
                    product.isOutOfStock ? 'Нет в наличии' : '${product.quantity} шт.',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: product.isOutOfStock ? p.error : p.warning,
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class RecentSalesSection extends StatelessWidget {
  const RecentSalesSection({
    super.key,
    required this.sales,
    required this.canViewProfit,
    required this.onSeeAll,
  });

  final List<SaleModel> sales;
  final bool canViewProfit;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    final recent = sales.take(5).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: 'Последние продажи',
          actionLabel: recent.isEmpty ? null : 'Все',
          onAction: onSeeAll,
        ),
        const SizedBox(height: 8),
        if (recent.isEmpty)
          Text(
            'Продаж пока нет',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: context.palette.textSecondary,
            ),
          )
        else
          GroupedList(
            children: [
              for (final sale in recent)
                SaleRow(sale: sale, canViewProfit: canViewProfit),
            ],
          ),
      ],
    );
  }
}
