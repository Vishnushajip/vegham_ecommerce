import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../services/api/api_client.dart';
import '../../../shop/customers/repositories/customers_repository.dart';
import '../../../shop/orders/repositories/orders_repository.dart';

double _money(Object? value) => (value as num?)?.toDouble() ?? 0;
int _count(Object? value) => (value as num?)?.toInt() ?? 0;

double? _changePercent(double current, double previous) {
  if (previous <= 0) return null;
  return (current - previous) / previous * 100;
}

class PlatformShopSales {
  const PlatformShopSales({
    required this.shopId,
    required this.shopName,
    required this.ownerName,
    required this.deliveryZone,
    required this.photographPath,
    required this.approvalStatus,
    required this.isActive,
    required this.totalSales,
    required this.totalOrders,
    required this.customers,
    required this.rangeSales,
    required this.rangeOrders,
  });

  final String shopId;
  final String shopName;
  final String ownerName;
  final String deliveryZone;
  final String? photographPath;
  final String approvalStatus;
  final bool isActive;
  final double totalSales;
  final int totalOrders;
  final int customers;
  final double rangeSales;
  final int rangeOrders;

  factory PlatformShopSales.fromJson(Map<String, dynamic> json) {
    return PlatformShopSales(
      shopId: (json['shopId'] ?? '') as String,
      shopName: (json['shopName'] ?? '') as String,
      ownerName: (json['ownerName'] ?? '') as String,
      deliveryZone: (json['deliveryZone'] ?? '') as String,
      photographPath: json['photographPath'] as String?,
      approvalStatus: (json['approvalStatus'] ?? '') as String,
      isActive: (json['isActive'] as bool?) ?? false,
      totalSales: _money(json['totalSales']),
      totalOrders: _count(json['totalOrders']),
      customers: _count(json['customers']),
      rangeSales: _money(json['rangeSales']),
      rangeOrders: _count(json['rangeOrders']),
    );
  }
}

class PlatformLeader {
  const PlatformLeader({
    required this.shopId,
    required this.shopName,
    required this.value,
  });

  final String shopId;
  final String shopName;
  final double value;

  static PlatformLeader? tryParse(Object? raw, String valueKey) {
    if (raw is! Map<String, dynamic>) return null;
    return PlatformLeader(
      shopId: (raw['shopId'] ?? '') as String,
      shopName: (raw['shopName'] ?? '') as String,
      value: _money(raw[valueKey]),
    );
  }
}

class PlatformAnalyticsModel {
  const PlatformAnalyticsModel({
    required this.rangeDays,
    required this.generatedAt,
    required this.totalSales,
    required this.totalOrders,
    required this.totalCustomers,
    required this.totalShops,
    required this.activeShops,
    required this.rangeSales,
    required this.rangeOrders,
    required this.previousRangeSales,
    required this.averageOrderValue,
    required this.newCustomers,
    required this.salesSeries,
    required this.shops,
    required this.topShopBySales,
    required this.topShopByCustomers,
  });

  final int rangeDays;
  final DateTime? generatedAt;
  final double totalSales;
  final int totalOrders;
  final int totalCustomers;
  final int totalShops;
  final int activeShops;
  final double rangeSales;
  final int rangeOrders;
  final double previousRangeSales;
  final double averageOrderValue;
  final int newCustomers;
  final List<SalesPoint> salesSeries;
  final List<PlatformShopSales> shops;
  final PlatformLeader? topShopBySales;
  final PlatformLeader? topShopByCustomers;

  double? get rangeChangePercent =>
      _changePercent(rangeSales, previousRangeSales);

  factory PlatformAnalyticsModel.fromJson(Map<String, dynamic> json) {
    return PlatformAnalyticsModel(
      rangeDays: _count(json['rangeDays']),
      generatedAt: DateTime.tryParse((json['generatedAt'] ?? '') as String)
          ?.toLocal(),
      totalSales: _money(json['totalSales']),
      totalOrders: _count(json['totalOrders']),
      totalCustomers: _count(json['totalCustomers']),
      totalShops: _count(json['totalShops']),
      activeShops: _count(json['activeShops']),
      rangeSales: _money(json['rangeSales']),
      rangeOrders: _count(json['rangeOrders']),
      previousRangeSales: _money(json['previousRangeSales']),
      averageOrderValue: _money(json['averageOrderValue']),
      newCustomers: _count(json['newCustomers']),
      salesSeries: [
        for (final point in (json['salesSeries'] as List<dynamic>? ?? []))
          SalesPoint.fromJson(point as Map<String, dynamic>),
      ],
      shops: [
        for (final shop in (json['shops'] as List<dynamic>? ?? []))
          PlatformShopSales.fromJson(shop as Map<String, dynamic>),
      ],
      topShopBySales: PlatformLeader.tryParse(json['topShopBySales'], 'amount'),
      topShopByCustomers: PlatformLeader.tryParse(
        json['topShopByCustomers'],
        'customers',
      ),
    );
  }
}

class PlatformTopShop {
  const PlatformTopShop({
    required this.shopId,
    required this.shopName,
    required this.totalSales,
    required this.customers,
  });

  final String shopId;
  final String shopName;
  final double totalSales;
  final int customers;

  factory PlatformTopShop.fromJson(Map<String, dynamic> json) {
    return PlatformTopShop(
      shopId: (json['shopId'] ?? '') as String,
      shopName: (json['shopName'] ?? '') as String,
      totalSales: _money(json['totalSales']),
      customers: _count(json['customers']),
    );
  }
}

class PlatformSummaryModel {
  const PlatformSummaryModel({
    required this.totalSales,
    required this.totalOrders,
    required this.totalCustomers,
    required this.rangeDays,
    required this.rangeSales,
    required this.previousRangeSales,
    required this.topShops,
  });

  final double totalSales;
  final int totalOrders;
  final int totalCustomers;
  final int rangeDays;
  final double rangeSales;
  final double previousRangeSales;
  final List<PlatformTopShop> topShops;

  double? get rangeChangePercent =>
      _changePercent(rangeSales, previousRangeSales);

  factory PlatformSummaryModel.fromJson(Map<String, dynamic> json) {
    return PlatformSummaryModel(
      totalSales: _money(json['totalSales']),
      totalOrders: _count(json['totalOrders']),
      totalCustomers: _count(json['totalCustomers']),
      rangeDays: _count(json['rangeDays']),
      rangeSales: _money(json['rangeSales']),
      previousRangeSales: _money(json['previousRangeSales']),
      topShops: [
        for (final shop in (json['topShops'] as List<dynamic>? ?? []))
          PlatformTopShop.fromJson(shop as Map<String, dynamic>),
      ],
    );
  }
}

class PlatformCustomer {
  const PlatformCustomer({required this.customer, required this.shopName});

  final CustomerModel customer;
  final String shopName;

  factory PlatformCustomer.fromJson(Map<String, dynamic> json) {
    return PlatformCustomer(
      customer: CustomerModel.fromJson(json),
      shopName: (json['shopName'] ?? '') as String,
    );
  }
}

class PlatformAnalyticsRepository {
  PlatformAnalyticsRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<PlatformAnalyticsModel> fetchAnalytics({required int days}) async {
    final res = await _apiClient.get(
      '/analytics/platform',
      queryParameters: {'days': days},
    );
    return PlatformAnalyticsModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<PlatformSummaryModel> fetchSummary() async {
    final res = await _apiClient.get('/analytics/platform/summary');
    return PlatformSummaryModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<PaginatedPayload<PlatformCustomer>> fetchCustomers({
    String? shopId,
    String? search,
    bool? isOnline,
    String? cursor,
    int limit = 20,
    CancelToken? cancelToken,
  }) async {
    final params = <String, dynamic>{'limit': limit};
    if (shopId != null && shopId.isNotEmpty) params['shopId'] = shopId;
    if (search != null && search.isNotEmpty) params['search'] = search;
    if (isOnline != null) params['isOnline'] = isOnline.toString();
    if (cursor != null && cursor.isNotEmpty) params['cursor'] = cursor;
    final res = await _apiClient.get(
      '/analytics/platform/customers',
      queryParameters: params,
      cancelToken: cancelToken,
    );
    final raw = res['data'] as List<dynamic>? ?? [];
    final pagination = res['pagination'] as Map<String, dynamic>?;
    return PaginatedPayload<PlatformCustomer>(
      items: [
        for (final item in raw)
          PlatformCustomer.fromJson(item as Map<String, dynamic>),
      ],
      nextCursor: pagination?['nextCursor'] as String?,
      hasMore: (pagination?['hasMore'] as bool?) ?? false,
    );
  }
}

final platformAnalyticsRepositoryProvider =
    Provider<PlatformAnalyticsRepository>(
      (ref) => PlatformAnalyticsRepository(ref.read(apiClientProvider)),
    );
