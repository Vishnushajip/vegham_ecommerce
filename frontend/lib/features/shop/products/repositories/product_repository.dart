import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../../../services/api/api_client.dart';
import '../../../shared/models/domain_models.dart';

class ProductRepository {
  ProductRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<PaginatedPayload<ProductModel>> fetchProducts({
    String? shopId,
    String? categoryId,
    bool? isAvailable,
    String? search,
    String? cursor,
    int limit = AppConfig.defaultPageSize,
    CancelToken? cancelToken,
  }) async {
    final params = <String, dynamic>{'limit': limit};
    if (shopId != null && shopId.isNotEmpty) {
      params['shopId'] = shopId;
    }
    if (categoryId != null && categoryId.isNotEmpty) {
      params['categoryId'] = categoryId;
    }
    if (isAvailable != null) {
      params['isAvailable'] = isAvailable.toString();
    }
    if (search != null && search.isNotEmpty) {
      params['search'] = search;
    }
    if (cursor != null && cursor.isNotEmpty) {
      params['cursor'] = cursor;
    }

    final res = await _apiClient.get(
      '/products',
      queryParameters: params,
      cancelToken: cancelToken,
    );
    final raw = (res['data'] as List<dynamic>? ?? []);
    final pagination = res['pagination'] as Map<String, dynamic>?;
    return PaginatedPayload<ProductModel>(
      items: raw
          .map((e) => ProductModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      nextCursor: pagination?['nextCursor'] as String?,
      hasMore: (pagination?['hasMore'] as bool?) ?? false,
    );
  }

  Future<ProductModel> fetchProductById(String productId) async {
    final res = await _apiClient.get('/products/$productId');
    return ProductModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<ProductModel> createProduct(Map<String, dynamic> payload) async {
    final res = await _apiClient.post('/products', data: payload);
    return ProductModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<ProductModel> updateProduct(
    String productId,
    Map<String, dynamic> payload,
  ) async {
    final res = await _apiClient.patch('/products/$productId', data: payload);
    return ProductModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<ProductModel> setAvailability(
    String productId,
    bool isAvailable,
  ) async {
    final res = await _apiClient.patch(
      '/products/$productId/availability',
      data: {'isAvailable': isAvailable},
    );
    return ProductModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<void> deleteProduct(String productId) async {
    await _apiClient.delete('/products/$productId');
  }
}

final productRepositoryProvider = Provider<ProductRepository>(
  (ref) => ProductRepository(ref.read(apiClientProvider)),
);
