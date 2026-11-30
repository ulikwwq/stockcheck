import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:stockcheck_mobile/core/theme/app_palette.dart';
import 'package:stockcheck_mobile/core/utils/formatters.dart';
import 'package:stockcheck_mobile/core/widgets/app_bottom_nav.dart';
import 'package:stockcheck_mobile/core/widgets/app_card.dart';
import 'package:stockcheck_mobile/core/widgets/state_views.dart';
import 'package:stockcheck_mobile/features/auth/presentation/controllers/auth_controller.dart';
import 'package:stockcheck_mobile/features/sales/domain/models/sale_model.dart';
import 'package:stockcheck_mobile/features/sales/presentation/controllers/sales_controller.dart';
import 'package:stockcheck_mobile/features/sales/presentation/widgets/sale_row.dart';

/// Read-only history of the business' sales (`GET /sales`), grouped by day.
class SalesScreen extends ConsumerWidget {
  const SalesScreen({super.key});

  static String _dayLabel(DateTime day) {
    final now = DateTime.now();
    if (isSameDay(day, now)) return 'Сегодня';
    if (isSameDay(day, now.subtract(const Duration(days: 1)))) return 'Вчера';
    return formatDate(day);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(salesControllerProvider);
    final controller = ref.read(salesControllerProvider.notifier);
    final user = ref.watch(authControllerProvider.select((s) => s.user));
    final canViewProfit = user?.isAdministrator ?? false;
    final p = context.palette;
    final theme = Theme.of(context);

    Widget body;
    if (state.hasData) {
      final sales = state.data;
      if (sales.isEmpty) {
        body = const _Scrollable(
          child: AppEmptyState(
            icon: Icons.receipt_long_outlined,
            title: 'Продаж пока нет',
            message: 'Здесь появятся оформленные продажи.',
          ),
        );
      } else {
        // Sales arrive newest first; keep that order and open a header per day.
        final groups = <(DateTime, List<SaleModel>)>[];
        for (final sale in sales) {
          final d = sale.createdAt;
          final day = DateTime(d.year, d.month, d.day);
          if (groups.isNotEmpty && groups.last.$1 == day) {
            groups.last.$2.add(sale);
          } else {
            groups.add((day, [sale]));
          }
        }
        body = ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 0, 20, kScreenBottomPadding),
          itemCount: groups.length,
          itemBuilder: (context, index) {
            final (day, items) = groups[index];
            return Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8, left: 2),
                    child: Text(
                      _dayLabel(day),
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: p.textSecondary,
                      ),
                    ),
                  ),
                  GroupedList(
                    children: [
                      for (final sale in items)
                        SaleRow(
                          sale: sale,
                          canViewProfit: canViewProfit,
                          showDate: false,
                        ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      }
    } else if (state.isFailure) {
      body = _Scrollable(
        child: AppErrorState(
          message: state.message ?? 'Не удалось загрузить продажи',
          onRetry: controller.load,
        ),
      );
    } else {
      body = ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 0, 20, kScreenBottomPadding),
        children: const [SkeletonBox(height: 320, radius: 14)],
      );
    }

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
            child: Text('Продажи', style: theme.textTheme.headlineLarge),
          ),
          Expanded(
            child: RefreshIndicator(onRefresh: controller.load, child: body),
          ),
        ],
      ),
    );
  }
}

class _Scrollable extends StatelessWidget {
  const _Scrollable({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(child: child),
        ),
      ),
    );
  }
}
