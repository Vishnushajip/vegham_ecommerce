import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/admin/dashboard/admin_dashboard_view.dart';
import '../../features/admin/shell/admin_shell.dart';
import '../../features/admin/shops/views/admin_shop_products_view.dart';
import '../../features/admin/shops/views/admin_shops_view.dart';
import '../../features/auth/viewmodels/auth_viewmodel.dart';
import '../../features/auth/views/login_view.dart';
import '../../features/auth/views/register_owner_view.dart';
import '../../features/shared/models/domain_models.dart';
import '../../features/shared/views/roles_access_view.dart';
import '../../features/shared/views/settings_view.dart';
import '../../features/shop/analytics/shop_analytics_view.dart';
import '../../features/shop/customers/shop_customers_view.dart';
import '../../features/shop/orders/shop_orders_view.dart';
import '../../features/shop/dashboard/shop_dashboard_view.dart';
import '../../features/shop/dashboard/shop_owner_profile_view.dart';
import '../../features/shop/products/views/product_form_page.dart';
import '../../features/shop/products/views/shop_products_view.dart';
import '../../features/shop/shop_owner_shell.dart';
import '../../features/shop/staff/shop_staff_view.dart';
import '../../services/session/session_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../widgets/loaders/app_splash.dart';
import '../widgets/states/app_states.dart';

class _RouterRefreshNotifier extends ChangeNotifier {
  _RouterRefreshNotifier(Ref ref) {
    ref.listen<AuthState>(authProvider, (_, _) => notifyListeners());
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier(ref);
  ref.onDispose(refreshNotifier.dispose);
  String? pendingLocation;

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/splash',
    refreshListenable: refreshNotifier,
    errorBuilder: (context, state) => Scaffold(
      backgroundColor: AppColors.background,
      body: AppEmpty(
        title: 'Page not found',
        message: 'The page "${state.uri.path}" does not exist or was moved.',
        icon: Icons.explore_off_outlined,
        actionLabel: 'Back to Home',
        onAction: () => context.go('/'),
      ),
    ),
    redirect: (context, state) {
      final auth = ref.read(authProvider);
      final location = state.matchedLocation;

      if (auth.isInitializing) {
        if (location != '/splash') {
          pendingLocation = state.uri.toString();
          return '/splash';
        }
        return null;
      }

      final resumeLocation = location == '/splash' ? pendingLocation : null;
      if (location == '/splash') pendingLocation = null;

      if (!auth.isAuthenticated) {
        final target = resumeLocation ?? location;
        if (_publicRoutes.contains(Uri.parse(target).path)) {
          return target == location ? null : target;
        }
        return target.startsWith('/admin') ? '/admin/login' : '/login';
      }

      final user = auth.user!;
      final targetHome = user.firstAllowedRoute;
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

      if (location.startsWith('/admin') && !user.isAdmin) {
        return targetHome;
      }
      if (location.startsWith('/shop') && user.isAdmin) {
        return '/admin';
      }
      if (location.startsWith('/shop')) {
        final page = ShopPage.pageForLocation(location);
        if (page != null && !user.canAccessPage(page)) {
          return targetHome;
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
      ShellRoute(
        builder: (context, state, child) =>
            AdminShell(location: state.matchedLocation, child: child),
        routes: [
          GoRoute(
            path: '/admin',
            pageBuilder: (context, state) => _page(
              state,
              AdminDashboardView(onViewShops: () => context.go('/admin/shops')),
            ),
          ),
          GoRoute(
            path: '/admin/shops',
            pageBuilder: (_, state) => _page(state, const AdminShopsView()),
          ),
          GoRoute(
            path: '/admin/shops/:shopId/products',
            pageBuilder: (_, state) => _page(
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
            path: '/admin/roles',
            pageBuilder: (_, state) => _page(state, const RolesAccessView()),
          ),
          GoRoute(
            path: '/admin/settings',
            pageBuilder: (_, state) =>
                _page(state, const SettingsView(isAdmin: true)),
          ),
        ],
      ),
      ShellRoute(
        builder: (context, state, child) =>
            ShopOwnerShell(location: state.matchedLocation, child: child),
        routes: [
          GoRoute(
            path: '/shop',
            pageBuilder: (_, state) => _page(
              state,
              _WithShop(builder: (shop) => ShopDashboardView(shop: shop)),
            ),
          ),
          GoRoute(
            path: '/shop/products',
            pageBuilder: (_, state) => _page(
              state,
              _WithShop(
                builder: (shop) => ShopProductsView(shop: shop),
              ),
            ),
          ),
          GoRoute(
            path: '/shop/purchases',
            pageBuilder: (_, state) => _page(state, const ShopOrdersView()),
          ),
          GoRoute(path: '/shop/orders', redirect: (_, _) => '/shop/purchases'),
          GoRoute(
            path: '/shop/analytics',
            pageBuilder: (_, state) => _page(state, const ShopAnalyticsView()),
          ),
          GoRoute(
            path: '/shop/customers',
            pageBuilder: (_, state) => _page(state, const ShopCustomersView()),
          ),
          GoRoute(
            path: '/shop/staff',
            pageBuilder: (_, state) => _page(state, const ShopStaffView()),
          ),
          GoRoute(
            path: '/shop/products/new',
            pageBuilder: (_, state) => _page(state, const ProductFormPage()),
          ),
          GoRoute(
            path: '/shop/products/:productId/edit',
            pageBuilder: (_, state) => _page(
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
            path: '/shop/profile',
            pageBuilder: (_, state) => _page(
              state,
              _WithShop(builder: (shop) => ShopOwnerProfileView(shop: shop)),
            ),
          ),
          GoRoute(
            path: '/shop/settings',
            pageBuilder: (_, state) =>
                _page(state, const SettingsView(isAdmin: false)),
          ),
        ],
      ),
    ],
  );
});

const _publicRoutes = {'/login', '/admin/login', '/register'};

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
