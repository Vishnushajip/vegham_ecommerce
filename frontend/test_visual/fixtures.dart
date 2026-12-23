import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vegham_ecommerce/core/constants/app_constants.dart';
import 'package:vegham_ecommerce/features/admin/analytics/repositories/platform_analytics_repository.dart';
import 'package:vegham_ecommerce/features/admin/dashboard/admin_dashboard_viewmodel.dart';
import 'package:vegham_ecommerce/features/admin/shops/repositories/shop_repository.dart';
import 'package:vegham_ecommerce/features/admin/shops/viewmodels/admin_shops_viewmodel.dart';
import 'package:vegham_ecommerce/features/admin/team/models/iam_models.dart';
import 'package:vegham_ecommerce/features/admin/team/repositories/iam_repository.dart';
import 'package:vegham_ecommerce/features/auth/viewmodels/auth_viewmodel.dart';
import 'package:vegham_ecommerce/features/shared/models/domain_models.dart';
import 'package:vegham_ecommerce/features/shared/repositories/category_repository.dart';
import 'package:vegham_ecommerce/features/shop/customers/repositories/customers_repository.dart';
import 'package:vegham_ecommerce/features/shop/orders/repositories/orders_repository.dart';
import 'package:vegham_ecommerce/features/shop/products/repositories/product_repository.dart';
import 'package:vegham_ecommerce/features/shop/products/viewmodels/products_viewmodel.dart';
import 'package:vegham_ecommerce/features/shop/staff/repositories/staff_repository.dart';
import 'package:vegham_ecommerce/services/api/api_client.dart';
import 'package:vegham_ecommerce/services/connectivity/connectivity_service.dart';

Future<void> loadVisualFonts() async {
  const windows = 'C:/Windows/Fonts';
  final flutterRoot = File(Platform.resolvedExecutable).parent.parent.parent;
  final materialIcons =
      '${flutterRoot.path}/material_fonts/materialicons-regular.otf';
  final weights = {
    'regular': 'segoeui.ttf',
    '300': 'segoeuil.ttf',
    '400': 'segoeui.ttf',
    '500': 'seguisb.ttf',
    '600': 'seguisb.ttf',
    '700': 'segoeuib.ttf',
    '800': 'segoeuib.ttf',
    '900': 'segoeuib.ttf',
  };
  for (final entry in weights.entries) {
    final bytes = File('$windows/${entry.value}').readAsBytesSync();
    final loader = FontLoader('Outfit_${entry.key}')
      ..addFont(Future.value(ByteData.sublistView(bytes)));
    await loader.load();
  }
  for (final family in ['Roboto', 'Segoe UI']) {
    final loader = FontLoader(family)
      ..addFont(
        Future.value(
          ByteData.sublistView(File('$windows/segoeui.ttf').readAsBytesSync()),
        ),
      );
    await loader.load();
  }
  final icons = FontLoader('MaterialIcons')
    ..addFont(
      Future.value(ByteData.sublistView(File(materialIcons).readAsBytesSync())),
    );
  await icons.load();
}

const owner = AppUser(
  uid: 'owner-a',
  email: 'rafi@malabarfresh.in',
  name: 'Mohammed Rafi',
  mobileNumber: '+919847123456',
  role: UserRole.shopOwner,
  shopId: 'shop-a',
);

const admin = AppUser(
  uid: 'admin-1',
  email: 'admin@vegham.demo',
  name: 'Platform Admin',
  mobileNumber: '+919800000000',
  role: UserRole.admin,
  isSuperAdmin: true,
);

const analyst = AppUser(
  uid: 'admin-2',
  email: 'meera@staff.vegham.app',
  name: 'Meera Krishnan',
  mobileNumber: '',
  role: UserRole.admin,
  username: 'meera',
  permissions: ['analytics.view'],
  roleNames: ['Sales analyst'],
);

ShopModel shopFixture({
  String id = 'shop-a',
  String name = 'Malabar Fresh Mart',
  String ownerName = 'Mohammed Rafi',
  String zone = 'Zone 1',
  ShopApprovalStatus status = ShopApprovalStatus.approved,
  bool active = true,
  String? reason,
}) => ShopModel(
  id: id,
  ownerId: 'owner-$id',
  ownerName: ownerName,
  shopName: name,
  mobileNumber: '+919847123456',
  email: 'contact@${id.replaceAll('-', '')}.in',
  categoryId: 'groceries',
  address: '14/220 Mavoor Road, Kozhikode, Kerala 673004',
  deliveryZone: zone,
  latitude: 11.2588,
  longitude: 75.7804,
  approvalStatus: status,
  isActive: active,
  rejectionReason: reason,
  createdAt: '2026-11-02T10:00:00.000Z',
  updatedAt: '2026-12-01T10:00:00.000Z',
);

final shop = shopFixture();

final shops = [
  shop,
  shopFixture(
    id: 'shop-b',
    name: 'Kochi Organic Basket',
    ownerName: 'Anitha Menon',
    zone: 'Zone 3',
    status: ShopApprovalStatus.pending,
    active: false,
  ),
  shopFixture(
    id: 'shop-c',
    name: 'Thrissur Spice Traders and Wholesale Grocers',
    ownerName: 'Joseph Varghese',
    zone: 'Zone 2',
    active: false,
  ),
  shopFixture(
    id: 'shop-d',
    name: 'Kannur Fish Market',
    ownerName: 'Nisha Pradeep',
    zone: 'Zone 5',
    status: ShopApprovalStatus.rejected,
    active: false,
    reason: 'Shop photograph does not match the registered address.',
  ),
];

const categories = [
  CategoryModel(id: 'groceries', name: 'Groceries', type: 'BOTH'),
  CategoryModel(id: 'fruits', name: 'Fruits', type: 'PRODUCT'),
  CategoryModel(id: 'vegetables', name: 'Vegetables', type: 'PRODUCT'),
];

ProductModel product(
  int n,
  String name, {
  double price = 120,
  double? offer,
  double qty = 12,
  String unit = 'kg',
  bool available = true,
  String category = 'fruits',
}) => ProductModel(
  id: 'p$n',
  shopId: 'shop-a',
  name: name,
  categoryId: category,
  sellingPrice: price,
  offerPrice: offer,
  unit: unit,
  availableQuantity: qty,
  description: 'Fresh stock sourced this week from local farms.',
  isAvailable: available,
  createdAt: '2026-12-01T00:00:00.000Z',
  updatedAt: '2026-12-20T00:00:00.000Z',
);

final products = [
  product(1, 'Alphonso Mangoes', price: 380, offer: 349, qty: 8),
  product(
    2,
    'Kerala Matta Rice (Rosematta)',
    price: 76,
    qty: 140,
    category: 'groceries',
  ),
  product(3, 'Nendran Banana', price: 68, qty: 0, available: false),
  product(
    4,
    'Wayanad Filter Coffee Powder',
    price: 295,
    offer: 270,
    qty: 22,
    unit: 'pack',
    category: 'groceries',
  ),
  product(5, 'Tender Coconut', price: 45, qty: 60, unit: 'piece'),
  product(6, 'Shallots', price: 92, qty: 3, category: 'vegetables'),
];

OrderModel order(int n, String customer, double total, String method) =>
    OrderModel(
      id: 'o$n',
      orderNumber: 'ORD-24$n$n',
      customerId: 'c$n',
      customerName: customer,
      items: [
        const OrderItemModel(
          name: 'Kerala Matta Rice (Rosematta)',
          quantity: 2,
          unit: 'kg',
          unitPrice: 76,
          lineTotal: 152,
        ),
        OrderItemModel(
          name: 'Alphonso Mangoes',
          quantity: 1,
          unit: 'kg',
          unitPrice: total - 152,
          lineTotal: total - 152,
        ),
      ],
      itemsSummary: 'Matta Rice, Alphonso Mangoes',
      totalAmount: total,
      pointsEarned: total ~/ 10,
      paymentMethod: method,
      status: 'COMPLETED',
      createdAt: '2026-12-22T0$n:15:00.000Z',
    );

final orders = [
  order(1, 'Anjali Nair', 501, 'UPI'),
  order(2, 'Faisal Rahman', 1240, 'CASH'),
  order(3, 'Sreelakshmi Pillai', 388, 'CARD'),
  order(4, 'Arjun Das', 760, 'UPI'),
];

final analytics = ShopAnalyticsModel.fromJson({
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
      {
        'label': ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][i],
        'amount': 3000.0 + (i * 450) + (i.isEven ? 600 : 0),
        'orders': 8 + i,
      },
  ],
  'topProducts': [
    {
      'name': 'Kerala Matta Rice (Rosematta)',
      'quantity': 41.5,
      'revenue': 3154,
    },
    {'name': 'Wayanad Filter Coffee Powder', 'quantity': 9, 'revenue': 2655},
    {'name': 'Alphonso Mangoes', 'quantity': 6, 'revenue': 2094},
  ],
  'paymentSplit': [
    {'method': 'UPI', 'amount': 17000, 'orders': 52},
    {'method': 'CASH', 'amount': 10250, 'orders': 34},
    {'method': 'CARD', 'amount': 4000, 'orders': 10},
  ],
  'topCustomers': [
    {'id': 'c1', 'name': 'Anjali Nair', 'totalSpent': 5400, 'ordersCount': 14},
    {'id': 'c2', 'name': 'Faisal Rahman', 'totalSpent': 8100, 'ordersCount': 9},
  ],
});

class FakeOrders implements OrdersRepository {
  @override
  Future<ShopAnalyticsModel> fetchAnalytics({
    int days = 7,
    String? shopId,
  }) async => analytics;

  @override
  Future<PaginatedPayload<OrderModel>> fetchOrders({
    String? customerId,
    String? orderNumber,
    String? shopId,
    String? cursor,
    int limit = 20,
  }) async => PaginatedPayload(items: orders, nextCursor: null, hasMore: false);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const customers = [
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
  CustomerModel(
    id: 'c3',
    shopId: 'shop-a',
    name: 'Sreelakshmi Pillai',
    username: 'sree.pillai',
    phone: '+91 94460 55667',
    email: 'sree@example.com',
    isOnline: false,
    loyaltyPoints: 120,
    totalSpent: 1880,
    ordersCount: 4,
    lastActiveAt: '2026-12-18T09:00:00.000Z',
    createdAt: '2026-11-21T09:00:00.000Z',
  ),
];

class FakeCustomers implements CustomersRepository {
  @override
  Future<PaginatedPayload<CustomerModel>> fetchCustomers({
    String? search,
    bool? isOnline,
    String? shopId,
    String? cursor,
    int limit = 20,
  }) async => const PaginatedPayload(
    items: customers,
    nextCursor: null,
    hasMore: false,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeStaff implements StaffRepository {
  @override
  Future<List<StaffMemberModel>> fetchStaff() async => const [
    StaffMemberModel(
      uid: 's3',
      username: 'delivery.malabar',
      email: 'delivery.malabar@staff.vegham.app',
      name: 'Arjun Menon',
      mobileNumber: '+919847200003',
      staffRole: 'Delivery Supervisor',
      allowedPages: ['orders', 'customers'],
      shopId: 'shop-a',
      accountStatus: 'ACTIVE',
      createdAt: '2026-12-02T00:00:00.000Z',
      updatedAt: '2026-12-02T00:00:00.000Z',
    ),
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
    StaffMemberModel(
      uid: 's2',
      username: 'manager.malabar',
      email: 'manager.malabar@staff.vegham.app',
      name: 'Vishnu Prasad',
      mobileNumber: '+919847200001',
      staffRole: 'Shop Manager',
      allowedPages: [
        'dashboard',
        'orders',
        'products',
        'customers',
        'analytics',
      ],
      shopId: 'shop-a',
      accountStatus: 'SUSPENDED',
      createdAt: '2026-12-01T00:00:00.000Z',
      updatedAt: '2026-12-01T00:00:00.000Z',
    ),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeProductRepo implements ProductRepository {
  @override
  Future<PaginatedPayload<ProductModel>> fetchProducts({
    String? shopId,
    String? categoryId,
    bool? isAvailable,
    String? search,
    String? cursor,
    int limit = 20,
    CancelToken? cancelToken,
  }) async =>
      PaginatedPayload(items: products, nextCursor: null, hasMore: false);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Map<String, dynamic> _platformShop(
  ShopModel shop, {
  required double totalSales,
  required int totalOrders,
  required int customers,
  required double rangeSales,
  required int rangeOrders,
}) => {
  'shopId': shop.id,
  'shopName': shop.shopName,
  'ownerName': shop.ownerName,
  'deliveryZone': shop.deliveryZone,
  'photographPath': null,
  'approvalStatus': shop.approvalStatus.value,
  'isActive': shop.isActive,
  'totalSales': totalSales,
  'totalOrders': totalOrders,
  'customers': customers,
  'rangeSales': rangeSales,
  'rangeOrders': rangeOrders,
};

final platformAnalytics = PlatformAnalyticsModel.fromJson({
  'rangeDays': 30,
  'generatedAt': '2026-12-22T09:00:00.000Z',
  'totalSales': 845000,
  'totalOrders': 2210,
  'totalCustomers': 312,
  'totalShops': 4,
  'activeShops': 1,
  'rangeSales': 126500,
  'rangeOrders': 402,
  'previousRangeSales': 110200,
  'averageOrderValue': 314.68,
  'newCustomers': 28,
  'salesSeries': [
    for (var i = 0; i < 30; i++)
      {
        'label': '${i + 1} Dec',
        'amount': 2800.0 + (i * 95) + (i % 4 == 0 ? 900 : 0),
        'orders': 10 + i % 6,
      },
  ],
  'shops': [
    _platformShop(
      shops[0],
      totalSales: 512000,
      totalOrders: 1320,
      customers: 118,
      rangeSales: 74200,
      rangeOrders: 236,
    ),
    _platformShop(
      shops[2],
      totalSales: 298000,
      totalOrders: 790,
      customers: 164,
      rangeSales: 46800,
      rangeOrders: 151,
    ),
    _platformShop(
      shops[1],
      totalSales: 35000,
      totalOrders: 100,
      customers: 30,
      rangeSales: 5500,
      rangeOrders: 15,
    ),
    _platformShop(
      shops[3],
      totalSales: 0,
      totalOrders: 0,
      customers: 0,
      rangeSales: 0,
      rangeOrders: 0,
    ),
  ],
  'topShopBySales': {
    'shopId': shops[0].id,
    'shopName': shops[0].shopName,
    'amount': 512000,
  },
  'topShopByCustomers': {
    'shopId': shops[2].id,
    'shopName': shops[2].shopName,
    'customers': 164,
  },
});

final platformSummary = PlatformSummaryModel.fromJson({
  'totalSales': 845000,
  'totalOrders': 2210,
  'totalCustomers': 312,
  'rangeDays': 30,
  'rangeSales': 126500,
  'previousRangeSales': 110200,
  'topShops': [
    for (final row in platformAnalytics.shops)
      if (row.totalSales > 0)
        {
          'shopId': row.shopId,
          'shopName': row.shopName,
          'totalSales': row.totalSales,
          'customers': row.customers,
        },
  ],
});

class FakePlatformAnalytics implements PlatformAnalyticsRepository {
  @override
  Future<PlatformAnalyticsModel> fetchAnalytics({required int days}) async =>
      platformAnalytics;

  @override
  Future<PlatformSummaryModel> fetchSummary() async => platformSummary;

  @override
  Future<PaginatedPayload<PlatformCustomer>> fetchCustomers({
    String? shopId,
    String? search,
    bool? isOnline,
    String? cursor,
    int limit = 20,
    CancelToken? cancelToken,
  }) async => PaginatedPayload(
    items: [
      for (final customer in customers)
        if (isOnline == null || customer.isOnline == isOnline)
          PlatformCustomer(customer: customer, shopName: shop.shopName),
    ],
    nextCursor: null,
    hasMore: false,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeShopRepo implements ShopRepository {
  @override
  Future<ShopModel> fetchShop(String shopId) async =>
      shops.firstWhere((s) => s.id == shopId, orElse: () => shop);

  @override
  Future<ShopOwnerAccount> fetchShopOwner(String shopId) async =>
      ShopOwnerAccount(
        uid: 'owner-$shopId',
        name: shop.ownerName,
        email: shop.email,
        mobileNumber: shop.mobileNumber,
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Map<String, dynamic> _module(
  String key,
  String label,
  String description,
  List<String> actions,
) => {
  'key': key,
  'label': label,
  'description': description,
  'actions': [
    for (final action in actions)
      {'action': action, 'key': '$key.$action', 'grantable': true},
  ],
};

final permissionCatalog = PermissionCatalog.fromJson({
  'modules': [
    _module('dashboard', 'Dashboard', 'Platform totals and shop activity.', [
      'view',
      'manage',
    ]),
    _module('analytics', 'Analytics', 'Sales, top shops and customers.', [
      'view',
    ]),
    _module('shops', 'Shop Management', 'Registrations, approvals, status.', [
      'view',
      'create',
      'edit',
      'delete',
      'approve',
      'reject',
      'activate',
      'deactivate',
      'manage',
    ]),
    _module('users', 'Team Management', 'Administrator accounts.', [
      'view',
      'create',
      'edit',
      'delete',
      'activate',
      'deactivate',
      'manage',
    ]),
    _module('roles', 'Role Management', 'Custom roles and permissions.', [
      'view',
      'create',
      'edit',
      'delete',
    ]),
  ],
});

final teamRoles = [
  TeamRole.fromJson({
    'id': superAdminRoleId,
    'name': 'Super Admin',
    'description': 'Full access to everything, including the team.',
    'permissions': <String>[],
    'isActive': true,
    'isSystem': true,
    'memberCount': 1,
    'updatedAt': '2026-12-01T00:00:00.000Z',
  }),
  TeamRole.fromJson({
    'id': 'role-reviewer',
    'name': 'Shop reviewer',
    'description': 'Reviews new shop registrations.',
    'permissions': ['dashboard.view', 'shops.view', 'shops.approve'],
    'isActive': true,
    'isPreset': true,
    'memberCount': 2,
    'updatedAt': '2026-12-05T00:00:00.000Z',
  }),
  TeamRole.fromJson({
    'id': 'role-analyst',
    'name': 'Sales analyst',
    'description': 'Reads sales and customer analytics only.',
    'permissions': ['analytics.view'],
    'isActive': true,
    'memberCount': 1,
    'updatedAt': '2026-12-10T00:00:00.000Z',
  }),
];

final teamMembers = [
  TeamMember.fromJson({
    'uid': 'admin-1',
    'name': 'Platform Admin',
    'email': 'admin@vegham.demo',
    'username': '',
    'loginEmail': 'admin@vegham.demo',
    'roleIds': [superAdminRoleId],
    'roles': [
      {'id': superAdminRoleId, 'name': 'Super Admin', 'isActive': true},
    ],
    'isSuperAdmin': true,
    'accountStatus': 'ACTIVE',
    'lastLoginAt': '2026-12-22T08:00:00.000Z',
    'createdAt': '2026-10-01T00:00:00.000Z',
  }),
  TeamMember.fromJson({
    'uid': 'admin-2',
    'name': 'Meera Krishnan',
    'email': 'meera@example.com',
    'username': 'meera',
    'loginEmail': 'meera@staff.vegham.app',
    'jobTitle': 'Sales analyst',
    'roleIds': ['role-analyst'],
    'roles': [
      {'id': 'role-analyst', 'name': 'Sales analyst', 'isActive': true},
    ],
    'accountStatus': 'ACTIVE',
    'mustChangePassword': true,
    'createdAt': '2026-12-10T00:00:00.000Z',
  }),
  TeamMember.fromJson({
    'uid': 'admin-3',
    'name': 'Rahul Varma',
    'email': 'rahul@example.com',
    'username': 'rahul.v',
    'loginEmail': 'rahul.v@staff.vegham.app',
    'jobTitle': 'Onboarding',
    'roleIds': ['role-reviewer'],
    'roles': [
      {'id': 'role-reviewer', 'name': 'Shop reviewer', 'isActive': true},
    ],
    'accountStatus': 'SUSPENDED',
    'lastLoginAt': '2026-12-12T08:00:00.000Z',
    'createdAt': '2026-11-01T00:00:00.000Z',
  }),
];

class FakeIam implements IamRepository {
  @override
  Future<PermissionCatalog> fetchCatalog({bool forceRefresh = false}) async =>
      permissionCatalog;

  @override
  Future<List<TeamRole>> fetchRoles({bool forceRefresh = false}) async =>
      teamRoles;

  @override
  Future<PaginatedPayload<TeamMember>> fetchMembers({
    String? search,
    String? status,
    String? roleId,
    String? cursor,
    int limit = 24,
    CancelToken? cancelToken,
    bool forceRefresh = false,
  }) async => PaginatedPayload(
    items: [
      for (final member in teamMembers)
        if ((roleId == null || member.roleIds.contains(roleId)) &&
            (status == null || (status == 'ACTIVE') == member.isActive) &&
            (search == null ||
                member.name.toLowerCase().contains(search.toLowerCase())))
          member,
    ],
    nextCursor: null,
    hasMore: false,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeAuth extends AuthNotifier {
  FakeAuth(this.user, [this.authShop]);

  final AppUser? user;
  final ShopModel? authShop;

  @override
  AuthState build() =>
      AuthState(isInitializing: false, user: user, shop: authShop);
}

class FakeProducts extends ProductsNotifier {
  @override
  ProductsListState build() =>
      ProductsListState(isLoading: false, items: products);

  @override
  Future<void> refresh() async {}

  @override
  void scopeToShop(String? shopId) {}
}

class FakeShops extends AdminShopsNotifier {
  @override
  ShopsListState build() => ShopsListState(isLoading: false, items: shops);

  @override
  Future<void> refresh() async {}
}

class FakeDashboard extends AdminDashboardNotifier {
  @override
  Future<DashboardStatsModel> build() async => DashboardStatsModel(
    totalShops: 42,
    activeShops: 31,
    pendingShops: 6,
    rejectedShops: 3,
    totalProducts: 1284,
    updatedAt: '2026-12-22T09:00:00.000Z',
  );
}

class QuietConnectivity extends ConnectivityNotifier {
  @override
  NetworkState build() => const NetworkState();
}

List<Override> overridesFor(AppUser? user, {ShopModel? authShop}) => [
  authProvider.overrideWith(() => FakeAuth(user, authShop)),
  ...dataOverrides(),
];

List<Override> dataOverrides() => [
  connectivityProvider.overrideWith(QuietConnectivity.new),
  shopProductsProvider.overrideWith(FakeProducts.new),
  adminShopsProvider.overrideWith(FakeShops.new),
  adminDashboardProvider.overrideWith(FakeDashboard.new),
  pendingShopsPreviewProvider.overrideWith(
    (ref) async => [
      for (final s in shops)
        if (s.approvalStatus == ShopApprovalStatus.pending) s,
    ],
  ),
  categoriesProvider.overrideWith((ref) async => categories),
  ordersRepositoryProvider.overrideWithValue(FakeOrders()),
  customersRepositoryProvider.overrideWithValue(FakeCustomers()),
  staffRepositoryProvider.overrideWithValue(FakeStaff()),
  productRepositoryProvider.overrideWithValue(FakeProductRepo()),
  platformAnalyticsRepositoryProvider.overrideWithValue(
    FakePlatformAnalytics(),
  ),
  iamRepositoryProvider.overrideWithValue(FakeIam()),
  shopRepositoryProvider.overrideWithValue(FakeShopRepo()),
];
