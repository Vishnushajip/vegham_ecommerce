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
import '../../features/shop/customers/shop_customers_view.dart';
import '../../features/shop/dashboard/shop_dashboard_view.dart';
import '../../features/shop/dashboard/shop_owner_profile_view.dart';
import '../../features/shop/products/views/product_form_page.dart';
import '../../features/shop/products/views/shop_products_view.dart';
import '../../features/shop/shop_owner_shell.dart';
import '../../features/shop/staff/shop_staff_view.dart';
import '../../services/session/session_service.dart';
import '../theme/app_colors.dart';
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
          pendingLocation = location;
          return '/splash';
        }
        return null;
      }

      if (!auth.isAuthenticated) {
        final target = location == '/splash' ? pendingLocation : location;
        if (location == '/splash') {
          pendingLocation = null;
        }
        if (target == '/login' ||
            target == '/admin/login' ||
            target == '/register') {
          return location == target ? null : target;
        }
        if (target != null && target.startsWith('/admin')) {
          return '/admin/login';
        }
        return '/login';
      }

      pendingLocation = null;
      final user = auth.user!;
      final targetHome = user.firstAllowedRoute;
      if (location == '/login' ||
          location == '/admin/login' ||
          location == '/register' ||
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
      if (user.isStaff && location.startsWith('/shop')) {
        if (location == '/shop' && !user.canAccessPage('dashboard')) {
          return targetHome;
        }
        if (location.startsWith('/shop/products') &&
            !user.canAccessPage('products')) {
          return targetHome;
        }
        if (location.startsWith('/shop/customers') &&
            !user.canAccessPage('customers')) {
          return targetHome;
        }
        if (location.startsWith('/shop/staff') &&
            !user.canAccessPage('staff')) {
          return targetHome;
        }
        if (location.startsWith('/shop/profile') &&
            !user.canAccessPage('profile')) {
          return targetHome;
        }
        if (location.startsWith('/shop/settings') &&
            !user.canAccessPage('settings')) {
          return targetHome;
        }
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
      ShellRoute(
        builder: (context, state, child) => AdminShell(
          location: state.matchedLocation,
          child: child,
        ),
        routes: [
          GoRoute(
            path: '/admin',
            builder: (context, _) => AdminDashboardView(
              onViewShops: () => context.go('/admin/shops'),
            ),
          ),
          GoRoute(
            path: '/admin/shops',
            builder: (_, _) => const AdminShopsView(),
          ),
          GoRoute(
            path: '/admin/shops/:shopId/products',
            builder: (_, state) => AdminShopProductsView(
              shopId: state.pathParameters['shopId'] ?? '',
              shop: state.extra is ShopModel ? state.extra! as ShopModel : null,
              embedded: true,
            ),
          ),
          GoRoute(
            path: '/admin/roles',
            builder: (_, _) => const RolesAccessView(),
          ),
          GoRoute(
            path: '/admin/settings',
            builder: (_, _) => const SettingsView(isAdmin: true),
          ),
        ],
      ),
      ShellRoute(
        builder: (context, state, child) => ShopOwnerShell(
          location: state.matchedLocation,
          child: child,
        ),
        routes: [
          GoRoute(
            path: '/shop',
            builder: (context, _) => Consumer(
              builder: (_, ref, _) {
                final shop = ref.watch(authProvider).shop;
                if (shop == null) return const SizedBox.shrink();
                return ShopDashboardView(shop: shop);
              },
            ),
          ),
          GoRoute(
            path: '/shop/products',
            builder: (context, _) => Consumer(
              builder: (_, ref, _) {
                final shop = ref.watch(authProvider).shop;
                if (shop == null) return const SizedBox.shrink();
                return ShopProductsView(shop: shop, embedded: true);
              },
            ),
          ),
          GoRoute(
            path: '/shop/customers',
            builder: (_, _) => const ShopCustomersView(),
          ),
          GoRoute(
            path: '/shop/staff',
            builder: (_, _) => const ShopStaffView(),
          ),
          GoRoute(
            path: '/shop/products/new',
            builder: (_, _) => const ProductFormPage(),
          ),
          GoRoute(
            path: '/shop/products/:productId/edit',
            builder: (_, state) => ProductFormPage(
              productId: state.pathParameters['productId'],
              existingProduct: state.extra is ProductModel
                  ? state.extra! as ProductModel
                  : null,
            ),
          ),
          GoRoute(
            path: '/shop/profile',
            builder: (_, _) => Consumer(
              builder: (_, ref, _) {
                final shop = ref.watch(authProvider).shop;
                if (shop == null) return const SizedBox.shrink();
                return ShopOwnerProfileView(shop: shop);
              },
            ),
          ),
          GoRoute(
            path: '/shop/settings',
            builder: (_, _) => const SettingsView(isAdmin: false),
          ),
        ],
      ),
    ],
  );
});
