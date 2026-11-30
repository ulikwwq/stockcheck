import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:stockcheck_mobile/core/theme/app_palette.dart';
import 'package:stockcheck_mobile/core/widgets/app_bottom_nav.dart';
import 'package:stockcheck_mobile/core/widgets/app_card.dart';
import 'package:stockcheck_mobile/core/widgets/status_badge.dart';
import 'package:stockcheck_mobile/features/auth/presentation/controllers/auth_controller.dart';
import 'package:stockcheck_mobile/features/dashboard/presentation/controllers/dashboard_controllers.dart';

String roleLabel(String role) => switch (role) {
  'ADMINISTRATOR' => 'Владелец',
  'SELLER' => 'Продавец',
  'SUPER_ADMIN' => 'Администратор платформы',
  _ => role,
};

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Выйти из аккаунта?'),
        content: const Text('Для продолжения работы потребуется войти снова.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Выйти'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(authControllerProvider.notifier).logout();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final p = context.palette;
    final user = ref.watch(authControllerProvider.select((s) => s.user));
    if (user == null) return const SizedBox.shrink();

    final shopName = user.isSuperAdmin
        ? null
        : ref.watch(shopNameControllerProvider).dataOrNullSafe;
    final initial = user.displayName.isNotEmpty
        ? user.displayName[0].toUpperCase()
        : '?';

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, kScreenBottomPadding),
        children: [
          Text('Профиль', style: theme.textTheme.headlineLarge),
          const SizedBox(height: 24),
          Row(
            children: [
              Container(
                width: 64,
                height: 64,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: p.surfaceElevated,
                  shape: BoxShape.circle,
                ),
                child: Text(initial, style: theme.textTheme.headlineMedium),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.displayName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '@${user.username}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: p.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final role in user.roles)
                          StatusBadge(label: roleLabel(role), color: p.textSecondary),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (shopName != null && shopName.isNotEmpty) ...[
            const SizedBox(height: 24),
            GroupedList(
              children: [
                ListRow(
                  title: 'Магазин',
                  trailing: Text(
                    shopName,
                    style: theme.textTheme.titleSmall?.copyWith(color: p.textSecondary),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 32),
          OutlinedButton.icon(
            onPressed: () => _confirmLogout(context, ref),
            icon: Icon(Icons.logout_rounded, color: p.error, size: 20),
            label: Text('Выйти из системы', style: TextStyle(color: p.error)),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: p.error.withValues(alpha: 0.4)),
            ),
          ),
        ],
      ),
    );
  }
}
