import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../services/storage/image_upload_service.dart';
import '../../../auth/viewmodels/auth_viewmodel.dart';
import '../../../shared/models/domain_models.dart';
import '../repositories/product_repository.dart';

class ProductsListState extends Equatable {
  const ProductsListState({
    this.items = const [],
    this.isLoading = true,
    this.isLoadingMore = false,
    this.hasMore = false,
    this.nextCursor,
    this.errorMessage,
    this.loadMoreError = false,
    this.categoryId,
    this.isAvailable,
    this.search = '',
  });

  final List<ProductModel> items;
  final bool isLoading;
  final bool isLoadingMore;
  final bool hasMore;
  final String? nextCursor;
  final String? errorMessage;
  final bool loadMoreError;
  final String? categoryId;
  final bool? isAvailable;
  final String search;

  ProductsListState copyWith({
    List<ProductModel>? items,
    bool? isLoading,
    bool? isLoadingMore,
    bool? hasMore,
    String? nextCursor,
    bool clearCursor = false,
    String? errorMessage,
    bool clearError = false,
    bool? loadMoreError,
    String? categoryId,
    bool clearCategory = false,
    bool? isAvailable,
    bool clearAvailability = false,
    String? search,
  }) {
    return ProductsListState(
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasMore: hasMore ?? this.hasMore,
      nextCursor: clearCursor ? null : (nextCursor ?? this.nextCursor),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      loadMoreError: loadMoreError ?? this.loadMoreError,
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      isAvailable: clearAvailability ? null : (isAvailable ?? this.isAvailable),
      search: search ?? this.search,
    );
  }

  @override
  List<Object?> get props => [
    items,
    isLoading,
    isLoadingMore,
    hasMore,
    nextCursor,
    errorMessage,
    loadMoreError,
    categoryId,
    isAvailable,
    search,
  ];
}

class ProductDraft {
  const ProductDraft({required this.payload, this.imageBytes});

  final Map<String, dynamic> payload;
  final Uint8List? imageBytes;
}

class ProductsNotifier extends Notifier<ProductsListState> {
  CancelToken? _cancelToken;
  int _generation = 0;
  String? _scopedShopId;

  @override
  ProductsListState build() {
    ref.onDispose(() => _cancelToken?.cancel());
    Future.microtask(refresh);
    return const ProductsListState();
  }

  void scopeToShop(String? shopId) {
    if (_scopedShopId == shopId) return;
    _scopedShopId = shopId;
    state = state.copyWith(items: const [], clearCursor: true);
    refresh();
  }

  Future<void> refresh() async {
    _cancelToken?.cancel();
    _cancelToken = CancelToken();
    final gen = ++_generation;

    state = state.copyWith(
      isLoading: state.items.isEmpty,
      isLoadingMore: false,
      clearError: true,
      loadMoreError: false,
      clearCursor: true,
    );

    try {
      final page = await ref
          .read(productRepositoryProvider)
          .fetchProducts(
            shopId: _scopedShopId,
            categoryId: state.categoryId,
            isAvailable: state.isAvailable,
            search: state.search,
            cancelToken: _cancelToken,
          );
      if (gen != _generation) return;
      state = state.copyWith(
        items: page.items,
        isLoading: false,
        hasMore: page.hasMore,
        nextCursor: page.nextCursor,
      );
    } on AppException catch (e) {
      if (e.errorCode == 'CANCELLED' || gen != _generation) return;
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    }
  }

  Future<void> loadMore() async {
    if (state.isLoading || state.isLoadingMore || !state.hasMore) return;
    final gen = _generation;
    state = state.copyWith(isLoadingMore: true, loadMoreError: false);

    try {
      final page = await ref
          .read(productRepositoryProvider)
          .fetchProducts(
            shopId: _scopedShopId,
            categoryId: state.categoryId,
            isAvailable: state.isAvailable,
            search: state.search,
            cursor: state.nextCursor,
          );
      if (gen != _generation) return;
      final existingIds = state.items.map((e) => e.id).toSet();
      final merged = [
        ...state.items,
        ...page.items.where((item) => !existingIds.contains(item.id)),
      ];
      state = state.copyWith(
        items: merged,
        isLoadingMore: false,
        hasMore: page.hasMore,
        nextCursor: page.nextCursor,
      );
    } catch (_) {
      if (gen != _generation) return;
      state = state.copyWith(isLoadingMore: false, loadMoreError: true);
    }
  }

  void setCategory(String? categoryId) {
    state = categoryId == null
        ? state.copyWith(clearCategory: true, items: const [])
        : state.copyWith(categoryId: categoryId, items: const []);
    refresh();
  }

  void setAvailability(bool? available) {
    state = available == null
        ? state.copyWith(clearAvailability: true, items: const [])
        : state.copyWith(isAvailable: available, items: const []);
    refresh();
  }

  void applyFilters({String? categoryId, bool? isAvailable}) {
    state = state.copyWith(
      categoryId: categoryId,
      clearCategory: categoryId == null,
      isAvailable: isAvailable,
      clearAvailability: isAvailable == null,
      items: const [],
    );
    refresh();
  }

  void setSearch(String query) {
    if (query == state.search) return;
    state = state.copyWith(search: query, items: const []);
    refresh();
  }

  void upsertOptimistic(ProductModel product) {
    final exists = state.items.any((p) => p.id == product.id);
    state = state.copyWith(
      items: exists
          ? state.items.map((p) => p.id == product.id ? product : p).toList()
          : [product, ...state.items],
    );
  }

  static bool isPending(String id) => id.startsWith('pending-');

  Future<void> saveProduct({
    ProductModel? existing,
    required ProductDraft draft,
  }) async {
    final previousItems = state.items;
    final payload = Map<String, dynamic>.from(draft.payload);
    final now = DateTime.now().toIso8601String();
    final tempId =
        existing?.id ?? 'pending-${DateTime.now().microsecondsSinceEpoch}';
    final optimistic = ProductModel(
      id: tempId,
      shopId: existing?.shopId ?? ref.read(authProvider).user?.shopId ?? '',
      name: payload['name'] as String,
      categoryId: payload['categoryId'] as String,
      imagePath: payload['imagePath'] as String? ?? existing?.imagePath,
      sellingPrice: (payload['sellingPrice'] as num).toDouble(),
      offerPrice: (payload['offerPrice'] as num?)?.toDouble(),
      unit: payload['unit'] as String,
      availableQuantity: (payload['availableQuantity'] as num).toDouble(),
      description: payload['description'] as String,
      isAvailable: payload['isAvailable'] as bool,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );
    upsertOptimistic(optimistic);

    try {
      if (draft.imageBytes != null) {
        payload['imagePath'] = await ref
            .read(imageUploadServiceProvider)
            .uploadImage(folder: 'products', bytes: draft.imageBytes!);
      }
      final repo = ref.read(productRepositoryProvider);
      final saved = existing == null
          ? await repo.createProduct(payload)
          : await repo.updateProduct(existing.id, payload);
      state = state.copyWith(
        items: state.items.map((p) => p.id == tempId ? saved : p).toList(),
      );
    } catch (_) {
      state = state.copyWith(items: previousItems);
      rethrow;
    }
  }

  Future<void> toggleAvailability(ProductModel product) async {
    if (isPending(product.id)) return;
    final prevItems = state.items;
    final nextAvailable = !product.isAvailable;
    final optimistic = ProductModel(
      id: product.id,
      shopId: product.shopId,
      name: product.name,
      categoryId: product.categoryId,
      imagePath: product.imagePath,
      sellingPrice: product.sellingPrice,
      offerPrice: product.offerPrice,
      unit: product.unit,
      availableQuantity: product.availableQuantity,
      description: product.description,
      isAvailable: product.availableQuantity > 0 && nextAvailable,
      createdAt: product.createdAt,
      updatedAt: DateTime.now().toIso8601String(),
    );
    state = state.copyWith(
      items: state.items
          .map((p) => p.id == product.id ? optimistic : p)
          .toList(),
    );

    try {
      final updated = await ref
          .read(productRepositoryProvider)
          .setAvailability(product.id, nextAvailable);
      state = state.copyWith(
        items: state.items
            .map((p) => p.id == updated.id ? updated : p)
            .toList(),
      );
    } catch (_) {
      state = state.copyWith(items: prevItems);
      rethrow;
    }
  }

  Future<void> deleteProduct(String productId) async {
    if (isPending(productId)) return;
    final prevItems = state.items;
    state = state.copyWith(
      items: state.items.where((p) => p.id != productId).toList(),
    );

    try {
      await ref.read(productRepositoryProvider).deleteProduct(productId);
    } catch (_) {
      state = state.copyWith(items: prevItems);
      rethrow;
    }
  }
}

final shopProductsProvider =
    NotifierProvider<ProductsNotifier, ProductsListState>(ProductsNotifier.new);
