import 'package:flutter/material.dart';

import 'package:stockcheck_mobile/core/theme/app_palette.dart';
import 'package:stockcheck_mobile/core/utils/formatters.dart';
import 'package:stockcheck_mobile/core/widgets/state_views.dart';
import 'package:stockcheck_mobile/features/auth/domain/models/user_model.dart';

/// Greeting, business identity and profile shortcut.
class DashboardHeader extends StatelessWidget {
  const DashboardHeader({
    super.key,
    required this.user,
    required this.onAvatarTap,
    this.identityLabel,
    this.identityLoading = false,
  });

  final UserModel user;
  final VoidCallback onAvatarTap;

  /// Shop name (or other identity line); hidden when null.
  final String? identityLabel;
  final bool identityLoading;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    final name = (user.firstName?.trim().isNotEmpty ?? false)
        ? user.firstName!.trim()
        : user.displayName;
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                greetingFor(DateTime.now()),
                style: theme.textTheme.bodySmall?.copyWith(color: p.textSecondary),
              ),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.headlineMedium,
              ),
              if (identityLoading) ...[
                const SizedBox(height: 6),
                const SkeletonBox(width: 120, height: 14, radius: 4),
              ] else if (identityLabel != null && identityLabel!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  identityLabel!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: p.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 12),
        Semantics(
          button: true,
          label: 'Профиль',
          excludeSemantics: true,
          child: InkResponse(
            onTap: onAvatarTap,
            radius: 28,
            child: Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: p.surfaceElevated,
                shape: BoxShape.circle,
              ),
              child: Text(initial, style: theme.textTheme.titleMedium),
            ),
          ),
        ),
      ],
    );
  }
}
