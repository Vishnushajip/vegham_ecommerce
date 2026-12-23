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

  DateTime? get lastActive => DateTime.tryParse(lastActiveAt)?.toLocal();
  DateTime? get joined => DateTime.tryParse(createdAt)?.toLocal();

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

class CustomersRepository {
  CustomersRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<PaginatedPayload<CustomerModel>> fetchCustomers({
    String? search,
    bool? isOnline,
    String? shopId,
    String? cursor,
    int limit = 20,
  }) async {
    final params = <String, dynamic>{'limit': limit};
    if (shopId != null && shopId.isNotEmpty) params['shopId'] = shopId;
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
}

final customersRepositoryProvider = Provider<CustomersRepository>(
  (ref) => CustomersRepository(ref.read(apiClientProvider)),
);
