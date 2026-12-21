import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../shared/models/domain_models.dart';
import '../shops/repositories/shop_repository.dart';

final adminDashboardProvider = AsyncNotifierProvider<AdminDashboardNotifier, DashboardStatsModel>(
  AdminDashboardNotifier.new,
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
}
