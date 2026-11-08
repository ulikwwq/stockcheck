import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:stockcheck_mobile/core/widgets/app_bottom_nav.dart';
import 'package:stockcheck_mobile/features/auth/domain/models/user_model.dart';
import 'package:stockcheck_mobile/features/auth/presentation/controllers/auth_controller.dart';

const _home = AppDestination(
  path: '/',
  label: 'Главная',
  icon: Icons.space_dashboard_outlined,
  selectedIcon: Icons.space_dashboard_rounded,
);
const _products = AppDestination(
  path: '/products',
  label: 'Товары',
  icon: Icons.inventory_2_outlined,
  selectedIcon: Icons.inventory_2_rounded,
);
const _sales = AppDestination(
  path: '/sales',
  label: 'Продажи',
  icon: Icons.receipt_long_outlined,
  selectedIcon: Icons.receipt_long_rounded,
);
const _sellers = AppDestination(
  path: '/sellers',
  label: 'Продавцы',
  icon: Icons.group_outlined,
  selectedIcon: Icons.group_rounded,
);
const _profile = AppDestination(
  path: '/profile',
  label: 'Профиль',
  icon: Icons.person_outline_rounded,
  selectedIcon: Icons.person_rounded,
);

/// Tabs available to [user]. Super admins have no business catalog or sales;
/// seller management is for business administrators only.
List<AppDestination> destinationsFor(UserModel user) {
  if (user.isSuperAdmin) return const [_home, _profile];
  if (user.isAdministrator) {
    return const [_home, _products, _sales, _sellers, _profile];
  }
  return const [_home, _products, _sales, _profile];
}

/// Whether [user] may open [location] (used by the router guard).
bool canAccessLocation(UserModel user, String location) {
  bool under(String path) => location == path || location.startsWith('$path/');
  if (under('/sellers')) return user.isAdministrator;
  if (under('/products') || under('/sales')) return !user.isSuperAdmin;
  return true;
}

/// Persistent authenticated layout hosting the floating navigation.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider.select((s) => s.user));
    if (user == null) return Scaffold(body: child);

    final destinations = destinationsFor(user);
    final index = destinations.indexWhere((d) => d.matches(location));
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    return Scaffold(
      body: child,
      bottomNavigationBar: keyboardOpen
          ? null
          : AppBottomNav(
              destinations: destinations,
              currentIndex: index < 0 ? 0 : index,
              onSelected: (i) {
                if (i != index) context.go(destinations[i].path);
              },
            ),
    );
  }
}
