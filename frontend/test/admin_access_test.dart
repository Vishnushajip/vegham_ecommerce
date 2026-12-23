import 'package:flutter_test/flutter_test.dart';
import 'package:vegham_ecommerce/features/shared/models/domain_models.dart';

AppUser _admin(List<String> permissions, {List<String> roles = const []}) =>
    AppUser.fromJson({
      'uid': 'a1',
      'email': 'meera@staff.vegham.app',
      'name': 'Meera Krishnan',
      'role': 'ADMIN',
      'username': 'meera',
      'permissions': permissions,
      'roles': [
        for (final role in roles) {'id': role, 'name': role},
      ],
    });

void main() {
  group('Admin page access', () {
    test('a super admin opens every admin page', () {
      final admin = AppUser.fromJson({
        'uid': 'root',
        'email': 'admin@vegham.demo',
        'name': 'Platform Admin',
        'role': 'ADMIN',
        'isSuperAdmin': true,
        'permissions': <String>[],
      });
      for (final page in AdminPage.navigationOrder) {
        expect(admin.canAccessAdminPage(page), isTrue, reason: page);
      }
      expect(admin.firstAllowedRoute, '/admin');
      expect(admin.roleDisplayLabel, 'Super Admin');
      expect(admin.can('shops.delete'), isTrue);
    });

    test('an analytics-only role opens analytics and nothing else', () {
      final analyst = _admin(['analytics.view'], roles: ['Sales analyst']);
      expect(analyst.isSuperAdmin, isFalse);
      expect(analyst.canAccessAdminPage(AdminPage.analytics), isTrue);
      expect(analyst.canAccessAdminPage(AdminPage.dashboard), isFalse);
      expect(analyst.canAccessAdminPage(AdminPage.shops), isFalse);
      expect(analyst.canAccessAdminPage(AdminPage.team), isFalse);
      expect(analyst.firstAllowedRoute, '/admin/analytics');
      expect(analyst.roleDisplayLabel, 'Sales analyst');
    });

    test('combined roles grant the union of their pages', () {
      final member = _admin(
        ['shops.view', 'shops.approve', 'users.view'],
        roles: ['Shop reviewer', 'Team viewer'],
      );
      expect(member.canAccessAdminPage(AdminPage.shops), isTrue);
      expect(member.canAccessAdminPage(AdminPage.team), isTrue);
      expect(member.canAccessAdminPage(AdminPage.analytics), isFalse);
      expect(member.can('shops.approve'), isTrue);
      expect(member.can('shops.reject'), isFalse);
      expect(member.firstAllowedRoute, '/admin/shops');
      expect(member.roleDisplayLabel, 'Shop reviewer, Team viewer');
    });

    test('a member without admin pages lands on the no-access page', () {
      expect(_admin(['audit.view']).firstAllowedRoute, AdminPage.noAccessRoute);
      expect(_admin(const []).firstAllowedRoute, AdminPage.noAccessRoute);
    });

    test('roles list the pages their permissions open', () {
      expect(
        AdminPage.pagesGrantedBy(['shops.approve', 'shops.view', 'roles.view']),
        [AdminPage.shops, AdminPage.team],
      );
      expect(AdminPage.pagesGrantedBy(['shops.approve']), isEmpty);
      expect(AdminPage.labelFor(AdminPage.team), 'Team & Roles');
    });

    test('maps admin routes to pages for the router guard', () {
      expect(AdminPage.pageForLocation('/admin'), AdminPage.dashboard);
      expect(
        AdminPage.pageForLocation('/admin/analytics'),
        AdminPage.analytics,
      );
      expect(AdminPage.pageForLocation('/admin/shops/s1'), AdminPage.shops);
      expect(
        AdminPage.pageForLocation('/admin/shops/s1/products'),
        AdminPage.shops,
      );
      expect(AdminPage.pageForLocation('/admin/team'), AdminPage.team);
      expect(AdminPage.pageForLocation(AdminPage.noAccessRoute), isNull);
    });
  });

  group('Shop view sessions', () {
    final viewer = AppUser.fromJson({
      'uid': 'root',
      'email': 'admin@vegham.demo',
      'name': 'Platform Admin',
      'role': 'SHOP_OWNER',
      'shopId': 'shop-a',
      'permissions': ['dashboard.view', 'products.view', 'orders.view'],
      'viewSession': {
        'shopId': 'shop-a',
        'shopName': 'Malabar Fresh Mart',
        'adminName': 'Platform Admin',
        'expiresAt': '2026-12-23T10:30:00.000Z',
      },
    });

    test('an administrator viewing a shop cannot change anything', () {
      expect(viewer.isViewSession, isTrue);
      expect(viewer.viewSession!.shopName, 'Malabar Fresh Mart');
      expect(viewer.can('products.view'), isTrue);
      expect(viewer.can('products.create'), isFalse);
      expect(viewer.can('settings.edit'), isFalse);
      expect(viewer.roleDisplayLabel, 'Viewing as administrator');
    });

    test('the staff page stays closed during a view session', () {
      expect(viewer.canAccessPage(ShopPage.staff), isFalse);
      expect(viewer.canAccessPage(ShopPage.products), isTrue);
      expect(viewer.canAccessAdminPage(AdminPage.dashboard), isFalse);
    });
  });

  group('Account details', () {
    test('staff sign-in addresses are never shown as contact email', () {
      final staff = _admin(['analytics.view']);
      expect(staff.hasSyntheticLogin, isTrue);
      expect(staff.contactEmail, isEmpty);

      final owner = AppUser.fromJson({
        'uid': 'o1',
        'email': 'rafi@malabarfresh.in',
        'name': 'Mohammed Rafi',
        'role': 'SHOP_OWNER',
      });
      expect(owner.hasSyntheticLogin, isFalse);
      expect(owner.contactEmail, 'rafi@malabarfresh.in');
    });
  });
}
