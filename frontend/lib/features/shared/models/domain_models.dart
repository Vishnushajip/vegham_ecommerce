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
    profile,
    settings,
  ];

  static const _routes = {
    dashboard: '/shop',
    orders: '/shop/purchases',
    products: '/shop/products',
    customers: '/shop/customers',
    analytics: '/shop/analytics',
    staff: '/shop/staff',
    profile: '/shop/profile',
    settings: '/shop/settings',
  };

  static String routeFor(String page) => _routes[page] ?? '/shop/profile';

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

  bool get isAdmin => role == UserRole.admin;
  bool get isShopOwner => role == UserRole.shopOwner;
  bool get isStaff => role == UserRole.shopStaff;

  bool canAccessPage(String page) {
    if (isAdmin || isShopOwner) return true;
    if (page == ShopPage.staff) return false;
    return allowedPages.contains(page);
  }

  String get roleDisplayLabel => isAdmin
      ? 'Administrator'
      : (isStaff ? (staffRole ?? 'Staff') : 'Shop Owner');

  String get firstAllowedRoute {
    if (isAdmin) return '/admin';
    for (final page in ShopPage.navigationOrder) {
      if (canAccessPage(page)) return ShopPage.routeFor(page);
    }
    return ShopPage.routeFor(ShopPage.profile);
  }

  AppUser copyWith({String? shopId}) => AppUser(
    uid: uid,
    email: email,
    name: name,
    mobileNumber: mobileNumber,
    role: role,
    username: username,
    shopId: shopId ?? this.shopId,
    staffRole: staffRole,
    allowedPages: allowedPages,
  );

  factory AppUser.fromJson(Map<String, dynamic> json) {
    final role = UserRole.fromValue(json['role'] as String?);
    final rawPages = json['allowedPages'];
    final pages = rawPages is List
        ? rawPages.map((e) => e.toString()).toList()
        : ShopPage.assignableKeys;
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
