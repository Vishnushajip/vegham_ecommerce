import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vegham_ecommerce/core/constants/app_constants.dart';
import 'package:vegham_ecommerce/core/validators/app_validators.dart';
import 'package:vegham_ecommerce/core/widgets/charts/app_charts.dart';
import 'package:vegham_ecommerce/features/auth/repositories/auth_repository.dart';
import 'package:vegham_ecommerce/features/shared/models/domain_models.dart';
import 'package:vegham_ecommerce/features/shop/orders/repositories/orders_repository.dart';

AppUser _staff(List<String> pages, {String role = 'Cashier'}) => AppUser(
  uid: 's1',
  email: 'cashier@staff.vegham.app',
  name: 'Reshma',
  mobileNumber: '',
  role: UserRole.shopStaff,
  username: 'cashier.reshma',
  shopId: 'shop-a',
  staffRole: role,
  allowedPages: pages,
);

void main() {
  group('Role based page access', () {
    test('a cashier only sees the pages assigned to them', () {
      final cashier = _staff([ShopPage.orders, ShopPage.analytics]);
      expect(cashier.canAccessPage(ShopPage.orders), isTrue);
      expect(cashier.canAccessPage(ShopPage.analytics), isTrue);
      expect(cashier.canAccessPage(ShopPage.products), isFalse);
      expect(cashier.canAccessPage(ShopPage.customers), isFalse);
      expect(cashier.canAccessPage(ShopPage.dashboard), isFalse);
    });

    test('staff can never open staff management, even if listed', () {
      final sneaky = _staff([ShopPage.staff, ShopPage.dashboard]);
      expect(sneaky.canAccessPage(ShopPage.staff), isFalse);
    });

    test('owners can open every page', () {
      const owner = AppUser(
        uid: 'o1',
        email: 'owner@example.com',
        name: 'Owner',
        mobileNumber: '',
        role: UserRole.shopOwner,
      );
      for (final page in ShopPage.navigationOrder) {
        expect(owner.canAccessPage(page), isTrue);
      }
    });

    test('lands each role on the first page they may open', () {
      expect(
        _staff([ShopPage.dashboard, ShopPage.products]).firstAllowedRoute,
        '/shop',
      );
      expect(
        _staff([ShopPage.orders, ShopPage.analytics]).firstAllowedRoute,
        '/shop/purchases',
      );
      expect(_staff([ShopPage.analytics]).firstAllowedRoute, '/shop/analytics');
      expect(_staff(const []).firstAllowedRoute, ShopPage.noAccessRoute);
    });

    test('maps routes to pages for the router guard', () {
      expect(ShopPage.pageForLocation('/shop'), ShopPage.dashboard);
      expect(ShopPage.pageForLocation('/shop/purchases'), ShopPage.orders);
      expect(ShopPage.pageForLocation('/shop/products/new'), ShopPage.products);
      expect(
        ShopPage.pageForLocation('/shop/products/p1/edit'),
        ShopPage.products,
      );
      expect(ShopPage.pageForLocation('/shop/analytics'), ShopPage.analytics);
      expect(ShopPage.pageForLocation('/shop/staff'), ShopPage.staff);
      expect(ShopPage.pageForLocation('/shop/unknown'), isNull);
    });

    test('parses the username and assigned pages from the API', () {
      final user = AppUser.fromJson({
        'uid': 's1',
        'email': 'c@staff.vegham.app',
        'name': 'Reshma',
        'role': 'SHOP_STAFF',
        'username': 'cashier.reshma',
        'staffRole': 'Cashier',
        'allowedPages': ['orders', 'analytics'],
      });
      expect(user.isStaff, isTrue);
      expect(user.username, 'cashier.reshma');
      expect(user.roleDisplayLabel, 'Cashier');
      expect(user.allowedPages, ['orders', 'analytics']);
    });
  });

  group('Username sign in', () {
    test('keeps emails and maps usernames to the staff login domain', () {
      expect(
        AuthRepository.resolveLoginEmail('Owner@Example.com '),
        'owner@example.com',
      );
      expect(
        AuthRepository.resolveLoginEmail(' Cashier.Reshma '),
        'cashier.reshma@staff.vegham.app',
      );
    });

    test('maps the admin username on the admin portal', () {
      expect(
        AuthRepository.resolveLoginEmail('admin', adminPortal: true),
        'admin@vegham.demo',
      );
    });

    test('validates usernames and identifiers', () {
      expect(AppValidators.staffUsername('cashier.reshma'), isNull);
      expect(AppValidators.staffUsername('ab'), isNotNull);
      expect(AppValidators.staffUsername('Has Space'), isNotNull);
      expect(AppValidators.usernameOrEmail('cashier.reshma'), isNull);
      expect(AppValidators.usernameOrEmail('owner@example.com'), isNull);
      expect(AppValidators.usernameOrEmail('bad@'), isNotNull);
      expect(AppValidators.usernameOrEmail(''), isNotNull);
    });
  });

  group('Analytics model', () {
    final model = ShopAnalyticsModel.fromJson({
      'rangeDays': 7,
      'totalSales': 120000,
      'totalOrders': 300,
      'todaySales': 1500,
      'todayOrders': 4,
      'yesterdaySales': 1000,
      'rangeSales': 9000,
      'previousRangeSales': 6000,
      'rangeOrders': 30,
      'averageOrderValue': 300,
      'totalCustomers': 24,
      'onlineCustomers': 4,
      'newCustomers': 3,
      'totalLoyaltyPoints': 5400,
      'salesSeries': [
        {'label': 'Mon', 'amount': 1200, 'orders': 4},
      ],
      'topProducts': [
        {'name': 'Rice', 'quantity': 12.5, 'revenue': 950},
      ],
      'paymentSplit': [
        {'method': 'UPI', 'amount': 5000, 'orders': 18},
      ],
      'topCustomers': [
        {'id': 'c1', 'name': 'Anjali', 'totalSpent': 2000, 'ordersCount': 5},
      ],
    });

    test('computes period-over-period changes', () {
      expect(model.rangeChangePercent, closeTo(50, 0.001));
      expect(model.todayChangePercent, closeTo(50, 0.001));
      expect(model.topProducts.single.name, 'Rice');
      expect(model.paymentSplit.single.method, 'UPI');
    });

    test('has no change percentage without a previous period', () {
      final empty = ShopAnalyticsModel.fromJson({});
      expect(empty.rangeChangePercent, isNull);
      expect(empty.salesSeries, isEmpty);
    });
  });

  for (final width in [320.0, 800.0, 1920.0]) {
    testWidgets('trend and ranking charts fit at ${width.toInt()}px', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  AppAreaChart(
                    labels: List.generate(30, (i) => '${i + 1} Dec'),
                    values: List.generate(30, (i) => 1000.0 + i * 130),
                    valueFormatter: (v) => '₹${v.round()}',
                  ),
                  const AppAreaChart(
                    labels: ['Only'],
                    values: [0],
                    valueFormatter: _plain,
                  ),
                  const AppRankedBars(
                    data: [
                      RankedBarDatum(
                        label: 'A very long product name that should ellipsize',
                        value: 900,
                        valueLabel: '₹900',
                        caption: '12 units sold',
                      ),
                      RankedBarDatum(label: 'Rice', value: 0, valueLabel: '₹0'),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
    });
  }
}

String _plain(double value) => value.toStringAsFixed(0);
