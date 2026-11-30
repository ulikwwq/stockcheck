import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:stockcheck_mobile/core/theme/app_palette.dart';
import 'package:stockcheck_mobile/core/utils/formatters.dart';
import 'package:stockcheck_mobile/core/widgets/app_card.dart';
import 'package:stockcheck_mobile/features/dashboard/domain/models/dashboard_models.dart';

/// Revenue for the most recent days (`GET /profit/daily`, newest first).
/// One neutral series; the latest day is highlighted with the accent.
class RevenueChart extends StatelessWidget {
  const RevenueChart({super.key, required this.days});

  final List<DailyProfit> days;

  static const double _barAreaHeight = 112;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    final shown = days.take(7).toList().reversed.toList();
    final maxValue = shown.fold<double>(
      0,
      (m, d) => math.max(m, d.revenue.toDouble()),
    );
    final total = shown.fold<double>(0, (sum, d) => sum + d.revenue.toDouble());

    return AppCard(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
      child: Semantics(
        label: 'График выручки по дням',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Выручка за ${shown.length} дн.',
              style: theme.textTheme.bodyMedium?.copyWith(color: p.textSecondary),
            ),
            const SizedBox(height: 4),
            Text(formatMoney(total), style: theme.textTheme.headlineMedium),
            const SizedBox(height: 20),
            SizedBox(
              height: _barAreaHeight + 24,
              child: Stack(
                children: [
                  // Faint guide lines (top, middle, baseline).
                  for (final fraction in const [0.0, 0.5, 1.0])
                    Positioned(
                      left: 0,
                      right: 0,
                      top: fraction * _barAreaHeight,
                      child: Divider(height: 1, color: p.border),
                    ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var i = 0; i < shown.length; i++)
                        Expanded(
                          child: _DayBar(
                            day: shown[i],
                            maxValue: maxValue,
                            highlighted: i == shown.length - 1,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DayBar extends StatelessWidget {
  const _DayBar({
    required this.day,
    required this.maxValue,
    required this.highlighted,
  });

  final DailyProfit day;
  final double maxValue;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final value = day.revenue.toDouble();
    final target = maxValue <= 0
        ? 2.0
        : math.max(2.0, value / maxValue * RevenueChart._barAreaHeight);

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        SizedBox(
          height: RevenueChart._barAreaHeight,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: target),
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOutCubic,
              builder: (context, height, _) => Container(
                width: 14,
                height: height,
                decoration: BoxDecoration(
                  color: highlighted
                      ? p.primary
                      : p.textSecondary.withValues(alpha: 0.28),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(3),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            formatShortDate(day.date),
            style: TextStyle(
              fontSize: 10,
              fontWeight: highlighted ? FontWeight.w700 : FontWeight.w500,
              color: highlighted ? p.textPrimary : p.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}
