import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/responsive/app_breakpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/buttons/app_button.dart';
import '../../../core/widgets/charts/app_charts.dart';
import '../../../core/widgets/layouts/app_layout_widgets.dart';
import '../../../core/widgets/loaders/app_loading.dart';
import '../../../core/widgets/motion/app_fade_in.dart';
import '../../../core/widgets/states/app_states.dart';
import '../../../services/api/api_client.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../../shared/models/domain_models.dart';
import '../customers/repositories/customers_repository.dart';
import '../orders/repositories/orders_repository.dart';
import '../orders/widgets/order_widgets.dart';
import '../products/viewmodels/products_viewmodel.dart';
import '../staff/repositories/staff_repository.dart';
import '../widgets/shop_insight_widgets.dart';
import '../../../core/errors/app_exception.dart';

const int _dashboardRangeDays = 7;

final _onlineCustomersProvider =
    FutureProvider.autoDispose<PaginatedPayload<CustomerModel>>(
      (ref) => ref
          .read(customersRepositoryProvider)
          .fetchCustomers(isOnline: true, limit: 6),
    );

final _recentOrdersProvider =
    FutureProvider.autoDispose<PaginatedPayload<OrderModel>>(
      (ref) => ref.read(ordersRepositoryProvider).fetchOrders(limit: 6),
    );

final _teamProvider = FutureProvider.autoDispose<List<StaffMemberModel>>(
  (ref) => ref.read(staffRepositoryProvider).fetchStaff(),
);

class ShopDashboardView extends ConsumerWidget {
  const ShopDashboardView({super.key, required this.shop});

  final ShopModel shop;

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  Future<void> _refreshAll(WidgetRef ref, AppUser? user) async {
    ref.invalidate(shopAnalyticsProvider(_dashboardRangeDays));
    if (user?.canAccessPage(ShopPage.customers) ?? false) {
      ref.invalidate(_onlineCustomersProvider);
    }
    if (user?.canAccessPage(ShopPage.orders) ?? false) {
      ref.invalidate(_recentOrdersProvider);
    }
    if (user?.isShopOwner ?? false) ref.invalidate(_teamProvider);
    await ref.read(shopProductsProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;
    final analytics = ref.watch(shopAnalyticsProvider(_dashboardRangeDays));
    final canOrders = user?.canAccessPage(ShopPage.orders) ?? false;
    final canCustomers = user?.canAccessPage(ShopPage.customers) ?? false;
    final canProducts = user?.canAccessPage(ShopPage.products) ?? false;
    final canAnalytics = user?.canAccessPage(ShopPage.analytics) ?? false;
    final isOwner = user?.isShopOwner ?? false;
    final firstName = (user?.name ?? shop.ownerName).split(' ').first;
    final isMobile = AppBreakpoints.isMobile(context);
    final gap = isMobile ? AppSpacing.sm : AppSpacing.md;
    final today = AppFormatters.date(DateTime.now());
    final subtitle = isOwner
        ? today
        : '$today • ${user?.roleDisplayLabel ?? ''}';

    return AppRefreshIndicator(
      onRefresh: () => _refreshAll(ref, user),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: AppContentContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppPageHeader(
                title: '${_greeting()}, $firstName',
                subtitle: subtitle,
                trailing: Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    AppIconButton(
                      icon: Icons.refresh_rounded,
                      tooltip: 'Refresh',
                      onPressed: () => _refreshAll(ref, user),
                    ),
                    if (canProducts)
                      AppButton(
                        label: 'Add product',
                        icon: Icons.add_rounded,
                        onPressed: () => context.go('/shop/products/new'),
                      ),
                  ],
                ),
              ),
              SizedBox(height: gap),
              analytics.when(
                loading: () => const AppSkeletonCards(
                  count: 6,
                  height: 104,
                  minItemWidth: 180,
                ),
                error: (error, _) => AppError(
                  message: AppException.describe(error),
                  onRetry: () => ref.invalidate(
                    shopAnalyticsProvider(_dashboardRangeDays),
                  ),
                ),
                data: (data) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppFadeIn(child: _KpiSection(data: data)),
                    SizedBox(height: gap),
                    _TrendSection(
                      data: data,
                      onViewAnalytics: canAnalytics
                          ? () => context.go('/shop/analytics')
                          : null,
                    ),
                    if (canCustomers && canOrders) ...[
                      SizedBox(height: gap),
                      const ShopTwoColumn(
                        primaryFlex: 1,
                        secondaryFlex: 1,
                        primary: _RecentOrdersCard(),
                        secondary: _OnlineCustomersCard(),
                      ),
                    ] else if (canOrders) ...[
                      SizedBox(height: gap),
                      const _RecentOrdersCard(),
                    ] else if (canCustomers) ...[
                      SizedBox(height: gap),
                      const _OnlineCustomersCard(),
                    ],
                    SizedBox(height: gap),
                    ShopTwoColumn(
                      primaryFlex: 1,
                      secondaryFlex: 1,
                      primary: ShopSectionCard(
                        title: 'Top sellers',
                        subtitle: 'Last $_dashboardRangeDays days',
                        child: data.topProducts.isEmpty
                            ? const _EmptyLine('No sales recorded yet.')
                            : AppRankedBars(
                                data: [
                                  for (final p in data.topProducts.take(5))
                                    RankedBarDatum(
                                      label: p.name,
                                      value: p.revenue,
                                      valueLabel: AppFormatters.price(
                                        p.revenue.round(),
                                      ),
                                      caption:
                                          '${AppFormatters.quantity(p.quantity)} units sold',
                                    ),
                                ],
                              ),
                      ),
                      secondary: _InventorySection(
                        canOpenProducts: canProducts,
                      ),
                    ),
                    if (isOwner) ...[
                      SizedBox(height: gap),
                      const _TeamCard(),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KpiSection extends StatelessWidget {
  const _KpiSection({required this.data});

  final ShopAnalyticsModel data;

  @override
  Widget build(BuildContext context) {
    final todayChange = data.todayChangePercent;
    final rangeChange = data.rangeChangePercent;
    return ShopKpiGrid(
      cards: [
        ShopKpiCard(
          label: "Today's sales",
          value: data.todaySales,
          format: AppFormatters.compactPrice,
          icon: Icons.trending_up_rounded,
          color: AppColors.success,
          background: AppColors.successSurface,
          badge: todayChange == null
              ? '${data.todayOrders} orders'
              : '${AppFormatters.percentChange(todayChange)} vs yday',
          badgePositive: todayChange == null ? null : todayChange >= 0,
        ),
        ShopKpiCard(
          label: 'Last $_dashboardRangeDays days',
          value: data.rangeSales,
          format: AppFormatters.compactPrice,
          icon: Icons.account_balance_wallet_rounded,
          color: AppColors.primary,
          background: AppColors.primarySurface,
          badge: changeBadge(rangeChange),
          badgePositive: rangeChange == null ? null : rangeChange >= 0,
        ),
        ShopKpiCard(
          label: 'Total sales',
          value: data.totalSales,
          format: AppFormatters.compactPrice,
          icon: Icons.savings_rounded,
          color: AppColors.primaryDark,
          background: AppColors.primarySurface,
          badge: '${AppFormatters.count(data.totalOrders)} orders',
        ),
        ShopKpiCard(
          label: 'Online now',
          value: data.onlineCustomers.toDouble(),
          format: (v) => v.round().toString(),
          icon: Icons.wifi_tethering_rounded,
          color: AppColors.info,
          background: AppColors.infoSurface,
          badge: '${AppFormatters.count(data.totalCustomers)} customers',
        ),
        ShopKpiCard(
          label: 'Avg. order',
          value: data.averageOrderValue,
          format: (v) => AppFormatters.price(v.round()),
          icon: Icons.shopping_basket_rounded,
          color: AppColors.warning,
          background: AppColors.warningSurface,
        ),
        ShopKpiCard(
          label: 'Points issued',
          value: data.totalLoyaltyPoints.toDouble(),
          format: AppFormatters.count,
          icon: Icons.stars_rounded,
          color: AppColors.accent,
          background: AppColors.accentSurface,
        ),
      ],
    );
  }
}

class _TrendSection extends StatelessWidget {
  const _TrendSection({required this.data, required this.onViewAnalytics});

  final ShopAnalyticsModel data;
  final VoidCallback? onViewAnalytics;

  @override
  Widget build(BuildContext context) {
    final paymentData = [
      for (final share in data.paymentSplit)
        ChartDatum(
          label: paymentLabel(share.method),
          value: share.amount.round(),
          color: paymentColor(share.method),
        ),
    ];
    return ShopTwoColumn(
      primary: ShopSectionCard(
        title: 'Sales this week',
        subtitle: 'Daily revenue',
        action: onViewAnalytics == null
            ? null
            : TextButton(
                onPressed: onViewAnalytics,
                child: const Text('Full analytics'),
              ),
        child: data.salesSeries.isEmpty
            ? const _EmptyLine('No sales recorded yet.')
            : AppAreaChart(
                labels: [for (final p in data.salesSeries) p.label],
                values: [for (final p in data.salesSeries) p.amount],
                valueFormatter: AppFormatters.compactPrice,
              ),
      ),
      secondary: ShopSectionCard(
        title: 'Payment methods',
        subtitle: 'Last $_dashboardRangeDays days',
        child: paymentData.isEmpty
            ? const _EmptyLine('No payments recorded yet.')
            : AppDonutChart(
                data: paymentData,
                centerValue: AppFormatters.compactPrice(data.rangeSales),
                centerLabel: 'collected',
                size: 160,
                valueFormatter: AppFormatters.price,
              ),
      ),
    );
  }
}

class _OnlineCustomersCard extends ConsumerWidget {
  const _OnlineCustomersCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final online = ref.watch(_onlineCustomersProvider);
    return ShopSectionCard(
      title: 'Customers online',
      action: TextButton(
        onPressed: () => context.go('/shop/customers'),
        child: const Text('View all'),
      ),
      child: online.when(
        loading: () => const AppLoading(mode: AppLoadingMode.inline),
        error: (e, _) => AppError(
          message: AppException.describe(e),
          onRetry: () => ref.invalidate(_onlineCustomersProvider),
        ),
        data: (page) => page.items.isEmpty
            ? const _EmptyLine('Nobody is online right now.')
            : Column(
                children: [
                  for (final customer in page.items)
                    _PersonRow(
                      name: customer.name,
                      subtitle:
                          '${customer.phone} • ${AppFormatters.count(customer.loyaltyPoints)} pts',
                      trailing: const AppStatusBadge(
                        label: 'Online',
                        tone: AppBadgeTone.success,
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

class _RecentOrdersCard extends ConsumerWidget {
  const _RecentOrdersCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recent = ref.watch(_recentOrdersProvider);
    return ShopSectionCard(
      title: 'Recent purchases',
      action: TextButton(
        onPressed: () => context.go(ShopPage.routeFor(ShopPage.orders)),
        child: const Text('View all'),
      ),
      child: recent.when(
        loading: () => const AppLoading(mode: AppLoadingMode.inline),
        error: (e, _) => AppError(
          message: AppException.describe(e),
          onRetry: () => ref.invalidate(_recentOrdersProvider),
        ),
        data: (page) => page.items.isEmpty
            ? const _EmptyLine('No purchases yet.')
            : Column(
                children: [
                  for (final order in page.items)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                      child: OrderTile(
                        order: order,
                        onTap: () => showOrderDetail(context, order),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

class _InventorySection extends ConsumerWidget {
  const _InventorySection({required this.canOpenProducts});

  final bool canOpenProducts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(shopProductsProvider).items;
    final inStock = items.where((p) => !p.isOutOfStock).length;
    final outOfStock = items.length - inStock;
    final lowStock = items
        .where((p) => p.availableQuantity > 0 && p.availableQuantity <= 20)
        .toList();

    return ShopSectionCard(
      title: 'Low stock',
      subtitle: '$inStock in stock • $outOfStock out of stock',
      action: canOpenProducts
          ? TextButton(
              onPressed: () => context.go('/shop/products'),
              child: const Text('Manage'),
            )
          : null,
      child: lowStock.isEmpty
          ? const _EmptyLine('Every product is well stocked.')
          : Column(
              children: [
                for (final p in lowStock.take(5))
                  _PersonRow(
                    name: p.name,
                    subtitle:
                        '${AppFormatters.price(p.offerPrice ?? p.sellingPrice)} / ${p.unit}',
                    leading: AppCachedImage(
                      storagePath: p.imagePath,
                      width: 40,
                      height: 40,
                      placeholderIcon: Icons.shopping_bag_outlined,
                    ),
                    trailing: AppStatusBadge(
                      label:
                          'Qty: ${AppFormatters.quantity(p.availableQuantity)}',
                      tone: AppBadgeTone.warning,
                    ),
                  ),
              ],
            ),
    );
  }
}

class _TeamCard extends ConsumerWidget {
  const _TeamCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final team = ref.watch(_teamProvider);
    return ShopSectionCard(
      title: 'Your team',
      action: TextButton(
        onPressed: () => context.go('/shop/staff'),
        child: const Text('Manage staff'),
      ),
      child: team.when(
        loading: () => const AppLoading(mode: AppLoadingMode.inline),
        error: (e, _) => AppError(
          message: AppException.describe(e),
          onRetry: () => ref.invalidate(_teamProvider),
        ),
        data: (members) => members.isEmpty
            ? const _EmptyLine('No staff accounts yet.')
            : Column(
                children: [
                  for (final member in members.take(6))
                    _PersonRow(
                      name: member.name,
                      subtitle:
                          '${member.staffRole} • @${member.username}',
                      trailing: AppStatusBadge(
                        label: member.isActive ? 'Active' : 'Suspended',
                        tone: member.isActive
                            ? AppBadgeTone.success
                            : AppBadgeTone.error,
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

class _PersonRow extends StatelessWidget {
  const _PersonRow({
    required this.name,
    required this.subtitle,
    required this.trailing,
    this.leading,
  });

  final String name;
  final String subtitle;
  final Widget trailing;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          leading ??
              CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.primarySurface,
                child: Text(
                  name.isNotEmpty ? name[0].toUpperCase() : '?',
                  style: AppFonts.label.copyWith(color: AppColors.primary),
                ),
              ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.label,
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.hint,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          trailing,
        ],
      ),
    );
  }
}

class _EmptyLine extends StatelessWidget {
  const _EmptyLine(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Center(child: Text(message, style: AppFonts.note)),
    );
  }
}
