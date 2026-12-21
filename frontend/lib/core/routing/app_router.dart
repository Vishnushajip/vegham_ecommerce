import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/admin/shell/admin_shell.dart';
import '../../features/auth/viewmodels/auth_viewmodel.dart';
import '../../features/auth/views/login_view.dart';
import '../../features/auth/views/register_owner_view.dart';
import '../../features/shop/shop_owner_shell.dart';
import '../../services/session/session_service.dart';
import '../widgets/loaders/app_loading.dart';

class _RouterRefreshNotifier extends ChangeNotifier {
  _RouterRefreshNotifier(Ref ref) {
    ref.listen<AuthState>(authProvider, (_, __) => notifyListeners());
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier(ref);
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/login',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final auth = ref.read(authProvider);
      final location = state.matchedLocation;

      if (auth.isInitializing) {
        return location == '/splash' ? null : '/splash';
      }

      if (!auth.isAuthenticated) {
        if (location == '/login' || location == '/register') {
          return null;
        }
        return '/login';
      }

      final targetHome = auth.user!.isAdmin ? '/admin' : '/shop';
      if (location == '/login' ||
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
      GoRoute(
        path: '/splash',
        builder: (_, __) => const Scaffold(
          body: AppLoading(
            mode: AppLoadingMode.fullScreen,
            label: 'Starting Vegham...',
          ),
        ),
      ),
      GoRoute(
        path: '/login',
        builder: (_, __) => const LoginView(),
      ),
      GoRoute(
        path: '/register',
        builder: (_, __) => const RegisterOwnerView(),
      ),
      GoRoute(
        path: '/admin',
        builder: (_, __) => const AdminShell(),
      ),
      GoRoute(
        path: '/shop',
        builder: (_, __) => const ShopOwnerShell(),
      ),
    ],
  );
});
