import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vegham_ecommerce/core/constants/app_constants.dart';
import 'package:vegham_ecommerce/core/routing/app_router.dart';
import 'package:vegham_ecommerce/core/theme/app_theme.dart';
import 'package:vegham_ecommerce/features/admin/shell/admin_shell.dart';
import 'package:vegham_ecommerce/features/admin/shops/viewmodels/admin_shops_viewmodel.dart';
import 'package:vegham_ecommerce/features/admin/shops/views/admin_shops_view.dart';
import 'package:vegham_ecommerce/features/auth/viewmodels/auth_viewmodel.dart';
import 'package:vegham_ecommerce/features/shared/models/domain_models.dart';
import 'package:vegham_ecommerce/features/shared/repositories/category_repository.dart';
import 'package:vegham_ecommerce/features/shared/views/roles_access_view.dart';
import 'package:vegham_ecommerce/features/shared/views/settings_view.dart';
import 'package:vegham_ecommerce/services/connectivity/connectivity_service.dart';

const _admin = AppUser(
  uid: 'admin-1',
  email: 'admin@vegham.demo',
  name: 'Platform Admin',
  mobileNumber: '+919800000000',
  role: UserRole.admin,
);

ShopModel _shop(int n, ShopApprovalStatus status) => ShopModel(
  id: 'shop-$n',
  ownerId: 'owner-$n',
  ownerName: 'Owner number $n with a fairly long name',
  shopName: 'Kozhikode Fresh Vegetables and Organic Groceries $n',
  mobileNumber: '+91984712345$n',
  email: 'owner$n@example.com',
  categoryId: 'groceries',
  address: 'Mavoor Road, Calicut',
  deliveryZone: 'Zone ${n % 6 + 1}',
  latitude: 11.2,
  longitude: 75.7,
  approvalStatus: status,
  isActive: n.isEven,
  createdAt: '2026-01-01T00:00:00.000Z',
  updatedAt: '2026-01-01T00:00:00.000Z',
);

class _ControlledAuth extends AuthNotifier {
  @override
  AuthState build() => const AuthState();

  void finish(AppUser? user) =>
      state = AuthState(isInitializing: false, user: user);
}

class _QuietConnectivity extends ConnectivityNotifier {
  @override
  NetworkState build() => const NetworkState();
}

class _SignedInAdmin extends AuthNotifier {
  @override
  AuthState build() => const AuthState(isInitializing: false, user: _admin);
}

class _StaticShops extends AdminShopsNotifier {
  _StaticShops(this.initial);

  final ShopsListState initial;
  final applied = <List<String?>>[];

  @override
  ShopsListState build() => initial;

  @override
  void applyFilters({
    String? categoryId,
    String? deliveryZone,
    String? approvalStatus,
  }) => applied.add([categoryId, deliveryZone, approvalStatus]);
}

Future<GoRouter> _pumpRouter(WidgetTester tester, ProviderContainer c) async {
  final router = c.read(appRouterProvider);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    ),
  );
  await tester.pump();
  return router;
}

String _path(GoRouter router) =>
    router.routerDelegate.currentConfiguration.uri.path;

void _setWidth(WidgetTester tester, double width) {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;
}

Widget _shell(Widget child, {String location = '/admin/roles'}) => MaterialApp(
  theme: AppTheme.light,
  home: AdminShell(location: location, child: child),
);

void main() {
  group('router session restore', () {
    testWidgets('returns to the deep link after the session is restored', (
      tester,
    ) async {
      final auth = _ControlledAuth();
      final c = ProviderContainer(
        overrides: [
          authProvider.overrideWith(() => auth),
          connectivityProvider.overrideWith(_QuietConnectivity.new),
        ],
      );
      addTearDown(c.dispose);
      final router = await _pumpRouter(tester, c);

      router.go('/admin/roles');
      await tester.pump();
      expect(_path(router), '/splash');

      auth.finish(_admin);
      await tester.pumpAndSettle();
      expect(_path(router), '/admin/roles');
      expect(find.text('Roles & Access'), findsWidgets);
    });

    testWidgets('signed-out deep links land on the matching login', (
      tester,
    ) async {
      final auth = _ControlledAuth();
      final c = ProviderContainer(
        overrides: [authProvider.overrideWith(() => auth)],
      );
      addTearDown(c.dispose);
      final router = await _pumpRouter(tester, c);

      router.go('/admin/shops');
      await tester.pump();
      auth.finish(null);
      await tester.pump(const Duration(milliseconds: 400));
      expect(_path(router), '/admin/login');
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets(
      'a sign-out during startup keeps the admin login after rebirth',
      (tester) async {
        final interrupted = ProviderContainer(
          overrides: [authProvider.overrideWith(_ControlledAuth.new)],
        );
        final firstRouter = await _pumpRouter(tester, interrupted);
        firstRouter.go('/admin/shops');
        await tester.pump();
        expect(_path(firstRouter), '/splash');
        await tester.pumpWidget(const SizedBox.shrink());
        interrupted.dispose();

        final auth = _ControlledAuth();
        final reborn = ProviderContainer(
          overrides: [authProvider.overrideWith(() => auth)],
        );
        addTearDown(reborn.dispose);
        final router = await _pumpRouter(tester, reborn);
        expect(_path(router), '/splash');

        auth.finish(null);
        await tester.pump(const Duration(milliseconds: 400));
        expect(_path(router), '/admin/login');
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );

    testWidgets('an admin is never shown shop owner pages', (tester) async {
      final auth = _ControlledAuth();
      final c = ProviderContainer(
        overrides: [
          authProvider.overrideWith(() => auth),
          connectivityProvider.overrideWith(_QuietConnectivity.new),
        ],
      );
      addTearDown(c.dispose);
      final router = await _pumpRouter(tester, c);
      auth.finish(_admin);
      await tester.pump();

      router.go('/shop/staff');
      await tester.pump();
      expect(_path(router), '/admin');
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
    });
  });

  group('admin layouts', () {
    for (final width in [320.0, 360.0, 768.0, 1024.0, 1440.0, 1920.0]) {
      testWidgets('shell, settings and roles fit at ${width.toInt()}px', (
        tester,
      ) async {
        _setWidth(tester, width);
        addTearDown(tester.view.reset);
        final overrides = [
          authProvider.overrideWith(_SignedInAdmin.new),
          connectivityProvider.overrideWith(_QuietConnectivity.new),
        ];

        await tester.pumpWidget(
          ProviderScope(
            overrides: overrides,
            child: _shell(const RolesAccessView()),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Shop Staff'), findsOneWidget);

        await tester.pumpWidget(
          ProviderScope(
            overrides: overrides,
            child: _shell(
              const SettingsView(isAdmin: true),
              location: '/admin/settings',
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Sign out'), findsOneWidget);
      });

      testWidgets('shop management fits at ${width.toInt()}px', (tester) async {
        _setWidth(tester, width);
        addTearDown(tester.view.reset);
        final shops = _StaticShops(
          ShopsListState(
            isLoading: false,
            items: [
              _shop(1, ShopApprovalStatus.pending),
              _shop(2, ShopApprovalStatus.approved),
              _shop(3, ShopApprovalStatus.rejected),
            ],
          ),
        );
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authProvider.overrideWith(_SignedInAdmin.new),
              connectivityProvider.overrideWith(_QuietConnectivity.new),
              adminShopsProvider.overrideWith(() => shops),
              categoriesProvider.overrideWith(
                (_) async => const [
                  CategoryModel(
                    id: 'groceries',
                    name: 'Groceries',
                    type: 'SHOP',
                  ),
                ],
              ),
            ],
            child: _shell(const AdminShopsView(), location: '/admin/shops'),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.textContaining('Kozhikode Fresh'), findsNWidgets(3));
      });
    }

    testWidgets('mobile filters apply in a single request', (tester) async {
      _setWidth(tester, 390);
      addTearDown(tester.view.reset);
      final shops = _StaticShops(const ShopsListState(isLoading: false));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(_SignedInAdmin.new),
            connectivityProvider.overrideWith(_QuietConnectivity.new),
            adminShopsProvider.overrideWith(() => shops),
            categoriesProvider.overrideWith((_) async => const []),
          ],
          child: _shell(const AdminShopsView(), location: '/admin/shops'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Filters'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Zone 3'));
      await tester.tap(find.text('Pending'));
      await tester.pump();
      await tester.tap(find.text('Show results'));
      await tester.pumpAndSettle();

      expect(shops.applied, [
        [null, 'Zone 3', 'PENDING'],
      ]);
    });

    testWidgets('desktop sidebar collapses to icons with tooltips', (
      tester,
    ) async {
      _setWidth(tester, 1280);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(_SignedInAdmin.new),
            connectivityProvider.overrideWith(_QuietConnectivity.new),
          ],
          child: _shell(const RolesAccessView()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Shops'), findsOneWidget);

      await tester.tap(find.text('Collapse sidebar'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Shops'), findsNothing);
      expect(find.byTooltip('Shops'), findsOneWidget);
    });
  });
}
