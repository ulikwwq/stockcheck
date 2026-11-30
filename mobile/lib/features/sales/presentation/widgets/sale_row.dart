import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:stockcheck_mobile/core/theme/app_palette.dart';
import 'package:stockcheck_mobile/core/utils/formatters.dart';
import 'package:stockcheck_mobile/core/widgets/app_card.dart';
import 'package:stockcheck_mobile/core/widgets/status_badge.dart';
import 'package:stockcheck_mobile/features/sales/domain/models/sale_model.dart';

/// One sale as a compact "transaction" row, meant to live in a [GroupedList].
class SaleRow extends StatelessWidget {
  const SaleRow({
    super.key,
    required this.sale,
    required this.canViewProfit,
    this.showDate = true,
  });

  final SaleModel sale;

  /// Only true for owners; sellers never see profit (the backend masks it too).
  final bool canViewProfit;

  /// When false only the time is shown (rows already grouped under a date).
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);

    final first = sale.items.isEmpty ? null : sale.items.first;
    final title = first == null
        ? 'Продажа'
        : sale.items.length > 1
        ? '${first.productName} и ещё ${sale.items.length - 1}'
        : '${first.productName} × ${first.quantity}';

    final when = showDate
        ? formatDateTime(sale.createdAt)
        : DateFormat('HH:mm').format(sale.createdAt);
    final subtitle = [
      when,
      if (sale.sellerName != null && sale.sellerName!.isNotEmpty) sale.sellerName!,
    ].join(' · ');

    final profit = canViewProfit && !sale.returned ? sale.totalProfit : null;

    return ListRow(
      title: title,
      subtitle: subtitle,
      trailing: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            sale.hasKnownTotal ? formatDecimalMoney(sale.totalAmount) : '—',
            style: theme.textTheme.titleSmall?.copyWith(
              decoration: sale.returned ? TextDecoration.lineThrough : null,
              color: sale.returned ? p.textSecondary : null,
            ),
          ),
          if (sale.returned)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: StatusBadge(label: 'Возврат', color: p.warning),
            )
          else if (profit != null)
            Text(
              '${profit.toDouble() >= 0 ? '+' : ''}${formatDecimalMoney(profit)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: profit.toDouble() >= 0 ? p.success : p.error,
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
    );
  }
}
