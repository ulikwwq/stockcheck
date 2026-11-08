import 'package:flutter/material.dart';

import 'package:stockcheck_mobile/core/theme/app_palette.dart';
import 'package:stockcheck_mobile/core/widgets/app_card.dart';

/// The single key figure of the screen, with up to three supporting values
/// separated by hairlines. Flat surface — no gradient, no shadow.
class SummaryCard extends StatelessWidget {
  const SummaryCard({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
    this.note,
    this.details = const [],
  });

  final String label;
  final String value;
  final Color? valueColor;
  final String? note;
  final List<({String label, String value})> details;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);

    return AppCard(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(color: p.textSecondary),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: theme.textTheme.displayLarge?.copyWith(color: valueColor),
            ),
          ),
          if (note != null) ...[
            const SizedBox(height: 4),
            Text(
              note!,
              style: theme.textTheme.bodySmall?.copyWith(color: p.textSecondary),
            ),
          ],
          if (details.isNotEmpty) ...[
            const SizedBox(height: 16),
            Divider(color: p.border),
            const SizedBox(height: 12),
            IntrinsicHeight(
              child: Row(
                children: [
                  for (var i = 0; i < details.length; i++) ...[
                    if (i > 0) ...[
                      VerticalDivider(width: 24, color: p.border),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            details[i].label,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: p.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              details[i].value,
                              style: theme.textTheme.titleMedium,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
