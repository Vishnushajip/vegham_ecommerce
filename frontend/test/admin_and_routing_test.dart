import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vegham_ecommerce/core/constants/app_constants.dart';
import 'package:vegham_ecommerce/core/routing/app_router.dart';
import 'package:vegham_ecommerce/core/theme/app_theme.dart';
import 'package:vegham_ecommerce/features/admin/analytics/views/admin_analytics_view.dart';
import 'package:vegham_ecommerce/features/admin/dashboard/admin_dashboard_view.dart';
import 'package:vegham_ecommerce/features/admin/shell/admin_shell.dart';
import 'package:vegham_ecommerce/features/admin/shops/viewmodels/admin_shops_viewmodel.dart';
import 'package:vegham_ecommerce/features/admin/shops/views/admin_shops_view.dart';
import 'package:vegham_ecommerce/features/admin/team/views/admin_team_view.dart';
import 'package:vegham_ecommerce/features/auth/viewmodels/auth_viewmodel.dart';
import 'package:vegham_ecommerce/features/shared/models/domain_models.dart';
import 'package:vegham_ecommerce/features/shared/repositories/category_repository.dart';

import '../test_visual/fixtures.dart' as fx;

const _admin = AppUser(
  uid: 'admin-1',
  email: 'admin@vegham.demo',
  name: 'Platform Admin',
  mobileNumber: '+919800000000',
  role: UserRole.admin,
  isSuperAdmin: true,
);

const _analyst = AppUser(
  uid: 'admin-2',
  email: 'meera@staff.vegham.app',
  name: 'Meera Krishnan',
  mobileNumber: '',
  role: UserRole.admin,
  username: 'meera',
  permissions: ['analytics.view'],
  roleNames: ['Sales analyst'],
);

const _noRoles = AppUser(
  uid: 'admin-3',
  email: 'new@staff.vegham.app',
  name: 'New Member',
  mobileNumber: '',
  role: UserRole.admin,
  permissions: ['audit.view'],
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

ProviderContainer _container(_ControlledAuth auth) {
  final c = ProviderContainer(
    overrides: [authProvider.overrideWith(() => auth), ...fx.dataOverrides()],
  );
  addTearDown(c.dispose);
  return c;
}

String _path(GoRouter router) =>
    router.routerDelegate.currentConfiguration.uri.path;

void _setWidth(WidgetTester tester, double width) {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;
}

Widget _shell(
  Widget child, {
  required String location,
  AppUser user = _admin,
  List<Override> extra = const [],
}) => ProviderScope(
  overrides: [...fx.overridesFor(user), ...extra],
  child: MaterialApp(
    theme: AppTheme.light,
    home: AdminShell(location: location, child: child),
  ),
);

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
  await tester.pumpAndSettle();
}

void main() {
  group('router session restore', () {
    testWidgets('returns to the deep link after the session is restored', (
      tester,
    ) async {
      final auth = _ControlledAuth();
      final router = await _pumpRouter(tester, _container(auth));

      router.go('/admin/team');
      await tester.pump();
      expect(_path(router), '/splash');

      auth.finish(_admin);
      await _settle(tester);
      expect(_path(router), '/admin/team');
      expect(find.text('Team & Roles'), findsWidgets);
    });

    testWidgets('old Roles and Settings links open their replacements', (
      tester,
    ) async {
      final auth = _ControlledAuth();
      final router = await _pumpRouter(tester, _container(auth));
      auth.finish(_admin);
      await _settle(tester);

      router.go('/admin/roles');
      await _settle(tester);
      expect(_path(router), '/admin/team');

      router.go('/admin/settings');
      await _settle(tester);
      expect(_path(router), '/admin');
    });

    testWidgets('switching pages never leaves the previous page on screen', (
      tester,
    ) async {
      _setWidth(tester, 1280);
      addTearDown(tester.view.reset);
      final auth = _ControlledAuth();
      final router = await _pumpRouter(tester, _container(auth));
      auth.finish(_admin);
      await _settle(tester);

      router.go('/admin/team');
      await _settle(tester);
      expect(find.byType(AdminTeamView), findsOneWidget);

      router.go('/admin/analytics');
      await tester.pump();
      await tester.pump();
      expect(find.byType(AdminTeamView), findsNothing);
      expect(find.byType(AdminAnalyticsView), findsOneWidget);
      await _settle(tester);
    });

    testWidgets('signed-out deep links land on the matching login', (
      tester,
    ) async {
      final auth = _ControlledAuth();
      final router = await _pumpRouter(tester, _container(auth));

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
        final router = await _pumpRouter(tester, _container(auth));
        expect(_path(router), '/splash');

        auth.finish(null);
        await tester.pump(const Duration(milliseconds: 400));
        expect(_path(router), '/admin/login');
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );

    testWidgets('an admin is never shown shop owner pages', (tester) async {
      final auth = _ControlledAuth();
      final router = await _pumpRouter(tester, _container(auth));
      auth.finish(_admin);
      await tester.pump();

      router.go('/shop/staff');
      await tester.pump();
      expect(_path(router), '/admin');
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('a team member only reaches the pages their role grants', (
      tester,
    ) async {
      _setWidth(tester, 1280);
      addTearDown(tester.view.reset);
      final auth = _ControlledAuth();
      final router = await _pumpRouter(tester, _container(auth));
      auth.finish(_analyst);
      await _settle(tester);
      expect(_path(router), '/admin/analytics');

      for (final blocked in ['/admin', '/admin/shops', '/admin/team']) {
        router.go(blocked);
        await _settle(tester);
        expect(_path(router), '/admin/analytics', reason: blocked);
      }

      expect(find.text('Analytics'), findsWidgets);
      expect(find.text('Shops'), findsNothing);
      expect(find.text('Team & Roles'), findsNothing);
      expect(find.text('Dashboard'), findsNothing);
    });

    testWidgets('a team member without admin pages sees the no-access page', (
      tester,
    ) async {
      final auth = _ControlledAuth();
      final router = await _pumpRouter(tester, _container(auth));
      auth.finish(_noRoles);
      await _settle(tester);
      expect(_path(router), AdminPage.noAccessRoute);

      router.go('/admin/shops');
      await _settle(tester);
      expect(_path(router), AdminPage.noAccessRoute);
    });
  });

  group('admin layouts', () {
    for (final width in [320.0, 360.0, 768.0, 1024.0, 1440.0, 1920.0]) {
      testWidgets('dashboard and analytics fit at ${width.toInt()}px', (
        tester,
      ) async {
        _setWidth(tester, width);
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          _shell(
            AdminDashboardView(onViewShops: () {}, onViewAnalytics: () {}),
            location: '/admin',
          ),
        );
        await _settle(tester);
        expect(tester.takeException(), isNull);
        expect(find.text('Total sales · all shops'), findsOneWidget);
        expect(find.text('Top shops'), findsOneWidget);

        await tester.pumpWidget(
          _shell(const AdminAnalyticsView(), location: '/admin/analytics'),
        );
        await _settle(tester);
        expect(tester.takeException(), isNull);
        expect(find.text('Highest sales'), findsOneWidget);
        expect(find.text('Most customers'), findsOneWidget);
      });

      testWidgets('team members and roles fit at ${width.toInt()}px', (
        tester,
      ) async {
        _setWidth(tester, width);
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          _shell(const AdminTeamView(), location: '/admin/team'),
        );
        await _settle(tester);
        expect(tester.takeException(), isNull);
        expect(find.text('Meera Krishnan'), findsOneWidget);
        expect(find.text('New password pending'), findsOneWidget);

        await tester.tap(find.text('Roles'));
        await _settle(tester);
        expect(tester.takeException(), isNull);
        expect(find.text('Shop reviewer'), findsWidgets);
        expect(find.text('Sales analyst'), findsWidgets);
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
          _shell(
            const AdminShopsView(),
            location: '/admin/shops',
            extra: [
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
        _shell(
          const AdminShopsView(),
          location: '/admin/shops',
          extra: [
            adminShopsProvider.overrideWith(() => shops),
            categoriesProvider.overrideWith((_) async => const []),
          ],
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

    testWidgets('read-only shop access hides the management actions', (
      tester,
    ) async {
      _setWidth(tester, 1280);
      addTearDown(tester.view.reset);
      const viewer = AppUser(
        uid: 'admin-4',
        email: 'viewer@staff.vegham.app',
        name: 'Shop Viewer',
        mobileNumber: '',
        role: UserRole.admin,
        permissions: ['shops.view'],
      );
      final shops = _StaticShops(
        ShopsListState(
          isLoading: false,
          items: [_shop(1, ShopApprovalStatus.pending)],
        ),
      );
      await tester.pumpWidget(
        _shell(
          const AdminShopsView(),
          location: '/admin/shops',
          user: viewer,
          extra: [adminShopsProvider.overrideWith(() => shops)],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Kozhikode Fresh'), findsOneWidget);
      expect(find.text('Add shop'), findsNothing);
      expect(find.byTooltip('Approve'), findsNothing);
      expect(find.byTooltip('Reject'), findsNothing);
      expect(find.byTooltip('View shop'), findsOneWidget);
    });

    testWidgets('desktop sidebar collapses to icons with tooltips', (
      tester,
    ) async {
      _setWidth(tester, 1280);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _shell(const SizedBox.shrink(), location: '/admin/shops'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Shops'), findsOneWidget);
      expect(find.text('Settings'), findsNothing);

      await tester.tap(find.byTooltip('Collapse sidebar'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Shops'), findsNothing);
      expect(find.byTooltip('Shops'), findsOneWidget);
    });
  });
}
