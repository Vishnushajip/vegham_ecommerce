import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vegham_ecommerce/core/constants/app_constants.dart';
import 'package:vegham_ecommerce/core/theme/app_theme.dart';
import 'package:vegham_ecommerce/features/auth/viewmodels/auth_viewmodel.dart';
import 'package:vegham_ecommerce/features/shared/models/domain_models.dart';
import 'package:vegham_ecommerce/features/shared/repositories/category_repository.dart';
import 'package:vegham_ecommerce/features/shop/analytics/shop_analytics_view.dart';
import 'package:vegham_ecommerce/features/shop/customers/repositories/customers_repository.dart';
import 'package:vegham_ecommerce/features/shop/customers/shop_customers_view.dart';
import 'package:vegham_ecommerce/features/shop/dashboard/shop_dashboard_view.dart';
import 'package:vegham_ecommerce/features/shop/orders/repositories/orders_repository.dart';
import 'package:vegham_ecommerce/features/shop/orders/shop_orders_view.dart';
import 'package:vegham_ecommerce/features/shop/products/viewmodels/products_viewmodel.dart';
import 'package:vegham_ecommerce/features/shop/products/views/shop_products_view.dart';
import 'package:vegham_ecommerce/features/shop/staff/repositories/staff_repository.dart';
import 'package:vegham_ecommerce/features/shop/staff/shop_staff_view.dart';
import 'package:vegham_ecommerce/services/api/api_client.dart';

const _shop = ShopModel(
  id: 'shop-a',
  ownerId: 'owner-a',
  ownerName: 'Mohammed Rafi',
  shopName: 'Malabar Fresh Mart',
  mobileNumber: '+919847123456',
  email: 'owner@example.com',
  categoryId: 'groceries',
  address: 'Calicut',
  deliveryZone: 'Zone 1',
  latitude: 11.2,
  longitude: 75.7,
  approvalStatus: ShopApprovalStatus.approved,
  isActive: true,
  createdAt: '2026-01-01T00:00:00.000Z',
  updatedAt: '2026-01-01T00:00:00.000Z',
);

const _owner = AppUser(
  uid: 'owner-a',
  email: 'owner@example.com',
  name: 'Mohammed Rafi',
  mobileNumber: '',
  role: UserRole.shopOwner,
  shopId: 'shop-a',
);

const _storeKeeper = AppUser(
  uid: 'staff-1',
  email: 'stock@staff.vegham.app',
  name: 'Anwar Sadath',
  mobileNumber: '',
  role: UserRole.shopStaff,
  username: 'stock.malabar',
  shopId: 'shop-a',
  staffRole: 'Store Keeper',
  allowedPages: [ShopPage.dashboard, ShopPage.products],
  permissions: [
    'dashboard.view',
    'products.view',
    'products.create',
    'products.edit',
    'products.delete',
    'products.activate',
    'products.deactivate',
  ],
);

final _viewer = AppUser(
  uid: 'owner-a',
  email: 'owner@example.com',
  name: 'Mohammed Rafi',
  mobileNumber: '',
  role: UserRole.shopOwner,
  shopId: 'shop-a',
  permissions: const [
    'dashboard.view',
    'orders.view',
    'products.view',
    'customers.view',
    'analytics.view',
  ],
  viewSession: ViewSessionInfo(
    shopId: 'shop-a',
    shopName: 'Malabar Fresh Mart',
    adminName: 'Platform Admin',
    expiresAt: DateTime(2030),
  ),
);

OrderModel _order(int n, {String customer = 'Anjali Nair'}) => OrderModel(
  id: 'o$n',
  orderNumber: 'ORD-10$n',
  customerId: 'c1',
  customerName: customer,
  items: const [
    OrderItemModel(
      name: 'Matta Rice',
      quantity: 2,
      unit: 'kg',
      unitPrice: 76,
      lineTotal: 152,
    ),
  ],
  itemsSummary: 'Matta Rice (2 kg)',
  totalAmount: 152,
  pointsEarned: 15,
  paymentMethod: n.isEven ? 'UPI' : 'CASH',
  status: 'COMPLETED',
  createdAt: '2026-12-22T0$n:15:00.000Z',
);

final _analytics = ShopAnalyticsModel.fromJson({
  'rangeDays': 7,
  'totalSales': 245000.5,
  'totalOrders': 480,
  'todaySales': 4200,
  'todayOrders': 11,
  'yesterdaySales': 3800,
  'rangeSales': 31250,
  'previousRangeSales': 28000,
  'rangeOrders': 96,
  'averageOrderValue': 325.5,
  'totalCustomers': 24,
  'onlineCustomers': 5,
  'newCustomers': 4,
  'totalLoyaltyPoints': 18250,
  'salesSeries': [
    for (var i = 0; i < 7; i++)
      {'label': 'D$i', 'amount': 3000.0 + i * 450, 'orders': 8 + i},
  ],
  'topProducts': [
    {
      'name': 'Kerala Matta Rice (Rosematta)',
      'quantity': 41.5,
      'revenue': 3154,
    },
    {'name': 'Wayanad Filter Coffee Powder', 'quantity': 9, 'revenue': 2655},
  ],
  'paymentSplit': [
    {'method': 'UPI', 'amount': 17000, 'orders': 52},
    {'method': 'CASH', 'amount': 10250, 'orders': 34},
    {'method': 'CARD', 'amount': 4000, 'orders': 10},
  ],
  'topCustomers': [
    {'id': 'c1', 'name': 'Anjali Nair', 'totalSpent': 5400, 'ordersCount': 14},
  ],
});

class _FakeOrders implements OrdersRepository {
  int ordersCalls = 0;

  @override
  Future<ShopAnalyticsModel> fetchAnalytics({
    int days = 7,
    String? shopId,
  }) async => _analytics;

  @override
  Future<PaginatedPayload<OrderModel>> fetchOrders({
    String? customerId,
    String? orderNumber,
    String? shopId,
    String? cursor,
    int limit = 20,
  }) async {
    ordersCalls += 1;
    return PaginatedPayload(
      items: [for (var i = 1; i <= 4; i++) _order(i)],
      nextCursor: null,
      hasMore: false,
    );
  }
}

class _FakeCustomers implements CustomersRepository {
  int calls = 0;

  @override
  Future<PaginatedPayload<CustomerModel>> fetchCustomers({
    String? search,
    bool? isOnline,
    String? shopId,
    String? cursor,
    int limit = 20,
  }) async {
    calls += 1;
    return PaginatedPayload(
      items: const [
        CustomerModel(
          id: 'c1',
          shopId: 'shop-a',
          name: 'Anjali Nair',
          username: 'anjali.nair',
          phone: '+91 98470 11223',
          email: 'anjali.nair@example.com',
          isOnline: true,
          loyaltyPoints: 420,
          totalSpent: 5400,
          ordersCount: 14,
          lastActiveAt: '2026-12-22T09:00:00.000Z',
          createdAt: '2026-10-01T09:00:00.000Z',
        ),
        CustomerModel(
          id: 'c2',
          shopId: 'shop-a',
          name: 'Faisal Rahman',
          username: 'faisal.rahman',
          phone: '+91 97450 33445',
          email: 'faisal@example.com',
          isOnline: false,
          loyaltyPoints: 690,
          totalSpent: 8100,
          ordersCount: 9,
          lastActiveAt: '2026-12-20T09:00:00.000Z',
          createdAt: '2026-09-11T09:00:00.000Z',
        ),
      ],
      nextCursor: null,
      hasMore: false,
    );
  }
}

class _FakeStaff implements StaffRepository {
  @override
  Future<List<StaffMemberModel>> fetchStaff() async => const [
    StaffMemberModel(
      uid: 's1',
      username: 'cashier.malabar',
      email: 'cashier.malabar@staff.vegham.app',
      name: 'Reshma Nair',
      mobileNumber: '+919847200002',
      staffRole: 'Cashier',
      allowedPages: ['orders', 'analytics'],
      shopId: 'shop-a',
      accountStatus: 'ACTIVE',
      createdAt: '2026-12-01T00:00:00.000Z',
      updatedAt: '2026-12-01T00:00:00.000Z',
    ),
  ];

  @override
  Future<CreatedStaffResult> createStaff(Map<String, dynamic> payload) =>
      throw UnimplementedError();

  @override
  Future<StaffMemberModel> updateStaff(
    String uid,
    Map<String, dynamic> payload,
  ) => throw UnimplementedError();

  @override
  Future<String> resetPassword(String uid) => throw UnimplementedError();

  @override
  Future<void> deleteStaff(String uid) => throw UnimplementedError();
}

class _FakeAuth extends AuthNotifier {
  _FakeAuth(this._user);

  final AppUser _user;

  @override
  AuthState build() =>
      AuthState(isInitializing: false, user: _user, shop: _shop);
}

class _FakeProducts extends ProductsNotifier {
  @override
  ProductsListState build() => const ProductsListState(
    isLoading: false,
    items: [
      ProductModel(
        id: 'p1',
        shopId: 'shop-a',
        name: 'Alphonso Mangoes',
        categoryId: 'fruits',
        sellingPrice: 380,
        offerPrice: 349,
        unit: 'kg',
        availableQuantity: 8,
        description: 'Sweet',
        isAvailable: true,
        createdAt: '2026-01-01T00:00:00.000Z',
        updatedAt: '2026-01-01T00:00:00.000Z',
      ),
    ],
  );

  @override
  Future<void> refresh() async {}

  @override
  void scopeToShop(String? shopId) {}
}

Widget _host(
  Widget child, {
  AppUser user = _owner,
  _FakeOrders? orders,
  _FakeCustomers? customers,
}) {
  return ProviderScope(
    overrides: [
      authProvider.overrideWith(() => _FakeAuth(user)),
      shopProductsProvider.overrideWith(_FakeProducts.new),
      categoriesProvider.overrideWith((ref) async => const []),
      ordersRepositoryProvider.overrideWithValue(orders ?? _FakeOrders()),
      customersRepositoryProvider.overrideWithValue(
        customers ?? _FakeCustomers(),
      ),
      staffRepositoryProvider.overrideWithValue(_FakeStaff()),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(body: child),
    ),
  );
}

Future<void> _setWidth(WidgetTester tester, double width) async {
  tester.view.physicalSize = Size(width, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 2));
}

void main() {
  for (final width in [360.0, 820.0, 1440.0]) {
    group('shop pages at ${width.toInt()}px', () {
      testWidgets('dashboard shows live KPIs, charts and panels', (
        tester,
      ) async {
        await _setWidth(tester, width);
        await tester.pumpWidget(_host(const ShopDashboardView(shop: _shop)));
        await _settle(tester);

        expect(tester.takeException(), isNull);
        expect(find.text('Dashboard'), findsOneWidget);
        expect(find.textContaining('Your shop today'), findsOneWidget);
        expect(find.text("Today's sales"), findsOneWidget);
        expect(find.text('At a glance'), findsOneWidget);
        expect(find.text('Sales this week'), findsOneWidget);
        expect(find.text('Payment methods'), findsOneWidget);
        expect(find.text('Customers online'), findsOneWidget);
        expect(find.text('Recent purchases'), findsOneWidget);
        expect(find.text('Your team'), findsOneWidget);
      });

      testWidgets('analytics page renders every chart', (tester) async {
        await _setWidth(tester, width);
        await tester.pumpWidget(_host(const ShopAnalyticsView()));
        await _settle(tester);

        expect(tester.takeException(), isNull);
        expect(find.text('Sales trend'), findsOneWidget);
        expect(find.text('Payment methods'), findsOneWidget);
        expect(find.text('Purchases per day'), findsOneWidget);
        expect(find.text('Top sellers'), findsOneWidget);
        expect(find.text('Best customers'), findsOneWidget);
      });

      testWidgets('purchases page lists orders and opens details', (
        tester,
      ) async {
        await _setWidth(tester, width);
        await tester.pumpWidget(_host(const ShopOrdersView()));
        await _settle(tester);

        expect(tester.takeException(), isNull);
        expect(find.textContaining('ORD-101'), findsWidgets);

        await tester.tap(find.textContaining('ORD-101').first);
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('Paid by'), findsOneWidget);
        expect(find.text('Points earned'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('customers page opens purchase history for a customer', (
        tester,
      ) async {
        await _setWidth(tester, width);
        await tester.pumpWidget(_host(const ShopCustomersView()));
        await _settle(tester);

        expect(find.text('Anjali Nair'), findsOneWidget);
        expect(find.text('Online'), findsWidgets);
        expect(find.text('Offline'), findsWidgets);

        await tester.tap(find.text('Anjali Nair').first);
        await _settle(tester);

        expect(find.text('Purchase history'), findsOneWidget);
        expect(find.text('Total spent'), findsWidgets);
        expect(find.textContaining('ORD-101'), findsWidgets);
        expect(tester.takeException(), isNull);
      });

      testWidgets('staff page shows usernames and assigned pages', (
        tester,
      ) async {
        await _setWidth(tester, width);
        await tester.pumpWidget(_host(const ShopStaffView()));
        await _settle(tester);

        expect(tester.takeException(), isNull);
        expect(find.text('Reshma Nair'), findsOneWidget);
        expect(find.textContaining('@cashier.malabar'), findsOneWidget);
        expect(find.text('Purchases'), findsWidgets);
        expect(find.text('Analytics'), findsWidgets);
      });
    });
  }

  testWidgets('dashboard hides panels a staff role has no access to', (
    tester,
  ) async {
    await _setWidth(tester, 1440);
    final orders = _FakeOrders();
    final customers = _FakeCustomers();
    await tester.pumpWidget(
      _host(
        const ShopDashboardView(shop: _shop),
        user: _storeKeeper,
        orders: orders,
        customers: customers,
      ),
    );
    await _settle(tester);

    expect(tester.takeException(), isNull);
    expect(find.text("Today's sales"), findsOneWidget);
    expect(find.text('Customers online'), findsNothing);
    expect(find.text('Recent purchases'), findsNothing);
    expect(find.text('Your team'), findsNothing);
    expect(find.text('View Purchases'), findsNothing);
    expect(find.text('Add product'), findsOneWidget);
    expect(customers.calls, 0);
    expect(orders.ordersCalls, 0);
  });

  for (final width in [360.0, 1440.0]) {
    testWidgets('owners manage products at ${width.toInt()}px', (tester) async {
      await _setWidth(tester, width);
      await tester.pumpWidget(_host(const ShopProductsView(shop: _shop)));
      await _settle(tester);

      expect(tester.takeException(), isNull);
      expect(find.text('Alphonso Mangoes'), findsOneWidget);
      expect(find.text('Add product'), findsOneWidget);
      expect(find.byTooltip('Delete'), findsOneWidget);
      expect(find.byType(Switch), findsOneWidget);
    });

    testWidgets('a shop view session is read-only at ${width.toInt()}px', (
      tester,
    ) async {
      await _setWidth(tester, width);
      await tester.pumpWidget(
        _host(const ShopProductsView(shop: _shop), user: _viewer),
      );
      await _settle(tester);

      expect(tester.takeException(), isNull);
      expect(find.text('Alphonso Mangoes'), findsOneWidget);
      expect(find.text('Read-only view of the catalogue'), findsOneWidget);
      expect(find.text('Add product'), findsNothing);
      expect(find.byTooltip('Delete'), findsNothing);
      expect(find.byTooltip('Edit'), findsNothing);
      expect(find.byType(Switch), findsNothing);
      expect(find.text('Available'), findsWidgets);
    });
  }

  testWidgets('the dashboard names the shop during a view session', (
    tester,
  ) async {
    await _setWidth(tester, 1440);
    await tester.pumpWidget(
      _host(const ShopDashboardView(shop: _shop), user: _viewer),
    );
    await _settle(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('Malabar Fresh Mart'), findsWidgets);
    expect(find.textContaining('Read-only view'), findsOneWidget);
    expect(find.text('Add product'), findsNothing);
  });
}
