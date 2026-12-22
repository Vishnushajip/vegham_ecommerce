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
import '../../../core/widgets/layouts/app_profile_menu.dart';
import '../../../core/widgets/loaders/app_loading.dart';
import '../../../core/widgets/states/app_states.dart';
import '../../shared/models/domain_models.dart';
import '../../shared/repositories/category_repository.dart';
import '../customers/repositories/customers_repository.dart';
import '../products/viewmodels/products_viewmodel.dart';

class ShopDashboardView extends ConsumerStatefulWidget {
  const ShopDashboardView({super.key, required this.shop});

  final ShopModel shop;

  @override
  ConsumerState<ShopDashboardView> createState() => _ShopDashboardViewState();
}

class _ShopDashboardViewState extends ConsumerState<ShopDashboardView> {
  ShopAnalyticsModel? _analytics;
  bool _loadingAnalytics = true;

  @override
  void initState() {
    super.initState();
    _loadAnalytics();
  }

  Future<void> _loadAnalytics() async {
    setState(() => _loadingAnalytics = true);
    try {
      final data = await ref.read(customersRepositoryProvider).fetchAnalytics();
      if (!mounted) return;
      setState(() {
        _analytics = data;
        _loadingAnalytics = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingAnalytics = false);
    }
  }

  Future<void> _refreshAll() async {
    await Future.wait([
      ref.read(shopProductsProvider.notifier).refresh(),
      _loadAnalytics(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final productsState = ref.watch(shopProductsProvider);
    final categories = ref.watch(categoriesProvider).valueOrNull ?? [];
    final categoryNames = {for (final c in categories) c.id: c.name};
    final isMobile = AppBreakpoints.isMobile(context);

    final items = productsState.items;
    final totalProducts = items.length;
    final inStock = items.where((p) => !p.isOutOfStock).length;
    final outOfStock = items.where((p) => p.isOutOfStock).length;
    final lowStock = items
        .where((p) => p.availableQuantity > 0 && p.availableQuantity <= 20)
        .toList();

    final categoryCounts = <String, int>{};
    for (final p in items) {
      final label = categoryNames[p.categoryId] ?? 'Other';
      categoryCounts[label] = (categoryCounts[label] ?? 0) + 1;
    }
    const palette = [
      AppColors.primary,
      AppColors.info,
      AppColors.accent,
      AppColors.success,
      AppColors.error,
    ];
    final donutData = categoryCounts.entries.toList().asMap().entries.map((e) {
      return ChartDatum(
        label: e.value.key,
        value: e.value.value,
        color: palette[e.key % palette.length],
      );
    }).toList();

    final a = _analytics;
    final salesChartData = a != null && a.dailySales.isNotEmpty
        ? a.dailySales
            .map(
              (d) => ChartDatum(
                label: d.label,
                value: d.amount.round(),
                color: AppColors.primary,
              ),
            )
            .toList()
        : [
            ChartDatum(
              label: 'Total',
              value: totalProducts,
              color: AppColors.primary,
            ),
            ChartDatum(
              label: 'In Stock',
              value: inStock,
              color: AppColors.success,
            ),
            ChartDatum(
              label: 'OOS',
              value: outOfStock,
              color: AppColors.error,
            ),
          ];

    return AppRefreshIndicator(
      onRefresh: _refreshAll,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: AppContentContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppPageHeader(
                title: 'Shop Dashboard',
                subtitle: isMobile
                    ? 'Pull down anytime to refresh live analytics.'
                    : 'Live sales, online customers, and inventory analytics for ${widget.shop.shopName}.',
                trailing: Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    AppButton(
                      label: 'Add Product',
                      icon: Icons.add_rounded,
                      onPressed: () => context.go('/shop/products/new'),
                    ),
                    AppButton(
                      label: 'View Customers',
                      variant: AppButtonVariant.outlined,
                      icon: Icons.people_outline_rounded,
                      onPressed: () => context.go('/shop/customers'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              if (productsState.isLoading && items.isEmpty && _loadingAnalytics)
                const AppLoading(label: 'Loading store analytics...')
              else ...[
                LayoutBuilder(
                  builder: (context, constraints) {
                    final w = constraints.maxWidth;
                    final cards = [
                      _ShopKpiCard(
                        label: 'Total Sales',
                        value: AppFormatters.price(a?.totalSales ?? 0),
                        badge: '${a?.totalOrders ?? 0} orders',
                        iconUrl: AppFlatIcons.shop,
                        fallback: Icons.account_balance_wallet_rounded,
                        color: AppColors.primary,
                        bg: AppColors.primarySurface,
                      ),
                      _ShopKpiCard(
                        label: "Today's Sales",
                        value: AppFormatters.price(a?.todaySales ?? 0),
                        badge: 'Live',
                        iconUrl: AppFlatIcons.activeShop,
                        fallback: Icons.trending_up_rounded,
                        color: AppColors.success,
                        bg: AppColors.successSurface,
                      ),
                      _ShopKpiCard(
                        label: 'Online Customers',
                        value: '${a?.onlineCustomers ?? 0}',
                        badge: '${a?.totalCustomers ?? 0} total',
                        iconUrl: AppFlatIcons.user,
                        fallback: Icons.people_rounded,
                        color: AppColors.info,
                        bg: AppColors.infoSurface,
                      ),
                      _ShopKpiCard(
                        label: 'Loyalty Points',
                        value: '${a?.totalLoyaltyPoints ?? 0}',
                        badge: 'Active',
                        iconUrl: AppFlatIcons.pending,
                        fallback: Icons.stars_rounded,
                        color: AppColors.warning,
                        bg: AppColors.warningSurface,
                      ),
                      _ShopKpiCard(
                        label: 'Total Products',
                        value: '$totalProducts',
                        badge: '$outOfStock OOS',
                        iconUrl: AppFlatIcons.products,
                        fallback: Icons.inventory_2_rounded,
                        color: AppColors.error,
                        bg: AppColors.errorSurface,
                      ),
                    ];
                    final spacing = isMobile ? AppSpacing.sm : AppSpacing.md;
                    if (w >= 1040) {
                      return Row(
                        children: [
                          for (var i = 0; i < cards.length; i++) ...[
                            if (i > 0) SizedBox(width: spacing),
                            Expanded(child: cards[i]),
                          ],
                        ],
                      );
                    }
                    if (w >= 680) {
                      return Column(
                        children: [
                          Row(
                            children: [
                              Expanded(child: cards[0]),
                              SizedBox(width: spacing),
                              Expanded(child: cards[1]),
                              SizedBox(width: spacing),
                              Expanded(child: cards[2]),
                            ],
                          ),
                          SizedBox(height: spacing),
                          Row(
                            children: [
                              Expanded(child: cards[3]),
                              SizedBox(width: spacing),
                              Expanded(child: cards[4]),
                            ],
                          ),
                        ],
                      );
                    }
                    return Column(
                      children: [
                        Row(
                          children: [
                            Expanded(child: cards[0]),
                            SizedBox(width: spacing),
                            Expanded(child: cards[1]),
                          ],
                        ),
                        SizedBox(height: spacing),
                        Row(
                          children: [
                            Expanded(child: cards[2]),
                            SizedBox(width: spacing),
                            Expanded(child: cards[3]),
                          ],
                        ),
                        SizedBox(height: spacing),
                        cards[4],
                      ],
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final bar = AppChartCard(
                      title: 'Last 7 days sales (₹)',
                      subtitle: 'Computed live from Firestore order records',
                      child: AppBarChart(height: 230, data: salesChartData),
                    );
                    final donut = AppChartCard(
                      title: 'Products by category',
                      subtitle: '${categoryCounts.length} active categories',
                      child: donutData.isEmpty
                          ? const Padding(
                              padding: EdgeInsets.all(AppSpacing.lg),
                              child: Text('No products yet.'),
                            )
                          : AppDonutChart(
                              centerValue: '$totalProducts',
                              centerLabel: 'items',
                              data: donutData,
                            ),
                    );
                    if (constraints.maxWidth >= 900) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 6, child: bar),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(flex: 5, child: donut),
                        ],
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        bar,
                        const SizedBox(height: AppSpacing.md),
                        donut,
                      ],
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                _LowStockCard(
                  items: lowStock,
                  onOpenProducts: () => context.go('/shop/products'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ShopKpiCard extends StatelessWidget {
  const _ShopKpiCard({
    required this.label,
    required this.value,
    required this.badge,
    required this.iconUrl,
    required this.fallback,
    required this.color,
    required this.bg,
  });

  final String label;
  final String value;
  final String badge;
  final String iconUrl;
  final IconData fallback;
  final Color color;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    final isMobile = AppBreakpoints.isMobile(context);
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.xlAll,
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.secondary.withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 3,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [color, color.withValues(alpha: 0.35)],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(isMobile ? AppSpacing.sm : AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: AppRadius.mdAll,
                      ),
                      alignment: Alignment.center,
                      child: AppFlatIcon(
                        url: iconUrl,
                        fallbackIcon: fallback,
                        size: 20,
                        color: color,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: AppRadius.pillAll,
                      ),
                      child: Text(
                        badge,
                        style: AppFonts.hint.copyWith(
                          fontSize: 10.5,
                          color: color,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.metricValue.copyWith(
                    fontSize: isMobile ? 22 : 26,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.note,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LowStockCard extends StatelessWidget {
  const _LowStockCard({
    required this.items,
    required this.onOpenProducts,
  });

  final List<ProductModel> items;
  final VoidCallback onOpenProducts;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.xlAll,
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Low Stock Alerts', style: AppFonts.sectionTitle),
                    Text(
                      'Items with 20 or fewer units remaining',
                      style: AppFonts.note,
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: onOpenProducts,
                child: const Text('View all'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Text('All active products are comfortably stocked.'),
            )
          else
            ...items.take(4).map(
                  (p) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        AppCachedImage(
                          storagePath: p.imagePath,
                          width: 40,
                          height: 40,
                          placeholderIcon: Icons.shopping_bag_outlined,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppFonts.label,
                              ),
                              Text(
                                '${AppFormatters.price(p.offerPrice ?? p.sellingPrice)} / ${p.unit}',
                                style: AppFonts.hint,
                              ),
                            ],
                          ),
                        ),
                        AppStatusBadge(
                          label:
                              'Qty: ${AppFormatters.quantity(p.availableQuantity)}',
                          tone: AppBadgeTone.warning,
                        ),
                      ],
                    ),
                  ),
                ),
        ],
      ),
    );
  }
}
