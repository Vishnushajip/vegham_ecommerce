import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/errors/app_exception.dart';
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
      final page = await ref.read(productRepositoryProvider).fetchProducts(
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
      final page = await ref.read(productRepositoryProvider).fetchProducts(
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

  void setSearch(String query) {
    if (query == state.search) return;
    state = state.copyWith(search: query, items: const []);
    refresh();
  }

  Future<void> toggleAvailability(ProductModel product) async {
    final updated = await ref
        .read(productRepositoryProvider)
        .setAvailability(product.id, !product.isAvailable);
    state = state.copyWith(
      items: state.items
          .map((p) => p.id == updated.id ? updated : p)
          .toList(),
    );
  }

  Future<void> deleteProduct(String productId) async {
    await ref.read(productRepositoryProvider).deleteProduct(productId);
    state = state.copyWith(
      items: state.items.where((p) => p.id != productId).toList(),
    );
  }
}

final shopProductsProvider =
    NotifierProvider<ProductsNotifier, ProductsListState>(
  ProductsNotifier.new,
);
