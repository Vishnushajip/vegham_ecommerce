import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../services/api/api_client.dart';

class CustomerModel {
  const CustomerModel({
    required this.id,
    required this.shopId,
    required this.name,
    required this.username,
    required this.phone,
    required this.email,
    required this.isOnline,
    required this.loyaltyPoints,
    required this.totalSpent,
    required this.ordersCount,
    required this.lastActiveAt,
    required this.createdAt,
  });

  final String id;
  final String shopId;
  final String name;
  final String username;
  final String phone;
  final String email;
  final bool isOnline;
  final int loyaltyPoints;
  final double totalSpent;
  final int ordersCount;
  final String lastActiveAt;
  final String createdAt;

  factory CustomerModel.fromJson(Map<String, dynamic> json) {
    return CustomerModel(
      id: (json['id'] ?? '') as String,
      shopId: (json['shopId'] ?? '') as String,
      name: (json['name'] ?? '') as String,
      username: (json['username'] ?? '') as String,
      phone: (json['phone'] ?? '') as String,
      email: (json['email'] ?? '') as String,
      isOnline: (json['isOnline'] as bool?) ?? false,
      loyaltyPoints: (json['loyaltyPoints'] as num?)?.toInt() ?? 0,
      totalSpent: (json['totalSpent'] as num?)?.toDouble() ?? 0,
      ordersCount: (json['ordersCount'] as num?)?.toInt() ?? 0,
      lastActiveAt: (json['lastActiveAt'] ?? '') as String,
      createdAt: (json['createdAt'] ?? '') as String,
    );
  }
}

class CustomerOrderModel {
  const CustomerOrderModel({
    required this.id,
    required this.orderNumber,
    required this.shopId,
    required this.customerId,
    required this.itemsSummary,
    required this.totalAmount,
    required this.pointsEarned,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String orderNumber;
  final String shopId;
  final String customerId;
  final String itemsSummary;
  final double totalAmount;
  final int pointsEarned;
  final String status;
  final String createdAt;

  factory CustomerOrderModel.fromJson(Map<String, dynamic> json) {
    return CustomerOrderModel(
      id: (json['id'] ?? '') as String,
      orderNumber: (json['orderNumber'] ?? '') as String,
      shopId: (json['shopId'] ?? '') as String,
      customerId: (json['customerId'] ?? '') as String,
      itemsSummary: (json['itemsSummary'] ?? '') as String,
      totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0,
      pointsEarned: (json['pointsEarned'] as num?)?.toInt() ?? 0,
      status: (json['status'] ?? 'COMPLETED') as String,
      createdAt: (json['createdAt'] ?? '') as String,
    );
  }
}

class DailySalesPoint {
  const DailySalesPoint({
    required this.label,
    required this.amount,
    required this.orders,
  });

  final String label;
  final double amount;
  final int orders;

  factory DailySalesPoint.fromJson(Map<String, dynamic> json) {
    return DailySalesPoint(
      label: (json['label'] ?? '') as String,
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      orders: (json['orders'] as num?)?.toInt() ?? 0,
    );
  }
}

class ShopAnalyticsModel {
  const ShopAnalyticsModel({
    required this.totalSales,
    required this.todaySales,
    required this.totalOrders,
    required this.totalCustomers,
    required this.onlineCustomers,
    required this.totalLoyaltyPoints,
    required this.dailySales,
  });

  final double totalSales;
  final double todaySales;
  final int totalOrders;
  final int totalCustomers;
  final int onlineCustomers;
  final int totalLoyaltyPoints;
  final List<DailySalesPoint> dailySales;

  factory ShopAnalyticsModel.fromJson(Map<String, dynamic> json) {
    final rawDaily = (json['dailySales'] as List<dynamic>? ?? []);
    return ShopAnalyticsModel(
      totalSales: (json['totalSales'] as num?)?.toDouble() ?? 0,
      todaySales: (json['todaySales'] as num?)?.toDouble() ?? 0,
      totalOrders: (json['totalOrders'] as num?)?.toInt() ?? 0,
      totalCustomers: (json['totalCustomers'] as num?)?.toInt() ?? 0,
      onlineCustomers: (json['onlineCustomers'] as num?)?.toInt() ?? 0,
      totalLoyaltyPoints: (json['totalLoyaltyPoints'] as num?)?.toInt() ?? 0,
      dailySales: rawDaily
          .map((e) => DailySalesPoint.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class CustomersRepository {
  CustomersRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<ShopAnalyticsModel> fetchAnalytics() async {
    final res = await _apiClient.get('/customers/analytics/summary');
    return ShopAnalyticsModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<PaginatedPayload<CustomerModel>> fetchCustomers({
    String? search,
    bool? isOnline,
    String? cursor,
    int limit = 20,
  }) async {
    final params = <String, dynamic>{'limit': limit};
    if (search != null && search.isNotEmpty) params['search'] = search;
    if (isOnline != null) params['isOnline'] = isOnline.toString();
    if (cursor != null && cursor.isNotEmpty) params['cursor'] = cursor;
    final res = await _apiClient.get('/customers', queryParameters: params);
    final raw = (res['data'] as List<dynamic>? ?? []);
    final pagination = res['pagination'] as Map<String, dynamic>?;
    return PaginatedPayload<CustomerModel>(
      items: raw
          .map((e) => CustomerModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      nextCursor: pagination?['nextCursor'] as String?,
      hasMore: (pagination?['hasMore'] as bool?) ?? false,
    );
  }

  Future<PaginatedPayload<CustomerOrderModel>> fetchCustomerOrders(
    String customerId, {
    String? cursor,
    int limit = 5,
  }) async {
    final params = <String, dynamic>{'limit': limit};
    if (cursor != null && cursor.isNotEmpty) params['cursor'] = cursor;
    final res = await _apiClient.get(
      '/customers/$customerId/orders',
      queryParameters: params,
    );
    final raw = (res['data'] as List<dynamic>? ?? []);
    final pagination = res['pagination'] as Map<String, dynamic>?;
    return PaginatedPayload<CustomerOrderModel>(
      items: raw
          .map((e) => CustomerOrderModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      nextCursor: pagination?['nextCursor'] as String?,
      hasMore: (pagination?['hasMore'] as bool?) ?? false,
    );
  }
}

final customersRepositoryProvider = Provider<CustomersRepository>(
  (ref) => CustomersRepository(ref.read(apiClientProvider)),
);
