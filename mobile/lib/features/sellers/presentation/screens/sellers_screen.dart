import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:stockcheck_mobile/core/theme/app_palette.dart';
import 'package:stockcheck_mobile/core/widgets/app_bottom_nav.dart';
import 'package:stockcheck_mobile/core/widgets/app_card.dart';
import 'package:stockcheck_mobile/core/widgets/primary_button.dart';
import 'package:stockcheck_mobile/core/widgets/state_views.dart';
import 'package:stockcheck_mobile/core/widgets/status_badge.dart';
import 'package:stockcheck_mobile/features/sellers/domain/models/seller_model.dart';
import 'package:stockcheck_mobile/features/sellers/presentation/controllers/sellers_controller.dart';
import 'package:stockcheck_mobile/features/sellers/presentation/widgets/seller_sheets.dart';

/// Seller management (ADMINISTRATOR only — enforced by the router guard,
/// the navigation, the backend, and by the controller never loading otherwise).
class SellersScreen extends ConsumerStatefulWidget {
  const SellersScreen({super.key});

  @override
  ConsumerState<SellersScreen> createState() => _SellersScreenState();
}

class _SellersScreenState extends ConsumerState<SellersScreen> {
  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _create() async {
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const CreateSellerSheet(),
    );
    if (created == true && mounted) _toast('Продавец добавлен');
  }

  Future<void> _openDetail(SellerModel seller) async {
    final action = await showModalBottomSheet<SellerAction>(
      context: context,
      builder: (_) => SellerDetailSheet(seller: seller),
    );
    if (action == null || !mounted) return;

    switch (action) {
      case SellerAction.edit:
        {
        final saved = await showModalBottomSheet<bool>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          builder: (_) => EditSellerSheet(seller: seller),
        );
        if (saved == true && mounted) _toast('Данные сохранены');
        }
      case SellerAction.password:
        {
        final saved = await showModalBottomSheet<bool>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          builder: (_) => ChangePasswordSheet(seller: seller),
        );
        if (saved == true && mounted) _toast('Пароль изменён');
        }
      case SellerAction.deactivate:
        await _confirmDeactivate(seller);
      case SellerAction.activate:
        await _setActive(seller, true);
    }
  }

  Future<void> _confirmDeactivate(SellerModel seller) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Деактивировать продавца?'),
        content: Text(
          '«${seller.displayName}» не сможет войти в приложение заново. '
          'Данные и история продаж сохранятся, продавца можно активировать снова.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Да, деактивировать'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) await _setActive(seller, false);
  }

  Future<void> _setActive(SellerModel seller, bool active) async {
    final error = await ref
        .read(sellersControllerProvider.notifier)
        .setActive(seller.id, active: active);
    if (!mounted) return;
    _toast(
      error ?? (active ? 'Продавец активирован' : 'Продавец деактивирован'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(sellersControllerProvider);
    final controller = ref.read(sellersControllerProvider.notifier);
    final theme = Theme.of(context);
    final p = context.palette;

    Widget body;
    if (state.hasData) {
      final sellers = [...state.data]
        ..sort((a, b) {
          if (a.active != b.active) return a.active ? -1 : 1;
          return a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase());
        });

      body = sellers.isEmpty
          ? _Scrollable(
              child: AppEmptyState(
                icon: Icons.group_outlined,
                title: 'Продавцов пока нет',
                message:
                    'Создайте учётную запись, чтобы сотрудник мог оформлять продажи.',
                action: PrimaryButton(
                  label: 'Создать продавца',
                  expanded: false,
                  onPressed: _create,
                ),
              ),
            )
          : ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 4, 20, kScreenBottomPadding),
              children: [
                GroupedList(
                  children: [
                    for (final seller in sellers)
                      ListRow(
                        leading: _Avatar(seller: seller),
                        title: seller.displayName,
                        subtitle: '@${seller.username}',
                        trailing: StatusBadge(
                          label: seller.active ? 'Активен' : 'Отключён',
                          color: seller.active ? p.success : p.warning,
                        ),
                        onTap: () => _openDetail(seller),
                      ),
                  ],
                ),
              ],
            );
    } else if (state.isFailure) {
      body = _Scrollable(
        child: AppErrorState(
          message: state.message ?? 'Не удалось загрузить продавцов',
          onRetry: controller.load,
        ),
      );
    } else {
      body = ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 4, 20, kScreenBottomPadding),
        children: const [SkeletonBox(height: 260, radius: 14)],
      );
    }

    final activeCount = state.hasData ? state.data.where((s) => s.active).length : 0;

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Продавцы', style: theme.textTheme.headlineLarge),
                      if (state.hasData && state.data.isNotEmpty)
                        Text(
                          'Активных: $activeCount из ${state.data.length}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: p.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
                PrimaryButton(
                  label: 'Добавить',
                  icon: Icons.add_rounded,
                  expanded: false,
                  onPressed: _create,
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(onRefresh: controller.load, child: body),
          ),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.seller});

  final SellerModel seller;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: p.surfaceElevated, shape: BoxShape.circle),
      child: Text(
        seller.initial,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          color: seller.active ? p.textPrimary : p.textSecondary,
        ),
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
