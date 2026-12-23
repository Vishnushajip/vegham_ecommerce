import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api/api_client.dart';
import '../../../services/cache/app_cache_service.dart';
import '../models/domain_models.dart';

class CategoryRepository {
  CategoryRepository(this._apiClient, this._cache);

  final ApiClient _apiClient;
  final AppCacheService _cache;

  static const _cacheKey = 'categories:all';
  static const _ttl = Duration(minutes: 5);

  Future<List<CategoryModel>> fetchCategories() async {
    final cached = _cache.get<List<CategoryModel>>(_cacheKey);
    if (cached != null) return cached;

    final res = await _apiClient.get('/categories', requiresAuth: false);
    final rawList = (res['data'] as List<dynamic>? ?? []);
    final items = rawList
        .map((e) => CategoryModel.fromJson(e as Map<String, dynamic>))
        .toList();
    _cache.set(_cacheKey, items, _ttl);
    return items;
  }
}

final categoryRepositoryProvider = Provider<CategoryRepository>(
  (ref) => CategoryRepository(
    ref.read(apiClientProvider),
    ref.read(appCacheServiceProvider),
  ),
);

final categoriesProvider = FutureProvider<List<CategoryModel>>(
  (ref) => ref.read(categoryRepositoryProvider).fetchCategories(),
);
