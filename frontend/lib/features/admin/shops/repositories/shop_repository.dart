import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../../../services/api/api_client.dart';
import '../../../shared/models/domain_models.dart';

class ShopOwnerAccount {
  const ShopOwnerAccount({
    required this.uid,
    required this.name,
    required this.email,
    required this.mobileNumber,
  });

  final String uid;
  final String name;
  final String email;
  final String mobileNumber;

  factory ShopOwnerAccount.fromJson(Map<String, dynamic> json) {
    return ShopOwnerAccount(
      uid: (json['uid'] ?? '') as String,
      name: (json['name'] ?? '') as String,
      email: (json['email'] ?? '') as String,
      mobileNumber: (json['mobileNumber'] ?? '') as String,
    );
  }
}

class ShopOwnerUpdateResult {
  const ShopOwnerUpdateResult({
    required this.shop,
    required this.owner,
    required this.passwordChanged,
  });

  final ShopModel shop;
  final ShopOwnerAccount owner;
  final bool passwordChanged;
}

class ShopDeletionSummary {
  const ShopDeletionSummary({
    required this.products,
    required this.customers,
    required this.orders,
    required this.staff,
    required this.ownerAccountDeleted,
  });

  final int products;
  final int customers;
  final int orders;
  final int staff;
  final bool ownerAccountDeleted;

  factory ShopDeletionSummary.fromJson(Map<String, dynamic> json) {
    int count(String key) => (json[key] as num?)?.toInt() ?? 0;
    return ShopDeletionSummary(
      products: count('products'),
      customers: count('customers'),
      orders: count('orders'),
      staff: count('staff'),
      ownerAccountDeleted: (json['ownerAccount'] as bool?) ?? false,
    );
  }
}

class ShopRepository {
  ShopRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<DashboardStatsModel> fetchDashboardStats() async {
    final res = await _apiClient.get('/dashboard');
    return DashboardStatsModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<PaginatedPayload<ShopModel>> fetchShops({
    String? categoryId,
    String? deliveryZone,
    String? approvalStatus,
    String? search,
    String? cursor,
    int limit = AppConfig.defaultPageSize,
    CancelToken? cancelToken,
  }) async {
    final params = <String, dynamic>{'limit': limit};
    if (categoryId != null && categoryId.isNotEmpty) {
      params['categoryId'] = categoryId;
    }
    if (deliveryZone != null && deliveryZone.isNotEmpty) {
      params['deliveryZone'] = deliveryZone;
    }
    if (approvalStatus != null && approvalStatus.isNotEmpty) {
      params['approvalStatus'] = approvalStatus;
    }
    if (search != null && search.isNotEmpty) {
      params['search'] = search;
    }
    if (cursor != null && cursor.isNotEmpty) {
      params['cursor'] = cursor;
    }

    final res = await _apiClient.get(
      '/shops',
      queryParameters: params,
      cancelToken: cancelToken,
    );
    final raw = (res['data'] as List<dynamic>? ?? []);
    final pagination = res['pagination'] as Map<String, dynamic>?;
    return PaginatedPayload<ShopModel>(
      items: raw
          .map((e) => ShopModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      nextCursor: pagination?['nextCursor'] as String?,
      hasMore: (pagination?['hasMore'] as bool?) ?? false,
    );
  }

  Future<ShopModel?> fetchMyShop() async {
    final res = await _apiClient.get('/shops/me');
    final data = res['data'];
    if (data == null) return null;
    return ShopModel.fromJson(data as Map<String, dynamic>);
  }

  Future<ShopModel> fetchShop(String shopId) async {
    final res = await _apiClient.get('/shops/$shopId');
    return ShopModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<ShopOwnerAccount> fetchShopOwner(String shopId) async {
    final res = await _apiClient.get('/shops/$shopId/owner');
    return ShopOwnerAccount.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<ShopOwnerUpdateResult> updateShopOwner(
    String shopId,
    Map<String, dynamic> payload,
  ) async {
    final res = await _apiClient.patch('/shops/$shopId/owner', data: payload);
    final data = res['data'] as Map<String, dynamic>;
    return ShopOwnerUpdateResult(
      shop: ShopModel.fromJson(data['shop'] as Map<String, dynamic>),
      owner: ShopOwnerAccount.fromJson(data['owner'] as Map<String, dynamic>),
      passwordChanged: (data['passwordChanged'] as bool?) ?? false,
    );
  }

  Future<ShopDeletionSummary> deleteShop(
    String shopId, {
    required String confirmName,
    required bool deleteOwnerAccount,
  }) async {
    final res = await _apiClient.post(
      '/shops/$shopId/delete',
      data: {
        'confirmName': confirmName,
        'deleteOwnerAccount': deleteOwnerAccount,
      },
    );
    final data = res['data'] as Map<String, dynamic>;
    return ShopDeletionSummary.fromJson(
      (data['removed'] as Map<String, dynamic>?) ?? const {},
    );
  }

  Future<ShopModel> registerShop(Map<String, dynamic> payload) async {
    final res = await _apiClient.post('/shops/register', data: payload);
    return ShopModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<ShopModel> createShopByAdmin(Map<String, dynamic> payload) async {
    final res = await _apiClient.post('/shops', data: payload);
    return ShopModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<ShopModel> updateShop(
    String shopId,
    Map<String, dynamic> payload,
  ) async {
    final res = await _apiClient.patch('/shops/$shopId', data: payload);
    return ShopModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<ShopModel> approveShop(String shopId) async {
    final res = await _apiClient.patch('/shops/$shopId/approve');
    return ShopModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<ShopModel> rejectShop(String shopId, {String? reason}) async {
    final res = await _apiClient.patch(
      '/shops/$shopId/reject',
      data: {if (reason != null && reason.isNotEmpty) 'reason': reason},
    );
    return ShopModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<ShopModel> setShopActive(String shopId, bool isActive) async {
    final res = await _apiClient.patch(
      '/shops/$shopId/active',
      data: {'isActive': isActive},
    );
    return ShopModel.fromJson(res['data'] as Map<String, dynamic>);
  }
}

final shopRepositoryProvider = Provider<ShopRepository>(
  (ref) => ShopRepository(ref.read(apiClientProvider)),
);
