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
import '../../../core/widgets/layouts/app_insight_widgets.dart';
import '../../../core/errors/app_exception.dart';

import '../../../core/widgets/icons/app_icon.dart';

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
    final isMobile = AppBreakpoints.isMobile(context);
    final gap = isMobile ? AppSpacing.sm : AppSpacing.md;
    final today = AppFormatters.date(DateTime.now());
    final isViewing = user?.isViewSession ?? false;
    final canAddProduct = user?.can('products.create') ?? false;
    final title = isViewing ? shop.shopName : 'Dashboard';
    final subtitle = isViewing
        ? 'Read-only view • $today'
        : isOwner
        ? 'Your shop today • $today'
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
                title: title,
                subtitle: subtitle,
                icon: isViewing ? AppIcons.shop : AppIcons.dashboard,
                inlineTrailingOnMobile: !canAddProduct,
                trailing: Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    AppIconButton(
                      icon: AppIcons.refresh,
                      tooltip: 'Refresh',
                      onPressed: () => _refreshAll(ref, user),
                    ),
                    if (canAddProduct)
                      AppButton(
                        label: 'Add product',
                        icon: AppIcons.add,
                        onPressed: () => context.go('/shop/products/new'),
                      ),
                  ],
                ),
              ),
              SizedBox(height: gap),
              analytics.when(
                loading: () => const AppSkeletonCards(
                  count: 2,
                  height: 196,
                  minItemWidth: 360,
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
                    AppFadeIn(
                      child: _KpiSection(
                        data: data,
                        onViewAnalytics: canAnalytics
                            ? () => context.go('/shop/analytics')
                            : null,
                      ),
                    ),
                    SizedBox(height: gap),
                    _TrendSection(
                      data: data,
                      onViewAnalytics: canAnalytics
                          ? () => context.go('/shop/analytics')
                          : null,
                    ),
                    if (canCustomers && canOrders) ...[
                      SizedBox(height: gap),
                      const AppTwoColumn(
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
                    AppTwoColumn(
                      primaryFlex: 1,
                      secondaryFlex: 1,
                      primary: AppSectionCard(
                        title: 'Top sellers',
                        subtitle: 'Last $_dashboardRangeDays days',
                        icon: AppIcons.trophy,
                        tone: AppTone.amber,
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
                    if (isOwner) ...[SizedBox(height: gap), const _TeamCard()],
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
  const _KpiSection({required this.data, required this.onViewAnalytics});

  final ShopAnalyticsModel data;
  final VoidCallback? onViewAnalytics;

  @override
  Widget build(BuildContext context) {
    final todayChange = data.todayChangePercent;
    final rangeChange = data.rangeChangePercent;
    final trendLabel = todayChange != null
        ? '${AppFormatters.percentChange(todayChange)} vs yesterday'
        : data.todayOrders > 0
        ? '${AppFormatters.count(data.todayOrders)} orders today'
        : 'No sales yet today';
    final trendIcon = todayChange == null
        ? null
        : (todayChange >= 0 ? AppIcons.sortUp : AppIcons.sortDown);

    return AppTwoColumn(
      primaryFlex: 6,
      secondaryFlex: 5,
      equalHeight: true,
      primary: AppSalesHero(
        label: "Today's sales",
        amount: data.todaySales,
        trendLabel: trendLabel,
        trendIcon: trendIcon,
        icon: AppIcons.trendingUp,
        onTap: onViewAnalytics,
        figures: [
          AppHeroFigure(
            label: rangeChange == null
                ? 'Last $_dashboardRangeDays days'
                : 'Last $_dashboardRangeDays days · ${AppFormatters.percentChange(rangeChange)}',
            value: AppFormatters.price(data.rangeSales.round()),
          ),
          AppHeroFigure(
            label: 'Total sales',
            value: AppFormatters.compactPrice(data.totalSales),
          ),
          AppHeroFigure(
            label: 'Orders',
            value: AppFormatters.count(data.totalOrders),
          ),
        ],
      ),
      secondary: AppSectionCard(
        title: 'At a glance',
        subtitle: 'Customers and loyalty',
        icon: AppIcons.customers,
        tone: AppTone.violet,
        child: AppGlanceList(
          items: [
            AppGlanceItem(
              icon: AppIcons.online,
              tone: AppTone.sky,
              label: 'Online now',
              caption: '${AppFormatters.count(data.totalCustomers)} customers',
              value: AppFormatters.count(data.onlineCustomers),
            ),
            AppGlanceItem(
              icon: AppIcons.basket,
              tone: AppTone.amber,
              label: 'Average order',
              value: AppFormatters.price(data.averageOrderValue.round()),
            ),
            AppGlanceItem(
              icon: AppIcons.star,
              tone: AppTone.violet,
              label: 'Points issued',
              value: AppFormatters.count(data.totalLoyaltyPoints),
            ),
          ],
        ),
      ),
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
    return AppTwoColumn(
      primary: AppSectionCard(
        title: 'Sales this week',
        subtitle: 'Daily revenue',
        icon: AppIcons.trendingUp,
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
      secondary: AppSectionCard(
        title: 'Payment methods',
        subtitle: 'Last $_dashboardRangeDays days',
        icon: AppIcons.wallet,
        tone: AppTone.sky,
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
    return AppSectionCard(
      title: 'Customers online',
      icon: AppIcons.online,
      tone: AppTone.sky,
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
    return AppSectionCard(
      title: 'Recent purchases',
      icon: AppIcons.purchases,
      tone: AppTone.amber,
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
                  for (var i = 0; i < page.items.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    OrderTile(
                      order: page.items[i],
                      outlined: false,
                      onTap: () => showOrderDetail(context, page.items[i]),
                    ),
                  ],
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

    return AppSectionCard(
      title: 'Low stock',
      icon: AppIcons.warehouse,
      tone: AppTone.rose,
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
                      placeholderIcon: AppIcons.purchases,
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
    return AppSectionCard(
      title: 'Your team',
      icon: AppIcons.team,
      tone: AppTone.violet,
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
                      subtitle: '${member.staffRole} • @${member.username}',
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
