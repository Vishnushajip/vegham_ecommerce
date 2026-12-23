import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../services/api/api_client.dart';

class OrderItemModel {
  const OrderItemModel({
    required this.name,
    required this.quantity,
    required this.unit,
    required this.unitPrice,
    required this.lineTotal,
  });

  final String name;
  final double quantity;
  final String unit;
  final double unitPrice;
  final double lineTotal;

  factory OrderItemModel.fromJson(Map<String, dynamic> json) {
    return OrderItemModel(
      name: (json['name'] ?? '') as String,
      quantity: (json['quantity'] as num?)?.toDouble() ?? 0,
      unit: (json['unit'] ?? '') as String,
      unitPrice: (json['unitPrice'] as num?)?.toDouble() ?? 0,
      lineTotal: (json['lineTotal'] as num?)?.toDouble() ?? 0,
    );
  }
}

class OrderModel {
  const OrderModel({
    required this.id,
    required this.orderNumber,
    required this.customerId,
    required this.customerName,
    required this.items,
    required this.itemsSummary,
    required this.totalAmount,
    required this.pointsEarned,
    required this.paymentMethod,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String orderNumber;
  final String customerId;
  final String customerName;
  final List<OrderItemModel> items;
  final String itemsSummary;
  final double totalAmount;
  final int pointsEarned;
  final String paymentMethod;
  final String status;
  final String createdAt;

  DateTime? get placedAt => DateTime.tryParse(createdAt)?.toLocal();

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    return OrderModel(
      id: (json['id'] ?? '') as String,
      orderNumber: (json['orderNumber'] ?? '') as String,
      customerId: (json['customerId'] ?? '') as String,
      customerName: (json['customerName'] ?? '') as String,
      items: (json['items'] as List<dynamic>? ?? [])
          .map((e) => OrderItemModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      itemsSummary: (json['itemsSummary'] ?? '') as String,
      totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0,
      pointsEarned: (json['pointsEarned'] as num?)?.toInt() ?? 0,
      paymentMethod: (json['paymentMethod'] ?? 'CASH') as String,
      status: (json['status'] ?? 'COMPLETED') as String,
      createdAt: (json['createdAt'] ?? '') as String,
    );
  }
}

class SalesPoint {
  const SalesPoint({
    required this.label,
    required this.amount,
    required this.orders,
  });

  final String label;
  final double amount;
  final int orders;

  factory SalesPoint.fromJson(Map<String, dynamic> json) {
    return SalesPoint(
      label: (json['label'] ?? '') as String,
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      orders: (json['orders'] as num?)?.toInt() ?? 0,
    );
  }
}

class TopProduct {
  const TopProduct({
    required this.name,
    required this.quantity,
    required this.revenue,
  });

  final String name;
  final double quantity;
  final double revenue;

  factory TopProduct.fromJson(Map<String, dynamic> json) {
    return TopProduct(
      name: (json['name'] ?? '') as String,
      quantity: (json['quantity'] as num?)?.toDouble() ?? 0,
      revenue: (json['revenue'] as num?)?.toDouble() ?? 0,
    );
  }
}

class PaymentShare {
  const PaymentShare({
    required this.method,
    required this.amount,
    required this.orders,
  });

  final String method;
  final double amount;
  final int orders;

  factory PaymentShare.fromJson(Map<String, dynamic> json) {
    return PaymentShare(
      method: (json['method'] ?? '') as String,
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      orders: (json['orders'] as num?)?.toInt() ?? 0,
    );
  }
}

class TopCustomer {
  const TopCustomer({
    required this.id,
    required this.name,
    required this.totalSpent,
    required this.ordersCount,
  });

  final String id;
  final String name;
  final double totalSpent;
  final int ordersCount;

  factory TopCustomer.fromJson(Map<String, dynamic> json) {
    return TopCustomer(
      id: (json['id'] ?? '') as String,
      name: (json['name'] ?? '') as String,
      totalSpent: (json['totalSpent'] as num?)?.toDouble() ?? 0,
      ordersCount: (json['ordersCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class ShopAnalyticsModel {
  const ShopAnalyticsModel({
    required this.rangeDays,
    required this.totalSales,
    required this.totalOrders,
    required this.todaySales,
    required this.todayOrders,
    required this.yesterdaySales,
    required this.rangeSales,
    required this.previousRangeSales,
    required this.rangeOrders,
    required this.averageOrderValue,
    required this.totalCustomers,
    required this.onlineCustomers,
    required this.newCustomers,
    required this.totalLoyaltyPoints,
    required this.salesSeries,
    required this.topProducts,
    required this.paymentSplit,
    required this.topCustomers,
  });

  final int rangeDays;
  final double totalSales;
  final int totalOrders;
  final double todaySales;
  final int todayOrders;
  final double yesterdaySales;
  final double rangeSales;
  final double previousRangeSales;
  final int rangeOrders;
  final double averageOrderValue;
  final int totalCustomers;
  final int onlineCustomers;
  final int newCustomers;
  final int totalLoyaltyPoints;
  final List<SalesPoint> salesSeries;
  final List<TopProduct> topProducts;
  final List<PaymentShare> paymentSplit;
  final List<TopCustomer> topCustomers;

  double? get rangeChangePercent {
    if (previousRangeSales <= 0) return null;
    return (rangeSales - previousRangeSales) / previousRangeSales * 100;
  }

  double? get todayChangePercent {
    if (yesterdaySales <= 0) return null;
    return (todaySales - yesterdaySales) / yesterdaySales * 100;
  }

  factory ShopAnalyticsModel.fromJson(Map<String, dynamic> json) {
    List<T> list<T>(String key, T Function(Map<String, dynamic>) parse) {
      return (json[key] as List<dynamic>? ?? [])
          .map((e) => parse(e as Map<String, dynamic>))
          .toList();
    }

    return ShopAnalyticsModel(
      rangeDays: (json['rangeDays'] as num?)?.toInt() ?? 7,
      totalSales: (json['totalSales'] as num?)?.toDouble() ?? 0,
      totalOrders: (json['totalOrders'] as num?)?.toInt() ?? 0,
      todaySales: (json['todaySales'] as num?)?.toDouble() ?? 0,
      todayOrders: (json['todayOrders'] as num?)?.toInt() ?? 0,
      yesterdaySales: (json['yesterdaySales'] as num?)?.toDouble() ?? 0,
      rangeSales: (json['rangeSales'] as num?)?.toDouble() ?? 0,
      previousRangeSales: (json['previousRangeSales'] as num?)?.toDouble() ?? 0,
      rangeOrders: (json['rangeOrders'] as num?)?.toInt() ?? 0,
      averageOrderValue: (json['averageOrderValue'] as num?)?.toDouble() ?? 0,
      totalCustomers: (json['totalCustomers'] as num?)?.toInt() ?? 0,
      onlineCustomers: (json['onlineCustomers'] as num?)?.toInt() ?? 0,
      newCustomers: (json['newCustomers'] as num?)?.toInt() ?? 0,
      totalLoyaltyPoints: (json['totalLoyaltyPoints'] as num?)?.toInt() ?? 0,
      salesSeries: list('salesSeries', SalesPoint.fromJson),
      topProducts: list('topProducts', TopProduct.fromJson),
      paymentSplit: list('paymentSplit', PaymentShare.fromJson),
      topCustomers: list('topCustomers', TopCustomer.fromJson),
    );
  }
}

class OrdersRepository {
  OrdersRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<ShopAnalyticsModel> fetchAnalytics({
    int days = 7,
    String? shopId,
  }) async {
    final res = await _apiClient.get(
      '/orders/analytics',
      queryParameters: {
        'days': days,
        if (shopId != null && shopId.isNotEmpty) 'shopId': shopId,
      },
    );
    return ShopAnalyticsModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<PaginatedPayload<OrderModel>> fetchOrders({
    String? customerId,
    String? orderNumber,
    String? shopId,
    String? cursor,
    int limit = 20,
  }) async {
    final params = <String, dynamic>{'limit': limit};
    if (shopId != null && shopId.isNotEmpty) params['shopId'] = shopId;
    if (customerId != null && customerId.isNotEmpty) {
      params['customerId'] = customerId;
    }
    if (orderNumber != null && orderNumber.isNotEmpty) {
      params['orderNumber'] = orderNumber;
    }
    if (cursor != null && cursor.isNotEmpty) params['cursor'] = cursor;
    final res = await _apiClient.get('/orders', queryParameters: params);
    final raw = (res['data'] as List<dynamic>? ?? []);
    final pagination = res['pagination'] as Map<String, dynamic>?;
    return PaginatedPayload<OrderModel>(
      items: raw
          .map((e) => OrderModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      nextCursor: pagination?['nextCursor'] as String?,
      hasMore: (pagination?['hasMore'] as bool?) ?? false,
    );
  }
}

final ordersRepositoryProvider = Provider<OrdersRepository>(
  (ref) => OrdersRepository(ref.read(apiClientProvider)),
);

final shopAnalyticsProvider = FutureProvider.autoDispose
    .family<ShopAnalyticsModel, int>(
      (ref, days) =>
          ref.read(ordersRepositoryProvider).fetchAnalytics(days: days),
    );
