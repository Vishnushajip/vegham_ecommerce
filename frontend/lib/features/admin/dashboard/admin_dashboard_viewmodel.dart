import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../shared/models/domain_models.dart';
import '../shops/repositories/shop_repository.dart';

final adminDashboardProvider =
    AsyncNotifierProvider<AdminDashboardNotifier, DashboardStatsModel>(
      AdminDashboardNotifier.new,
    );

final pendingShopsPreviewProvider = FutureProvider.autoDispose<List<ShopModel>>(
  (ref) async {
    final page = await ref
        .read(shopRepositoryProvider)
        .fetchShops(approvalStatus: ShopApprovalStatus.pending.value, limit: 5);
    return page.items;
  },
);

class AdminDashboardNotifier extends AsyncNotifier<DashboardStatsModel> {
  @override
  Future<DashboardStatsModel> build() {
    return ref.read(shopRepositoryProvider).fetchDashboardStats();
  }

  Future<void> refresh() async {
    state = const AsyncLoading<DashboardStatsModel>().copyWithPrevious(state);
    state = await AsyncValue.guard(
      () => ref.read(shopRepositoryProvider).fetchDashboardStats(),
    );
  }

  void applyOptimisticDelta({
    int totalShops = 0,
    int activeShops = 0,
    int pendingShops = 0,
    int rejectedShops = 0,
    int totalProducts = 0,
  }) {
    final current = state.valueOrNull;
    if (current == null) return;
    state = AsyncData(
      DashboardStatsModel(
        totalShops: (current.totalShops + totalShops).clamp(0, 999999),
        activeShops: (current.activeShops + activeShops).clamp(0, 999999),
        pendingShops: (current.pendingShops + pendingShops).clamp(0, 999999),
        rejectedShops: (current.rejectedShops + rejectedShops).clamp(0, 999999),
        totalProducts: (current.totalProducts + totalProducts).clamp(0, 999999),
        updatedAt: DateTime.now().toIso8601String(),
      ),
    );
  }

  void restoreSnapshot(DashboardStatsModel? snapshot) {
    if (snapshot != null) {
      state = AsyncData(snapshot);
    }
  }
}
