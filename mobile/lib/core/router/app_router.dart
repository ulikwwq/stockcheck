import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/controllers/auth_controller.dart';
import '../../features/auth/presentation/controllers/auth_state.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/products/presentation/screens/products_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/sales/presentation/screens/sales_screen.dart';
import '../../features/sellers/presentation/screens/sellers_screen.dart';
import '../navigation/app_shell.dart';

/// Listenable that triggers GoRouter redirects whenever authentication status changes.
class AuthRouterNotifier extends ChangeNotifier {
  AuthRouterNotifier(this._ref) {
    _ref.listen<AuthState>(authControllerProvider, (previous, next) {
      if (previous?.status != next.status) {
        notifyListeners();
      }
    });
  }

  final Ref _ref;

  /// Redirect logic enforcing authentication guards.
  String? redirect(BuildContext context, GoRouterState state) {
    final authState = _ref.read(authControllerProvider);

    // Allow initial session restoration to complete before redirecting
    if (authState.status == AuthStatus.initial) {
      return null;
    }

    final isLoggingIn = state.matchedLocation == '/login';
    final isAuthenticated = authState.isAuthenticated;

    // Unauthenticated user attempting to access protected route
    if (!isAuthenticated) {
      return isLoggingIn ? null : '/login';
    }

    // Authenticated user attempting to access login screen
    if (isLoggingIn) {
      return '/';
    }

    // Role guard: sellers cannot open administrator screens by URL either.
    final user = authState.user;
    if (user != null && !canAccessLocation(user, state.matchedLocation)) {
      return '/';
    }

    return null;
  }
}

/// Provider for [AuthRouterNotifier].
final authRouterNotifierProvider = Provider<AuthRouterNotifier>((ref) {
  return AuthRouterNotifier(ref);
});

Page<void> _fadePage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 220),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(
        opacity: CurveTween(curve: Curves.easeOut).animate(animation),
        child: child,
      );
    },
  );
}

/// Provider for the application's [GoRouter] instance.
final appRouterProvider = Provider<GoRouter>((ref) {
  final notifier = ref.watch(authRouterNotifierProvider);

  return GoRouter(
    initialLocation: '/',
    refreshListenable: notifier,
    redirect: notifier.redirect,
    routes: [
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) =>
            AppShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: '/',
            name: 'home',
            pageBuilder: (context, state) =>
                _fadePage(state, const HomeScreen()),
          ),
          GoRoute(
            path: '/products',
            name: 'products',
            pageBuilder: (context, state) =>
                _fadePage(state, const ProductsScreen()),
          ),
          GoRoute(
            path: '/sales',
            name: 'sales',
            pageBuilder: (context, state) =>
                _fadePage(state, const SalesScreen()),
          ),
          GoRoute(
            path: '/sellers',
            name: 'sellers',
            pageBuilder: (context, state) =>
                _fadePage(state, const SellersScreen()),
          ),
          GoRoute(
            path: '/profile',
            name: 'profile',
            pageBuilder: (context, state) =>
                _fadePage(state, const ProfileScreen()),
          ),
        ],
      ),
    ],
  );
});
