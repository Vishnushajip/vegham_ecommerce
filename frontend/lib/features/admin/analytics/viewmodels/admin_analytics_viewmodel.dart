import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../repositories/platform_analytics_repository.dart';

final platformAnalyticsProvider = FutureProvider.autoDispose
    .family<PlatformAnalyticsModel, int>(
      (ref, days) => ref
          .read(platformAnalyticsRepositoryProvider)
          .fetchAnalytics(days: days),
    );

final platformSummaryProvider =
    FutureProvider.autoDispose<PlatformSummaryModel>(
      (ref) => ref.read(platformAnalyticsRepositoryProvider).fetchSummary(),
    );

class PlatformCustomersState extends Equatable {
  const PlatformCustomersState({
    this.items = const [],
    this.isLoading = true,
    this.isLoadingMore = false,
    this.hasMore = false,
    this.nextCursor,
    this.errorMessage,
    this.loadMoreError = false,
    this.shopId,
    this.search = '',
    this.isOnline,
  });

  final List<PlatformCustomer> items;
  final bool isLoading;
  final bool isLoadingMore;
  final bool hasMore;
  final String? nextCursor;
  final String? errorMessage;
  final bool loadMoreError;
  final String? shopId;
  final String search;
  final bool? isOnline;

  int get activeFilterCount =>
      (shopId == null ? 0 : 1) +
      (isOnline == null ? 0 : 1) +
      (search.isEmpty ? 0 : 1);

  PlatformCustomersState copyWith({
    List<PlatformCustomer>? items,
    bool? isLoading,
    bool? isLoadingMore,
    bool? hasMore,
    String? nextCursor,
    bool clearCursor = false,
    String? errorMessage,
    bool clearError = false,
    bool? loadMoreError,
    String? shopId,
    bool clearShop = false,
    String? search,
    bool? isOnline,
    bool clearOnline = false,
  }) {
    return PlatformCustomersState(
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasMore: hasMore ?? this.hasMore,
      nextCursor: clearCursor ? null : (nextCursor ?? this.nextCursor),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      loadMoreError: loadMoreError ?? this.loadMoreError,
      shopId: clearShop ? null : (shopId ?? this.shopId),
      search: search ?? this.search,
      isOnline: clearOnline ? null : (isOnline ?? this.isOnline),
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
    shopId,
    search,
    isOnline,
  ];
}

class PlatformCustomersNotifier
    extends AutoDisposeNotifier<PlatformCustomersState> {
  CancelToken? _cancelToken;
  int _generation = 0;

  PlatformAnalyticsRepository get _repository =>
      ref.read(platformAnalyticsRepositoryProvider);

  @override
  PlatformCustomersState build() {
    ref.onDispose(() => _cancelToken?.cancel());
    Future.microtask(refresh);
    return const PlatformCustomersState();
  }

  Future<void> refresh() async {
    _cancelToken?.cancel();
    final token = _cancelToken = CancelToken();
    final gen = ++_generation;
    state = state.copyWith(
      isLoading: true,
      isLoadingMore: false,
      clearError: true,
      loadMoreError: false,
      clearCursor: true,
    );
    try {
      final page = await _repository.fetchCustomers(
        shopId: state.shopId,
        search: state.search,
        isOnline: state.isOnline,
        cancelToken: token,
      );
      if (gen != _generation) return;
      state = state.copyWith(
        items: page.items,
        isLoading: false,
        hasMore: page.hasMore,
        nextCursor: page.nextCursor,
        clearCursor: page.nextCursor == null,
      );
    } catch (error) {
      if (gen != _generation || _isCancelled(error)) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: AppException.describe(error),
      );
    }
  }

  Future<void> loadMore() async {
    if (state.isLoading || state.isLoadingMore || !state.hasMore) return;
    final cursor = state.nextCursor;
    if (cursor == null) return;
    final gen = _generation;
    state = state.copyWith(isLoadingMore: true, loadMoreError: false);
    try {
      final page = await _repository.fetchCustomers(
        shopId: state.shopId,
        search: state.search,
        isOnline: state.isOnline,
        cursor: cursor,
        cancelToken: _cancelToken,
      );
      if (gen != _generation) return;
      final known = {for (final item in state.items) item.customer.id};
      state = state.copyWith(
        items: [
          ...state.items,
          for (final item in page.items)
            if (!known.contains(item.customer.id)) item,
        ],
        isLoadingMore: false,
        hasMore: page.hasMore,
        nextCursor: page.nextCursor,
        clearCursor: page.nextCursor == null,
      );
    } catch (error) {
      if (gen != _generation || _isCancelled(error)) return;
      state = state.copyWith(isLoadingMore: false, loadMoreError: true);
    }
  }

  void setShop(String? shopId) {
    if (shopId == state.shopId) return;
    state = shopId == null
        ? state.copyWith(clearShop: true)
        : state.copyWith(shopId: shopId);
    refresh();
  }

  void setSearch(String value) {
    final search = value.trim();
    if (search == state.search) return;
    state = state.copyWith(search: search);
    refresh();
  }

  void setOnline(bool? isOnline) {
    if (isOnline == state.isOnline) return;
    state = isOnline == null
        ? state.copyWith(clearOnline: true)
        : state.copyWith(isOnline: isOnline);
    refresh();
  }

  void clearFilters() {
    if (state.activeFilterCount == 0) return;
    state = state.copyWith(clearShop: true, clearOnline: true, search: '');
    refresh();
  }

  bool _isCancelled(Object error) =>
      (error is AppException && error.errorCode == 'CANCELLED') ||
      (error is DioException && error.type == DioExceptionType.cancel);
}

final platformCustomersProvider =
    NotifierProvider.autoDispose<
      PlatformCustomersNotifier,
      PlatformCustomersState
    >(PlatformCustomersNotifier.new);
