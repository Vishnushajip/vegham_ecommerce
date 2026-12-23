import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../../../services/api/api_client.dart';
import '../../../shared/models/domain_models.dart';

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
