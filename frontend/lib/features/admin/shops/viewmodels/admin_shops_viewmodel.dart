import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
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
      approvalStatus: clearStatus
          ? null
          : (approvalStatus ?? this.approvalStatus),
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
      final page = await ref
          .read(shopRepositoryProvider)
          .fetchShops(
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
    } catch (_) {
      if (gen != _generation) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: AppException.genericMessage,
      );
    }
  }

  Future<void> loadMore() async {
    if (state.isLoading || state.isLoadingMore || !state.hasMore) return;
    final gen = _generation;
    state = state.copyWith(isLoadingMore: true, loadMoreError: false);

    try {
      final page = await ref
          .read(shopRepositoryProvider)
          .fetchShops(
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

  void applyFilters({
    String? categoryId,
    String? deliveryZone,
    String? approvalStatus,
  }) {
    if (categoryId == state.categoryId &&
        deliveryZone == state.deliveryZone &&
        approvalStatus == state.approvalStatus) {
      return;
    }
    state = state.copyWith(
      categoryId: categoryId,
      clearCategory: categoryId == null,
      deliveryZone: deliveryZone,
      clearZone: deliveryZone == null,
      approvalStatus: approvalStatus,
      clearStatus: approvalStatus == null,
      items: const [],
    );
    refresh();
  }

  void setSearch(String query) {
    if (query == state.search) return;
    state = state.copyWith(search: query, items: const []);
    refresh();
  }

  Future<ShopModel> approve(String shopId) async {
    final prevItems = state.items;
    final prevDash = ref.read(adminDashboardProvider).valueOrNull;
    final target = prevItems.where((s) => s.id == shopId).firstOrNull;

    if (target != null) {
      final optimistic = ShopModel(
        id: target.id,
        ownerId: target.ownerId,
        ownerName: target.ownerName,
        shopName: target.shopName,
        mobileNumber: target.mobileNumber,
        email: target.email,
        categoryId: target.categoryId,
        address: target.address,
        deliveryZone: target.deliveryZone,
        photographPath: target.photographPath,
        latitude: target.latitude,
        longitude: target.longitude,
        approvalStatus: ShopApprovalStatus.approved,
        isActive: true,
        rejectionReason: null,
        createdAt: target.createdAt,
        updatedAt: DateTime.now().toIso8601String(),
      );
      _replaceItem(optimistic);
      ref
          .read(adminDashboardProvider.notifier)
          .applyOptimisticDelta(
            activeShops: 1,
            pendingShops: target.approvalStatus == ShopApprovalStatus.pending
                ? -1
                : 0,
            rejectedShops: target.approvalStatus == ShopApprovalStatus.rejected
                ? -1
                : 0,
          );
    }

    try {
      final updated = await ref
          .read(shopRepositoryProvider)
          .approveShop(shopId);
      _replaceItem(updated);
      ref.read(adminDashboardProvider.notifier).refresh();
      return updated;
    } catch (_) {
      state = state.copyWith(items: prevItems);
      ref.read(adminDashboardProvider.notifier).restoreSnapshot(prevDash);
      rethrow;
    }
  }

  Future<ShopModel> reject(String shopId, {String? reason}) async {
    final prevItems = state.items;
    final prevDash = ref.read(adminDashboardProvider).valueOrNull;
    final target = prevItems.where((s) => s.id == shopId).firstOrNull;

    if (target != null) {
      final optimistic = ShopModel(
        id: target.id,
        ownerId: target.ownerId,
        ownerName: target.ownerName,
        shopName: target.shopName,
        mobileNumber: target.mobileNumber,
        email: target.email,
        categoryId: target.categoryId,
        address: target.address,
        deliveryZone: target.deliveryZone,
        photographPath: target.photographPath,
        latitude: target.latitude,
        longitude: target.longitude,
        approvalStatus: ShopApprovalStatus.rejected,
        isActive: false,
        rejectionReason: reason,
        createdAt: target.createdAt,
        updatedAt: DateTime.now().toIso8601String(),
      );
      _replaceItem(optimistic);
      ref
          .read(adminDashboardProvider.notifier)
          .applyOptimisticDelta(
            rejectedShops: 1,
            pendingShops: target.approvalStatus == ShopApprovalStatus.pending
                ? -1
                : 0,
            activeShops:
                target.approvalStatus == ShopApprovalStatus.approved &&
                    target.isActive
                ? -1
                : 0,
          );
    }

    try {
      final updated = await ref
          .read(shopRepositoryProvider)
          .rejectShop(shopId, reason: reason);
      _replaceItem(updated);
      ref.read(adminDashboardProvider.notifier).refresh();
      return updated;
    } catch (_) {
      state = state.copyWith(items: prevItems);
      ref.read(adminDashboardProvider.notifier).restoreSnapshot(prevDash);
      rethrow;
    }
  }

  Future<ShopModel> setActive(String shopId, bool isActive) async {
    final prevItems = state.items;
    final prevDash = ref.read(adminDashboardProvider).valueOrNull;
    final target = prevItems.where((s) => s.id == shopId).firstOrNull;

    if (target != null) {
      final optimistic = ShopModel(
        id: target.id,
        ownerId: target.ownerId,
        ownerName: target.ownerName,
        shopName: target.shopName,
        mobileNumber: target.mobileNumber,
        email: target.email,
        categoryId: target.categoryId,
        address: target.address,
        deliveryZone: target.deliveryZone,
        photographPath: target.photographPath,
        latitude: target.latitude,
        longitude: target.longitude,
        approvalStatus: target.approvalStatus,
        isActive: isActive,
        rejectionReason: target.rejectionReason,
        createdAt: target.createdAt,
        updatedAt: DateTime.now().toIso8601String(),
      );
      _replaceItem(optimistic);
      ref
          .read(adminDashboardProvider.notifier)
          .applyOptimisticDelta(activeShops: isActive ? 1 : -1);
    }

    try {
      final updated = await ref
          .read(shopRepositoryProvider)
          .setShopActive(shopId, isActive);
      _replaceItem(updated);
      ref.read(adminDashboardProvider.notifier).refresh();
      return updated;
    } catch (_) {
      state = state.copyWith(items: prevItems);
      ref.read(adminDashboardProvider.notifier).restoreSnapshot(prevDash);
      rethrow;
    }
  }

  static bool isPending(String id) => id.startsWith('pending-');

  Future<ShopModel> saveShop({
    ShopModel? existing,
    required Map<String, dynamic> payload,
  }) async {
    final previousItems = state.items;
    final previousDash = ref.read(adminDashboardProvider).valueOrNull;
    final now = DateTime.now().toIso8601String();
    final tempId =
        existing?.id ?? 'pending-${DateTime.now().microsecondsSinceEpoch}';
    final optimistic = ShopModel(
      id: tempId,
      ownerId: existing?.ownerId ?? '',
      ownerName: payload['ownerName'] as String,
      shopName: payload['shopName'] as String,
      mobileNumber: payload['mobileNumber'] as String,
      email: payload['email'] as String,
      categoryId: payload['categoryId'] as String,
      address: payload['address'] as String,
      deliveryZone: payload['deliveryZone'] as String,
      photographPath: existing?.photographPath,
      latitude: (payload['latitude'] as num).toDouble(),
      longitude: (payload['longitude'] as num).toDouble(),
      approvalStatus: existing?.approvalStatus ?? ShopApprovalStatus.approved,
      isActive: existing?.isActive ?? true,
      rejectionReason: existing?.rejectionReason,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );
    upsertOptimistic(optimistic);
    if (existing == null) {
      ref
          .read(adminDashboardProvider.notifier)
          .applyOptimisticDelta(totalShops: 1, activeShops: 1);
    }

    try {
      final repo = ref.read(shopRepositoryProvider);
      final saved = existing == null
          ? await repo.createShopByAdmin(payload)
          : await repo.updateShop(existing.id, payload);
      state = state.copyWith(
        items: state.items.map((s) => s.id == tempId ? saved : s).toList(),
      );
      ref.read(adminDashboardProvider.notifier).refresh();
      return saved;
    } catch (_) {
      state = state.copyWith(items: previousItems);
      ref.read(adminDashboardProvider.notifier).restoreSnapshot(previousDash);
      rethrow;
    }
  }

  void upsertOptimistic(ShopModel shop) {
    final exists = state.items.any((s) => s.id == shop.id);
    state = state.copyWith(
      items: exists
          ? state.items.map((s) => s.id == shop.id ? shop : s).toList()
          : [shop, ...state.items],
    );
  }

  Future<ShopDeletionSummary> deleteShop(
    ShopModel shop, {
    required String confirmName,
    required bool deleteOwnerAccount,
  }) async {
    final previousItems = state.items;
    final previousDash = ref.read(adminDashboardProvider).valueOrNull;
    state = state.copyWith(
      items: state.items.where((s) => s.id != shop.id).toList(),
    );
    ref
        .read(adminDashboardProvider.notifier)
        .applyOptimisticDelta(
          totalShops: -1,
          activeShops:
              shop.approvalStatus == ShopApprovalStatus.approved &&
                  shop.isActive
              ? -1
              : 0,
          pendingShops: shop.approvalStatus == ShopApprovalStatus.pending
              ? -1
              : 0,
          rejectedShops: shop.approvalStatus == ShopApprovalStatus.rejected
              ? -1
              : 0,
        );
    try {
      final summary = await ref
          .read(shopRepositoryProvider)
          .deleteShop(
            shop.id,
            confirmName: confirmName,
            deleteOwnerAccount: deleteOwnerAccount,
          );
      ref.read(adminDashboardProvider.notifier).refresh();
      return summary;
    } catch (_) {
      state = state.copyWith(items: previousItems);
      ref.read(adminDashboardProvider.notifier).restoreSnapshot(previousDash);
      rethrow;
    }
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
