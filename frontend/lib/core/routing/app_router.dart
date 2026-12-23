import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/admin/analytics/views/admin_analytics_view.dart';
import '../../features/admin/dashboard/admin_dashboard_view.dart';
import '../../features/admin/shell/admin_shell.dart';
import '../../features/admin/shops/views/admin_shop_detail_view.dart';
import '../../features/admin/shops/views/admin_shop_products_view.dart';
import '../../features/admin/shops/views/admin_shops_view.dart';
import '../../features/admin/team/views/admin_team_view.dart';
import '../../features/auth/viewmodels/auth_viewmodel.dart';
import '../../features/auth/views/force_password_change_view.dart';
import '../../features/auth/views/login_view.dart';
import '../../features/auth/views/register_owner_view.dart';
import '../../features/shared/models/domain_models.dart';
import '../../features/shared/views/no_access_view.dart';
import '../../features/shop/analytics/shop_analytics_view.dart';
import '../../features/shop/customers/shop_customers_view.dart';
import '../../features/shop/dashboard/shop_dashboard_view.dart';
import '../../features/shop/orders/shop_orders_view.dart';
import '../../features/shop/products/views/product_form_page.dart';
import '../../features/shop/products/views/shop_products_view.dart';
import '../../features/shop/shop_owner_shell.dart';
import '../../features/shop/staff/shop_staff_view.dart';
import '../../services/session/session_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../widgets/icons/app_icon.dart';
import '../widgets/loaders/app_splash.dart';
import '../widgets/motion/app_page_entrance.dart';
import '../widgets/states/app_states.dart';

class _RouterRefreshNotifier extends ChangeNotifier {
  _RouterRefreshNotifier(Ref ref) {
    ref.listen<AuthState>(authProvider, (_, _) => notifyListeners());
  }
}

String? _pendingLocation;

const passwordSetupRoute = '/account/password';

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier(ref);
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/splash',
    refreshListenable: refreshNotifier,
    errorBuilder: (context, state) => Scaffold(
      backgroundColor: AppColors.background,
      body: AppEmpty(
        title: 'Page not found',
        message: 'The page "${state.uri.path}" does not exist or was moved.',
        icon: AppIcons.noResults,
        actionLabel: 'Back to Home',
        onAction: () => context.go('/'),
      ),
    ),
    redirect: (context, state) {
      final auth = ref.read(authProvider);
      final location = state.matchedLocation;

      if (auth.isInitializing) {
        if (location != '/splash') {
          _pendingLocation = state.uri.toString();
          return '/splash';
        }
        return null;
      }

      final resumeLocation = location == '/splash' ? _pendingLocation : null;
      if (location == '/splash') _pendingLocation = null;

      if (!auth.isAuthenticated) {
        final target = resumeLocation ?? location;
        if (_publicRoutes.contains(Uri.parse(target).path)) {
          return target == location ? null : target;
        }
        return target.startsWith('/admin') ? '/admin/login' : '/login';
      }

      final user = auth.user!;
      final targetHome = user.firstAllowedRoute;

      if (user.mustChangePassword) {
        return location == passwordSetupRoute ? null : passwordSetupRoute;
      }
      if (location == passwordSetupRoute) return targetHome;

      if (resumeLocation != null &&
          !_publicRoutes.contains(Uri.parse(resumeLocation).path) &&
          resumeLocation != '/') {
        return resumeLocation;
      }
      if (_publicRoutes.contains(location) ||
          location == '/splash' ||
          location == '/') {
        return targetHome;
      }

      if (location.startsWith('/admin')) {
        if (!user.isAdmin) return targetHome;
        final page = AdminPage.pageForLocation(location);
        if (page != null && !user.canAccessAdminPage(page)) {
          return targetHome;
        }
        return null;
      }
      if (location.startsWith('/shop')) {
        if (user.isAdmin) return targetHome;
        final page = ShopPage.pageForLocation(location);
        if (page != null && !user.canAccessPage(page)) {
          return targetHome;
        }
        final formPermission = _productFormPermission(location);
        if (formPermission != null && !user.can(formPermission)) {
          return '/shop/products';
        }
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        pageBuilder: (_, state) => _page(state, const AppSplashView()),
      ),
      GoRoute(
        path: '/login',
        pageBuilder: (_, state) =>
            _page(state, const LoginView(isAdminPortal: false)),
      ),
      GoRoute(
        path: '/admin/login',
        pageBuilder: (_, state) =>
            _page(state, const LoginView(isAdminPortal: true)),
      ),
      GoRoute(
        path: '/register',
        pageBuilder: (_, state) => _page(state, const RegisterOwnerView()),
      ),
      GoRoute(
        path: passwordSetupRoute,
        pageBuilder: (_, state) =>
            _page(state, const ForcePasswordChangeView()),
      ),
      GoRoute(path: '/admin/roles', redirect: (_, _) => '/admin/team'),
      GoRoute(path: '/admin/settings', redirect: (_, _) => '/admin'),
      GoRoute(path: '/shop/settings', redirect: (_, _) => '/shop'),
      GoRoute(path: '/shop/profile', redirect: (_, _) => '/shop'),
      GoRoute(path: '/shop/orders', redirect: (_, _) => '/shop/purchases'),
      ShellRoute(
        builder: (context, state, child) =>
            AdminShell(location: state.matchedLocation, child: child),
        routes: [
          GoRoute(
            path: '/admin',
            pageBuilder: (context, state) => _shellPage(
              state,
              AdminDashboardView(
                onViewShops: () => context.go('/admin/shops'),
                onViewAnalytics: () => context.go('/admin/analytics'),
              ),
            ),
          ),
          GoRoute(
            path: '/admin/analytics',
            pageBuilder: (_, state) =>
                _shellPage(state, const AdminAnalyticsView()),
          ),
          GoRoute(
            path: '/admin/shops',
            pageBuilder: (_, state) =>
                _shellPage(state, const AdminShopsView()),
          ),
          GoRoute(
            path: '/admin/shops/:shopId',
            pageBuilder: (_, state) => _shellPage(
              state,
              AdminShopDetailView(
                shopId: state.pathParameters['shopId'] ?? '',
                initialShop: state.extra is ShopModel
                    ? state.extra! as ShopModel
                    : null,
              ),
            ),
          ),
          GoRoute(
            path: '/admin/shops/:shopId/products',
            pageBuilder: (_, state) => _shellPage(
              state,
              AdminShopProductsView(
                shopId: state.pathParameters['shopId'] ?? '',
                shop: state.extra is ShopModel
                    ? state.extra! as ShopModel
                    : null,
                embedded: true,
              ),
            ),
          ),
          GoRoute(
            path: '/admin/team',
            pageBuilder: (_, state) => _shellPage(state, const AdminTeamView()),
          ),
          GoRoute(
            path: AdminPage.noAccessRoute,
            pageBuilder: (_, state) =>
                _shellPage(state, const NoAccessView(isAdmin: true)),
          ),
        ],
      ),
      ShellRoute(
        builder: (context, state, child) =>
            ShopOwnerShell(location: state.matchedLocation, child: child),
        routes: [
          GoRoute(
            path: '/shop',
            pageBuilder: (_, state) => _shellPage(
              state,
              _WithShop(builder: (shop) => ShopDashboardView(shop: shop)),
            ),
          ),
          GoRoute(
            path: '/shop/products',
            pageBuilder: (_, state) => _shellPage(
              state,
              _WithShop(builder: (shop) => ShopProductsView(shop: shop)),
            ),
          ),
          GoRoute(
            path: '/shop/purchases',
            pageBuilder: (_, state) =>
                _shellPage(state, const ShopOrdersView()),
          ),
          GoRoute(
            path: '/shop/analytics',
            pageBuilder: (_, state) =>
                _shellPage(state, const ShopAnalyticsView()),
          ),
          GoRoute(
            path: '/shop/customers',
            pageBuilder: (_, state) =>
                _shellPage(state, const ShopCustomersView()),
          ),
          GoRoute(
            path: '/shop/staff',
            pageBuilder: (_, state) => _shellPage(state, const ShopStaffView()),
          ),
          GoRoute(
            path: '/shop/products/new',
            pageBuilder: (_, state) =>
                _shellPage(state, const ProductFormPage()),
          ),
          GoRoute(
            path: '/shop/products/:productId/edit',
            pageBuilder: (_, state) => _shellPage(
              state,
              ProductFormPage(
                productId: state.pathParameters['productId'],
                existingProduct: state.extra is ProductModel
                    ? state.extra! as ProductModel
                    : null,
              ),
            ),
          ),
          GoRoute(
            path: ShopPage.noAccessRoute,
            pageBuilder: (_, state) =>
                _shellPage(state, const NoAccessView(isAdmin: false)),
          ),
        ],
      ),
    ],
  );
});

const _publicRoutes = {'/login', '/admin/login', '/register'};

String? _productFormPermission(String location) {
  if (location == '/shop/products/new') return 'products.create';
  if (location.startsWith('/shop/products/') && location.endsWith('/edit')) {
    return 'products.edit';
  }
  return null;
}

CustomTransitionPage<void> _page(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: AppMotion.page,
    reverseTransitionDuration: AppMotion.fast,
    transitionsBuilder: (context, animation, _, child) {
      if (MediaQuery.disableAnimationsOf(context)) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: AppMotion.enter,
        reverseCurve: AppMotion.exit,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, 0.012),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

NoTransitionPage<void> _shellPage(GoRouterState state, Widget child) {
  return NoTransitionPage<void>(
    key: state.pageKey,
    child: AppPageEntrance(child: child),
  );
}

class _WithShop extends ConsumerWidget {
  const _WithShop({required this.builder});

  final Widget Function(ShopModel shop) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shop = ref.watch(authProvider.select((s) => s.shop));
    if (shop == null) return const SizedBox.shrink();
    return builder(shop);
  }
}
