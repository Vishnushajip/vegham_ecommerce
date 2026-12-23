import 'package:equatable/equatable.dart';

import '../../../core/constants/app_constants.dart';

class ShopPage {
  ShopPage._();

  static const dashboard = 'dashboard';
  static const orders = 'orders';
  static const products = 'products';
  static const customers = 'customers';
  static const analytics = 'analytics';
  static const staff = 'staff';
  static const profile = 'profile';
  static const settings = 'settings';

  static const assignableKeys = [
    dashboard,
    orders,
    products,
    customers,
    analytics,
    profile,
    settings,
  ];

  static const navigationOrder = [
    dashboard,
    orders,
    products,
    customers,
    analytics,
    staff,
  ];

  static const noAccessRoute = '/shop/no-access';

  static const _routes = {
    dashboard: '/shop',
    orders: '/shop/purchases',
    products: '/shop/products',
    customers: '/shop/customers',
    analytics: '/shop/analytics',
    staff: '/shop/staff',
  };

  static String routeFor(String page) => _routes[page] ?? noAccessRoute;

  static String? pageForLocation(String location) {
    for (final page in navigationOrder.reversed) {
      final route = _routes[page]!;
      if (route == '/shop') {
        if (location == '/shop') return page;
      } else if (location == route || location.startsWith('$route/')) {
        return page;
      }
    }
    return null;
  }
}

class AdminPage {
  AdminPage._();

  static const dashboard = 'dashboard';
  static const analytics = 'analytics';
  static const shops = 'shops';
  static const team = 'team';

  static const navigationOrder = [dashboard, analytics, shops, team];

  static const noAccessRoute = '/admin/no-access';

  static const _routes = {
    dashboard: '/admin',
    analytics: '/admin/analytics',
    shops: '/admin/shops',
    team: '/admin/team',
  };

  static const _requirements = {
    dashboard: ['dashboard.view'],
    analytics: ['analytics.view'],
    shops: ['shops.view'],
    team: ['users.view', 'roles.view'],
  };

  static const _labels = {
    dashboard: 'Dashboard',
    analytics: 'Analytics',
    shops: 'Shops',
    team: 'Team & Roles',
  };

  static String routeFor(String page) => _routes[page] ?? noAccessRoute;

  static String labelFor(String page) => _labels[page] ?? page;

  static List<String> requirementsFor(String page) =>
      _requirements[page] ?? const [];

  static List<String> pagesGrantedBy(Iterable<String> permissions) {
    final held = permissions.toSet();
    return [
      for (final page in navigationOrder)
        if (requirementsFor(page).any(held.contains)) page,
    ];
  }

  static String? pageForLocation(String location) {
    for (final page in navigationOrder.reversed) {
      final route = _routes[page]!;
      if (route == '/admin') {
        if (location == '/admin') return page;
      } else if (location == route || location.startsWith('$route/')) {
        return page;
      }
    }
    return null;
  }
}

class ViewSessionInfo extends Equatable {
  const ViewSessionInfo({
    required this.shopId,
    required this.shopName,
    required this.adminName,
    required this.expiresAt,
  });

  final String shopId;
  final String shopName;
  final String adminName;
  final DateTime expiresAt;

  factory ViewSessionInfo.fromJson(Map<String, dynamic> json) {
    return ViewSessionInfo(
      shopId: (json['shopId'] ?? '') as String,
      shopName: (json['shopName'] ?? '') as String,
      adminName: (json['adminName'] ?? '') as String,
      expiresAt:
          DateTime.tryParse((json['expiresAt'] ?? '') as String)?.toLocal() ??
          DateTime.now(),
    );
  }

  @override
  List<Object?> get props => [shopId, shopName, adminName, expiresAt];
}

class AppUser extends Equatable {
  const AppUser({
    required this.uid,
    required this.email,
    required this.name,
    required this.mobileNumber,
    required this.role,
    this.username,
    this.shopId,
    this.staffRole,
    this.allowedPages = ShopPage.assignableKeys,
    this.permissions = const [],
    this.roleNames = const [],
    this.isSuperAdmin = false,
    this.mustChangePassword = false,
    this.viewSession,
  });

  final String uid;
  final String email;
  final String name;
  final String mobileNumber;
  final UserRole role;
  final String? username;
  final String? shopId;
  final String? staffRole;
  final List<String> allowedPages;
  final List<String> permissions;
  final List<String> roleNames;
  final bool isSuperAdmin;
  final bool mustChangePassword;
  final ViewSessionInfo? viewSession;

  bool get isAdmin => role == UserRole.admin;
  bool get isShopOwner => role == UserRole.shopOwner;
  bool get isStaff => role == UserRole.shopStaff;
  bool get isViewSession => viewSession != null;

  bool get hasSyntheticLogin =>
      email.toLowerCase().endsWith('@${AppConstants.staffLoginDomain}');

  String get contactEmail => hasSyntheticLogin ? '' : email;

  bool can(String permission) {
    if (isSuperAdmin) return true;
    if (isShopOwner && !isViewSession) return true;
    return permissions.contains(permission);
  }

  bool canAny(Iterable<String> keys) => keys.any(can);

  bool canAccessPage(String page) {
    if (isAdmin) return true;
    if (page == ShopPage.staff) return isShopOwner && !isViewSession;
    if (isShopOwner) return true;
    return allowedPages.contains(page);
  }

  bool canAccessAdminPage(String page) {
    if (!isAdmin) return false;
    if (isSuperAdmin) return true;
    return canAny(AdminPage.requirementsFor(page));
  }

  String get roleDisplayLabel {
    if (isViewSession) return 'Viewing as administrator';
    if (isAdmin) {
      if (isSuperAdmin) return 'Super Admin';
      return roleNames.isEmpty ? 'Team member' : roleNames.join(', ');
    }
    if (isStaff) {
      return staffRole ?? (roleNames.isEmpty ? 'Staff' : roleNames.first);
    }
    return 'Shop Owner';
  }

  String get firstAllowedRoute {
    if (isAdmin) {
      for (final page in AdminPage.navigationOrder) {
        if (canAccessAdminPage(page)) return AdminPage.routeFor(page);
      }
      return AdminPage.noAccessRoute;
    }
    for (final page in ShopPage.navigationOrder) {
      if (canAccessPage(page)) return ShopPage.routeFor(page);
    }
    return ShopPage.noAccessRoute;
  }

  AppUser copyWith({String? shopId, bool? mustChangePassword}) => AppUser(
    uid: uid,
    email: email,
    name: name,
    mobileNumber: mobileNumber,
    role: role,
    username: username,
    shopId: shopId ?? this.shopId,
    staffRole: staffRole,
    allowedPages: allowedPages,
    permissions: permissions,
    roleNames: roleNames,
    isSuperAdmin: isSuperAdmin,
    mustChangePassword: mustChangePassword ?? this.mustChangePassword,
    viewSession: viewSession,
  );

  factory AppUser.fromJson(Map<String, dynamic> json) {
    final role = UserRole.fromValue(json['role'] as String?);
    final rawPages = json['allowedPages'];
    final pages = rawPages is List
        ? rawPages.map((e) => e.toString()).toList()
        : ShopPage.assignableKeys;
    final rawPermissions = json['permissions'];
    final hasPermissions = rawPermissions is List;
    final rawRoles = json['roles'];
    final rawSession = json['viewSession'];
    return AppUser(
      uid: (json['uid'] ?? json['id'] ?? '') as String,
      email: (json['email'] ?? '') as String,
      name: (json['name'] ?? '') as String,
      mobileNumber: (json['mobileNumber'] ?? '') as String,
      role: role,
      username: json['username'] as String?,
      shopId: json['shopId'] as String?,
      staffRole: json['staffRole'] as String?,
      allowedPages: pages,
      permissions: hasPermissions
          ? rawPermissions.map((e) => e.toString()).toList()
          : const [],
      roleNames: rawRoles is List
          ? rawRoles
                .whereType<Map>()
                .map((r) => (r['name'] ?? '').toString())
                .where((name) => name.isNotEmpty)
                .toList()
          : const [],
      isSuperAdmin: json['isSuperAdmin'] is bool
          ? json['isSuperAdmin'] as bool
          : role == UserRole.admin && !hasPermissions,
      mustChangePassword: json['mustChangePassword'] == true,
      viewSession: rawSession is Map<String, dynamic>
          ? ViewSessionInfo.fromJson(rawSession)
          : null,
    );
  }

  @override
  List<Object?> get props => [
    uid,
    email,
    name,
    mobileNumber,
    role,
    username,
    shopId,
    staffRole,
    allowedPages,
    permissions,
    roleNames,
    isSuperAdmin,
    mustChangePassword,
    viewSession,
  ];
}

class CategoryModel extends Equatable {
  const CategoryModel({
    required this.id,
    required this.name,
    required this.type,
  });

  final String id;
  final String name;
  final String type;

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: json['id'] as String,
      name: json['name'] as String,
      type: (json['type'] ?? 'BOTH') as String,
    );
  }

  @override
  List<Object?> get props => [id, name, type];
}

class ShopModel extends Equatable {
  const ShopModel({
    required this.id,
    required this.ownerId,
    required this.ownerName,
    required this.shopName,
    required this.mobileNumber,
    required this.email,
    required this.categoryId,
    required this.address,
    required this.deliveryZone,
    this.photographPath,
    required this.latitude,
    required this.longitude,
    required this.approvalStatus,
    required this.isActive,
    this.rejectionReason,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String ownerId;
  final String ownerName;
  final String shopName;
  final String mobileNumber;
  final String email;
  final String categoryId;
  final String address;
  final String deliveryZone;
  final String? photographPath;
  final double latitude;
  final double longitude;
  final ShopApprovalStatus approvalStatus;
  final bool isActive;
  final String? rejectionReason;
  final String createdAt;
  final String updatedAt;

  bool get canManageProducts =>
      approvalStatus == ShopApprovalStatus.approved && isActive;

  ShopModel applyEdits(Map<String, dynamic> edits) {
    String text(String key, String fallback) =>
        edits[key] is String ? edits[key] as String : fallback;
    double number(String key, double fallback) =>
        edits[key] is num ? (edits[key] as num).toDouble() : fallback;
    return ShopModel(
      id: id,
      ownerId: ownerId,
      ownerName: text('ownerName', ownerName),
      shopName: text('shopName', shopName),
      mobileNumber: text('mobileNumber', mobileNumber),
      email: text('email', email),
      categoryId: text('categoryId', categoryId),
      address: text('address', address),
      deliveryZone: text('deliveryZone', deliveryZone),
      photographPath: edits['photographPath'] is String
          ? edits['photographPath'] as String
          : photographPath,
      latitude: number('latitude', latitude),
      longitude: number('longitude', longitude),
      approvalStatus: approvalStatus,
      isActive: isActive,
      rejectionReason: rejectionReason,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  ShopModel withStatus({
    required ShopApprovalStatus approvalStatus,
    required bool isActive,
    String? rejectionReason,
  }) {
    return ShopModel(
      id: id,
      ownerId: ownerId,
      ownerName: ownerName,
      shopName: shopName,
      mobileNumber: mobileNumber,
      email: email,
      categoryId: categoryId,
      address: address,
      deliveryZone: deliveryZone,
      photographPath: photographPath,
      latitude: latitude,
      longitude: longitude,
      approvalStatus: approvalStatus,
      isActive: isActive,
      rejectionReason: rejectionReason,
      createdAt: createdAt,
      updatedAt: DateTime.now().toIso8601String(),
    );
  }

  factory ShopModel.fromJson(Map<String, dynamic> json) {
    return ShopModel(
      id: json['id'] as String,
      ownerId: (json['ownerId'] ?? '') as String,
      ownerName: (json['ownerName'] ?? '') as String,
      shopName: (json['shopName'] ?? '') as String,
      mobileNumber: (json['mobileNumber'] ?? '') as String,
      email: (json['email'] ?? '') as String,
      categoryId: (json['categoryId'] ?? '') as String,
      address: (json['address'] ?? '') as String,
      deliveryZone: (json['deliveryZone'] ?? 'Zone 1') as String,
      photographPath: json['photographPath'] as String?,
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0,
      approvalStatus: ShopApprovalStatus.fromValue(
        json['approvalStatus'] as String?,
      ),
      isActive: (json['isActive'] as bool?) ?? false,
      rejectionReason: json['rejectionReason'] as String?,
      createdAt: (json['createdAt'] ?? '') as String,
      updatedAt: (json['updatedAt'] ?? '') as String,
    );
  }

  @override
  List<Object?> get props => [
    id,
    ownerId,
    ownerName,
    shopName,
    mobileNumber,
    email,
    categoryId,
    address,
    deliveryZone,
    photographPath,
    latitude,
    longitude,
    approvalStatus,
    isActive,
    rejectionReason,
    createdAt,
    updatedAt,
  ];
}

class ProductModel extends Equatable {
  const ProductModel({
    required this.id,
    required this.shopId,
    required this.name,
    required this.categoryId,
    this.imagePath,
    required this.sellingPrice,
    this.offerPrice,
    required this.unit,
    required this.availableQuantity,
    required this.description,
    required this.isAvailable,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String shopId;
  final String name;
  final String categoryId;
  final String? imagePath;
  final double sellingPrice;
  final double? offerPrice;
  final String unit;
  final double availableQuantity;
  final String description;
  final bool isAvailable;
  final String createdAt;
  final String updatedAt;

  bool get isOutOfStock => availableQuantity <= 0 || !isAvailable;
  bool get hasOffer => offerPrice != null && offerPrice! < sellingPrice;

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      id: json['id'] as String,
      shopId: (json['shopId'] ?? '') as String,
      name: (json['name'] ?? '') as String,
      categoryId: (json['categoryId'] ?? '') as String,
      imagePath: json['imagePath'] as String?,
      sellingPrice: (json['sellingPrice'] as num?)?.toDouble() ?? 0,
      offerPrice: (json['offerPrice'] as num?)?.toDouble(),
      unit: (json['unit'] ?? 'piece') as String,
      availableQuantity: (json['availableQuantity'] as num?)?.toDouble() ?? 0,
      description: (json['description'] ?? '') as String,
      isAvailable: (json['isAvailable'] as bool?) ?? false,
      createdAt: (json['createdAt'] ?? '') as String,
      updatedAt: (json['updatedAt'] ?? '') as String,
    );
  }

  @override
  List<Object?> get props => [
    id,
    shopId,
    name,
    categoryId,
    imagePath,
    sellingPrice,
    offerPrice,
    unit,
    availableQuantity,
    description,
    isAvailable,
    createdAt,
    updatedAt,
  ];
}

class DashboardStatsModel extends Equatable {
  const DashboardStatsModel({
    required this.totalShops,
    required this.activeShops,
    required this.pendingShops,
    required this.rejectedShops,
    required this.totalProducts,
    required this.updatedAt,
  });

  final int totalShops;
  final int activeShops;
  final int pendingShops;
  final int rejectedShops;
  final int totalProducts;
  final String updatedAt;

  factory DashboardStatsModel.fromJson(Map<String, dynamic> json) {
    return DashboardStatsModel(
      totalShops: (json['totalShops'] as num?)?.toInt() ?? 0,
      activeShops: (json['activeShops'] as num?)?.toInt() ?? 0,
      pendingShops: (json['pendingShops'] as num?)?.toInt() ?? 0,
      rejectedShops: (json['rejectedShops'] as num?)?.toInt() ?? 0,
      totalProducts: (json['totalProducts'] as num?)?.toInt() ?? 0,
      updatedAt: (json['updatedAt'] ?? '') as String,
    );
  }

  @override
  List<Object?> get props => [
    totalShops,
    activeShops,
    pendingShops,
    rejectedShops,
    totalProducts,
    updatedAt,
  ];
}
