import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../shared/models/domain_models.dart';
import '../../dashboard/admin_dashboard_viewmodel.dart';
import '../repositories/shop_repository.dart';

class ShopsListState extends Equatable {
  const ShopsListState({
    this.items = const [],
    this.isLoading = true,
    this.isLoadingMore = false,
    this.hasMore = false,
    this.nextCursor,
    this.errorMessage,
    this.loadMoreError = false,
    this.categoryId,
    this.deliveryZone,
    this.approvalStatus,
    this.search = '',
  });

  final List<ShopModel> items;
  final bool isLoading;
  final bool isLoadingMore;
  final bool hasMore;
  final String? nextCursor;
  final String? errorMessage;
  final bool loadMoreError;
  final String? categoryId;
  final String? deliveryZone;
  final String? approvalStatus;
  final String search;

  ShopsListState copyWith({
    List<ShopModel>? items,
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
    String? deliveryZone,
    bool clearZone = false,
    String? approvalStatus,
    bool clearStatus = false,
    String? search,
  }) {
    return ShopsListState(
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasMore: hasMore ?? this.hasMore,
      nextCursor: clearCursor ? null : (nextCursor ?? this.nextCursor),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      loadMoreError: loadMoreError ?? this.loadMoreError,
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      deliveryZone: clearZone ? null : (deliveryZone ?? this.deliveryZone),
      approvalStatus: clearStatus ? null : (approvalStatus ?? this.approvalStatus),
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
        deliveryZone,
        approvalStatus,
        search,
      ];
}

class AdminShopsNotifier extends Notifier<ShopsListState> {
  CancelToken? _cancelToken;
  int _generation = 0;

  @override
  ShopsListState build() {
    ref.onDispose(() => _cancelToken?.cancel());
    Future.microtask(refresh);
    return const ShopsListState();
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
      final page = await ref.read(shopRepositoryProvider).fetchShops(
            categoryId: state.categoryId,
            deliveryZone: state.deliveryZone,
            approvalStatus: state.approvalStatus,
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
      final page = await ref.read(shopRepositoryProvider).fetchShops(
            categoryId: state.categoryId,
            deliveryZone: state.deliveryZone,
            approvalStatus: state.approvalStatus,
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

  void setZone(String? zone) {
    state = zone == null
        ? state.copyWith(clearZone: true, items: const [])
        : state.copyWith(deliveryZone: zone, items: const []);
    refresh();
  }

  void setStatus(String? status) {
    state = status == null
        ? state.copyWith(clearStatus: true, items: const [])
        : state.copyWith(approvalStatus: status, items: const []);
    refresh();
  }

  void setSearch(String query) {
    if (query == state.search) return;
    state = state.copyWith(search: query, items: const []);
    refresh();
  }

  Future<void> approve(String shopId) async {
    final updated = await ref.read(shopRepositoryProvider).approveShop(shopId);
    _replaceItem(updated);
    ref.read(adminDashboardProvider.notifier).refresh();
  }

  Future<void> reject(String shopId, {String? reason}) async {
    final updated = await ref
        .read(shopRepositoryProvider)
        .rejectShop(shopId, reason: reason);
    _replaceItem(updated);
    ref.read(adminDashboardProvider.notifier).refresh();
  }

  Future<void> setActive(String shopId, bool isActive) async {
    final updated =
        await ref.read(shopRepositoryProvider).setShopActive(shopId, isActive);
    _replaceItem(updated);
    ref.read(adminDashboardProvider.notifier).refresh();
  }

  void _replaceItem(ShopModel updated) {
    state = state.copyWith(
      items: state.items.map((s) => s.id == updated.id ? updated : s).toList(),
    );
  }
}

final adminShopsProvider = NotifierProvider<AdminShopsNotifier, ShopsListState>(
  AdminShopsNotifier.new,
);
