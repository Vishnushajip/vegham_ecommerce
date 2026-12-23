import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../shared/models/domain_models.dart';
import '../../../shop/customers/repositories/customers_repository.dart';
import '../../../shop/orders/repositories/orders_repository.dart';
import '../repositories/shop_repository.dart';
import 'admin_shops_viewmodel.dart';

typedef ShopAnalyticsKey = ({String shopId, int days});

class AdminShopDetailNotifier
    extends AutoDisposeFamilyAsyncNotifier<ShopModel, String> {
  ShopRepository get _repository => ref.read(shopRepositoryProvider);
  AdminShopsNotifier get _shops => ref.read(adminShopsProvider.notifier);

  @override
  Future<ShopModel> build(String shopId) => _repository.fetchShop(shopId);

  Future<void> refresh() async {
    state = await AsyncValue.guard(() => _repository.fetchShop(arg));
  }

  Future<void> approve() => _mutate(
    (shop) => shop.withStatus(
      approvalStatus: ShopApprovalStatus.approved,
      isActive: true,
    ),
    () => _shops.approve(arg),
  );

  Future<void> reject(String? reason) => _mutate(
    (shop) => shop.withStatus(
      approvalStatus: ShopApprovalStatus.rejected,
      isActive: false,
      rejectionReason: reason,
    ),
    () => _shops.reject(arg, reason: reason),
  );

  Future<void> setActive(bool isActive) => _mutate(
    (shop) => shop.withStatus(
      approvalStatus: shop.approvalStatus,
      isActive: isActive,
      rejectionReason: shop.rejectionReason,
    ),
    () => _shops.setActive(arg, isActive),
  );

  Future<void> saveDetails(Map<String, dynamic> payload) {
    return _mutate(
      (shop) => shop.applyEdits(payload),
      () => _shops.saveShop(existing: state.requireValue, payload: payload),
    );
  }

  Future<ShopOwnerUpdateResult> updateOwner(
    Map<String, dynamic> payload,
  ) async {
    final previous = state.valueOrNull;
    if (previous != null) {
      state = AsyncData(
        previous.applyEdits({
          if (payload['name'] is String) 'ownerName': payload['name'],
        }),
      );
    }
    try {
      final result = await _repository.updateShopOwner(arg, payload);
      state = AsyncData(result.shop);
      _shops.upsertOptimistic(result.shop);
      return result;
    } catch (_) {
      if (previous != null) state = AsyncData(previous);
      rethrow;
    }
  }

  Future<void> _mutate(
    ShopModel Function(ShopModel shop) optimistic,
    Future<ShopModel> Function() action,
  ) async {
    final previous = state.valueOrNull;
    if (previous != null) state = AsyncData(optimistic(previous));
    try {
      state = AsyncData(await action());
    } catch (_) {
      if (previous != null) state = AsyncData(previous);
      rethrow;
    }
  }
}

final adminShopDetailProvider = AsyncNotifierProvider.autoDispose
    .family<AdminShopDetailNotifier, ShopModel, String>(
      AdminShopDetailNotifier.new,
    );

final adminShopAnalyticsProvider = FutureProvider.autoDispose
    .family<ShopAnalyticsModel, ShopAnalyticsKey>(
      (ref, key) => ref
          .read(ordersRepositoryProvider)
          .fetchAnalytics(days: key.days, shopId: key.shopId),
    );

final adminShopRecentOrdersProvider = FutureProvider.autoDispose
    .family<List<OrderModel>, String>((ref, shopId) async {
      final page = await ref
          .read(ordersRepositoryProvider)
          .fetchOrders(shopId: shopId, limit: 5);
      return page.items;
    });

final adminShopRecentCustomersProvider = FutureProvider.autoDispose
    .family<List<CustomerModel>, String>((ref, shopId) async {
      final page = await ref
          .read(customersRepositoryProvider)
          .fetchCustomers(shopId: shopId, limit: 5);
      return page.items;
    });

final shopOwnerAccountProvider = FutureProvider.autoDispose
    .family<ShopOwnerAccount, String>(
      (ref, shopId) => ref.read(shopRepositoryProvider).fetchShopOwner(shopId),
    );
