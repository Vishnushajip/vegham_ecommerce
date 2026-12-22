import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/admin/shell/admin_shell.dart';
import '../../features/auth/viewmodels/auth_viewmodel.dart';
import '../../features/auth/views/login_view.dart';
import '../../features/auth/views/register_owner_view.dart';
import '../../features/shop/shop_owner_shell.dart';
import '../../services/session/session_service.dart';
import '../widgets/loaders/app_splash.dart';

class _RouterRefreshNotifier extends ChangeNotifier {
  _RouterRefreshNotifier(Ref ref) {
    ref.listen<AuthState>(authProvider, (_, _) => notifyListeners());
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier(ref);
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/splash',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final auth = ref.read(authProvider);
      final location = state.matchedLocation;

      if (auth.isInitializing) {
        return location == '/splash' ? null : '/splash';
      }

      if (!auth.isAuthenticated) {
        if (location == '/login' ||
            location == '/admin/login' ||
            location == '/register') {
          return null;
        }
        if (location.startsWith('/admin')) {
          return '/admin/login';
        }
        return '/login';
      }

      final targetHome = auth.user!.isAdmin ? '/admin' : '/shop';
      if (location == '/login' ||
          location == '/admin/login' ||
          location == '/register' ||
          location == '/splash' ||
          location == '/') {
        return targetHome;
      }

      if (location.startsWith('/admin') && !auth.user!.isAdmin) {
        return '/shop';
      }
      if (location.startsWith('/shop') && auth.user!.isAdmin) {
        return '/admin';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const AppSplashView()),
      GoRoute(
        path: '/login',
        builder: (_, _) =>
            const AppFadeReveal(child: LoginView(isAdminPortal: false)),
      ),
      GoRoute(
        path: '/admin/login',
        builder: (_, _) =>
            const AppFadeReveal(child: LoginView(isAdminPortal: true)),
      ),
      GoRoute(
        path: '/register',
        builder: (_, _) => const AppFadeReveal(child: RegisterOwnerView()),
      ),
      GoRoute(
        path: '/admin',
        builder: (_, _) => const AppFadeReveal(
          child: _RoleGuard(requireAdmin: true, child: AdminShell()),
        ),
      ),
      GoRoute(
        path: '/shop',
        builder: (_, _) => const AppFadeReveal(
          child: _RoleGuard(requireAdmin: false, child: ShopOwnerShell()),
        ),
      ),
    ],
  );
});

class _RoleGuard extends ConsumerWidget {
  const _RoleGuard({required this.requireAdmin, required this.child});

  final bool requireAdmin;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    if (!auth.isAuthenticated) {
      return LoginView(isAdminPortal: requireAdmin);
    }
    if (requireAdmin && !auth.user!.isAdmin) {
      return const ShopOwnerShell();
    }
    if (!requireAdmin && auth.user!.isAdmin) {
      return const AdminShell();
    }
    return child;
  }
}
