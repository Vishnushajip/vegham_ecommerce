import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/responsive/app_breakpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/buttons/app_button.dart';
import '../../../core/widgets/charts/app_charts.dart';
import '../../../core/widgets/layouts/app_layout_widgets.dart';
import '../../../core/widgets/loaders/app_loading.dart';
import '../../../core/widgets/motion/app_fade_in.dart';
import '../../../core/widgets/states/app_states.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/widgets/icons/app_icon.dart';
import '../../../core/widgets/layouts/app_insight_widgets.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../../shared/models/domain_models.dart';
import '../../shared/repositories/category_repository.dart';
import '../analytics/repositories/platform_analytics_repository.dart';
import '../analytics/viewmodels/admin_analytics_viewmodel.dart';
import '../shops/viewmodels/admin_shops_viewmodel.dart';
import 'admin_dashboard_viewmodel.dart';

class AdminDashboardView extends ConsumerWidget {
  const AdminDashboardView({
    super.key,
    required this.onViewShops,
    required this.onViewAnalytics,
  });

  final VoidCallback onViewShops;
  final VoidCallback onViewAnalytics;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(adminDashboardProvider);
    final user = ref.watch(authProvider.select((state) => state.user));
    final canAnalytics = user?.can('analytics.view') ?? false;
    final canShops = user?.can('shops.view') ?? false;
    final isMobile = AppBreakpoints.isMobile(context);
    final gap = isMobile ? AppSpacing.sm : AppSpacing.md;
    Future<void> refresh() {
      ref.invalidate(pendingShopsPreviewProvider);
      ref.invalidate(platformSummaryProvider);
      return ref.read(adminDashboardProvider.notifier).refresh();
    }

    return AppRefreshIndicator(
      onRefresh: refresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: AppContentContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppPageHeader(
                title: 'Dashboard',
                subtitle: 'Platform overview and shops waiting for you',
                icon: AppIcons.dashboard,
                inlineTrailingOnMobile: true,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppIconButton(
                      icon: AppIcons.refresh,
                      tooltip: 'Refresh',
                      onPressed: refresh,
                    ),
                    if (!isMobile && canShops) ...[
                      const SizedBox(width: AppSpacing.xs),
                      AppButton(
                        label: 'Manage shops',
                        icon: AppIcons.shop,
                        onPressed: onViewShops,
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(height: gap),
              _SalesSummary(
                onViewAnalytics: canAnalytics ? onViewAnalytics : null,
              ),
              SizedBox(height: gap),
              statsAsync.when(
                loading: () => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const AppSkeletonCards(
                      count: 5,
                      height: 104,
                      minItemWidth: 190,
                    ),
                    SizedBox(height: gap),
                    const AppSkeletonCards(count: 1, height: 280),
                  ],
                ),
                error: (err, _) => AppError(
                  message: AppException.describe(err),
                  onRetry: refresh,
                ),
                data: (stats) => AppFadeIn(
                  child: _DashboardBody(
                    stats: stats,
                    gap: gap,
                    onReviewPending: canShops
                        ? () {
                            ref
                                .read(adminShopsProvider.notifier)
                                .setStatus(ShopApprovalStatus.pending.value);
                            onViewShops();
                          }
                        : null,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SalesSummary extends ConsumerWidget {
  const _SalesSummary({required this.onViewAnalytics});

  final VoidCallback? onViewAnalytics;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(platformSummaryProvider);
    return summary.when(
      loading: () =>
          const AppSkeletonCards(count: 2, height: 196, minItemWidth: 360),
      error: (error, _) => AppSectionCard(
        title: 'Sales',
        icon: AppIcons.sales,
        child: AppError(
          message: AppException.describe(error),
          onRetry: () => ref.invalidate(platformSummaryProvider),
        ),
      ),
      data: (data) => AppFadeIn(
        child: AppTwoColumn(
          primaryFlex: 6,
          secondaryFlex: 5,
          equalHeight: true,
          primary: _SalesHero(summary: data, onViewAnalytics: onViewAnalytics),
          secondary: _TopShopsCard(
            shops: data.topShops,
            onViewAnalytics: onViewAnalytics,
          ),
        ),
      ),
    );
  }
}

class _SalesHero extends StatelessWidget {
  const _SalesHero({required this.summary, required this.onViewAnalytics});

  final PlatformSummaryModel summary;
  final VoidCallback? onViewAnalytics;

  @override
  Widget build(BuildContext context) {
    final change = summary.rangeChangePercent;
    final days = summary.rangeDays;
    final trendLabel = change != null
        ? '${AppFormatters.percentChange(change)} vs previous $days days'
        : summary.rangeSales > 0
        ? 'New sales this period'
        : 'No sales in the last $days days';
    final trendIcon = change == null
        ? null
        : (change >= 0 ? AppIcons.sortUp : AppIcons.sortDown);

    return AppSalesHero(
      label: 'Total sales · all shops',
      amount: summary.totalSales,
      trendLabel: trendLabel,
      trendIcon: trendIcon,
      onTap: onViewAnalytics,
      figures: [
        AppHeroFigure(
          label: 'Last $days days',
          value: AppFormatters.price(summary.rangeSales.round()),
        ),
        AppHeroFigure(
          label: 'Purchases',
          value: AppFormatters.count(summary.totalOrders),
        ),
        AppHeroFigure(
          label: 'Customers',
          value: AppFormatters.count(summary.totalCustomers),
        ),
      ],
    );
  }
}

class _TopShopsCard extends StatelessWidget {
  const _TopShopsCard({required this.shops, required this.onViewAnalytics});

  final List<PlatformTopShop> shops;
  final VoidCallback? onViewAnalytics;

  @override
  Widget build(BuildContext context) {
    return AppSectionCard(
      title: 'Top shops',
      subtitle: 'By all-time sales',
      icon: AppIcons.trophy,
      tone: AppTone.amber,
      action: onViewAnalytics == null
          ? null
          : TextButton(
              onPressed: onViewAnalytics,
              child: const Text('Analytics'),
            ),
      child: shops.isEmpty
          ? const AppNoDataMessage(message: 'No shop has made a sale yet.')
          : AppRankedBars(
              color: AppColors.primary,
              data: [
                for (final shop in shops)
                  RankedBarDatum(
                    label: shop.shopName,
                    value: shop.totalSales,
                    valueLabel: AppFormatters.compactPrice(shop.totalSales),
                    caption: '${AppFormatters.count(shop.customers)} customers',
                  ),
              ],
            ),
    );
  }
}

class _DashboardBody extends StatelessWidget {
  const _DashboardBody({
    required this.stats,
    required this.gap,
    required this.onReviewPending,
  });

  final DashboardStatsModel stats;
  final double gap;
  final VoidCallback? onReviewPending;

  @override
  Widget build(BuildContext context) {
    final total = stats.totalShops;
    String share(int value) =>
        total > 0 ? '${(value * 100 / total).round()}% of shops' : '';
    final perShop = total > 0
        ? '${(stats.totalProducts / total).toStringAsFixed(1)} per shop'
        : '';

    final metrics = [
      _MetricCard(
        label: 'Total shops',
        value: stats.totalShops,
        icon: AppIcons.shopLocation,
        color: AppColors.primary,
        background: AppColors.primarySurface,
      ),
      _MetricCard(
        label: 'Active',
        value: stats.activeShops,
        caption: share(stats.activeShops),
        icon: AppIcons.verified,
        color: AppColors.success,
        background: AppColors.successSurface,
      ),
      _MetricCard(
        label: 'Pending approval',
        value: stats.pendingShops,
        caption: stats.pendingShops > 0 ? 'Needs review' : 'All reviewed',
        captionColor: stats.pendingShops > 0 ? AppColors.warning : null,
        icon: AppIcons.pending,
        color: AppColors.warning,
        background: AppColors.warningSurface,
        onTap: stats.pendingShops > 0 ? onReviewPending : null,
      ),
      _MetricCard(
        label: 'Rejected',
        value: stats.rejectedShops,
        caption: share(stats.rejectedShops),
        icon: AppIcons.blocked,
        color: AppColors.error,
        background: AppColors.errorSurface,
      ),
      _MetricCard(
        label: 'Products',
        value: stats.totalProducts,
        caption: perShop,
        icon: AppIcons.products,
        color: AppColors.info,
        background: AppColors.infoSurface,
      ),
    ];

    final pending = onReviewPending == null
        ? null
        : _PendingShopsCard(onReviewAll: onReviewPending!);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppResponsiveGrid(
          minItemWidth: 150,
          maxColumns: 5,
          spacing: gap,
          children: metrics,
        ),
        SizedBox(height: gap),
        if (pending == null)
          DashboardCharts(stats: stats)
        else
          AppTwoColumn(
            primaryFlex: 5,
            secondaryFlex: 6,
            primary: DashboardCharts(stats: stats),
            secondary: pending,
          ),
      ],
    );
  }
}

class _PendingShopsCard extends ConsumerWidget {
  const _PendingShopsCard({required this.onReviewAll});

  final VoidCallback onReviewAll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(pendingShopsPreviewProvider);
    final categories = ref.watch(categoriesProvider).valueOrNull ?? [];
    String categoryName(String id) =>
        categories.where((c) => c.id == id).map((c) => c.name).firstOrNull ??
        id;

    return AppSectionCard(
      title: 'Waiting for approval',
      icon: AppIcons.pending,
      tone: AppTone.amber,
      action: TextButton(onPressed: onReviewAll, child: const Text('Review')),
      child: pending.when(
        loading: () =>
            const AppSkeletonCards(count: 3, height: 48, minItemWidth: 600),
        error: (error, _) => AppError(
          message: AppException.describe(error),
          onRetry: () => ref.invalidate(pendingShopsPreviewProvider),
        ),
        data: (shops) => shops.isEmpty
            ? Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                child: Center(
                  child: Text('No shops waiting.', style: AppFonts.note),
                ),
              )
            : Column(
                children: [
                  for (var i = 0; i < shops.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    InkWell(
                      onTap: onReviewAll,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.sm,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: AppColors.warningSurface,
                                borderRadius: AppRadius.smAll,
                              ),
                              child: const AppIcon(
                                AppIcons.shop,
                                size: 18,
                                color: AppColors.warning,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    shops[i].shopName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppFonts.label,
                                  ),
                                  Text(
                                    '${shops[i].ownerName} • ${categoryName(shops[i].categoryId)} • ${shops[i].deliveryZone}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppFonts.hint,
                                  ),
                                ],
                              ),
                            ),
                            const AppIcon(
                              AppIcons.chevronRight,
                              size: 20,
                              color: AppColors.icon,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.background,
    this.caption = '',
    this.captionColor,
    this.onTap,
  });

  final String label;
  final int value;
  final AppIconData icon;
  final Color color;
  final Color background;
  final String caption;
  final Color? captionColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final reduced = AppMotion.reduced(context);
    final isMobile = AppBreakpoints.isMobile(context);
    final bubble = isMobile ? 34.0 : 40.0;
    return AppCard(
      onTap: onTap,
      padding: EdgeInsets.all(isMobile ? AppSpacing.sm + 2 : AppSpacing.md + 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: bubble,
                height: bubble,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: BorderRadius.circular(bubble * 0.32),
                ),
                child: AppIcon(icon, size: bubble * 0.52, color: color),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.note.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                    height: 1.2,
                  ),
                ),
              ),
              if (onTap != null)
                const AppIcon(
                  AppIcons.chevronRight,
                  size: 16,
                  color: AppColors.icon,
                ),
            ],
          ),
          SizedBox(height: isMobile ? AppSpacing.sm : AppSpacing.md),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: value.toDouble()),
            duration: reduced
                ? Duration.zero
                : const Duration(milliseconds: 620),
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => Text(
              AppFormatters.count(v.round()),
              style: AppFonts.metricValue.copyWith(
                fontSize: isMobile ? 22 : 26,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            caption.isEmpty ? ' ' : caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.hint.copyWith(color: captionColor),
          ),
        ],
      ),
    );
  }
}

class DashboardCharts extends StatelessWidget {
  const DashboardCharts({super.key, required this.stats});

  final DashboardStatsModel stats;

  @override
  Widget build(BuildContext context) {
    final approved =
        (stats.totalShops - stats.pendingShops - stats.rejectedShops).clamp(
          0,
          999999,
        );
    final inactiveApproved = (approved - stats.activeShops).clamp(0, 999999);

    return AppSectionCard(
      title: 'Shops by status',
      icon: AppIcons.statistics,
      tone: AppTone.sky,
      child: AppDonutChart(
        size: 170,
        centerValue: AppFormatters.count(stats.totalShops),
        centerLabel: 'shops',
        data: [
          ChartDatum(
            label: 'Active',
            value: stats.activeShops,
            color: AppColors.success,
          ),
          ChartDatum(
            label: 'Approved, inactive',
            value: inactiveApproved,
            color: AppColors.info,
          ),
          ChartDatum(
            label: 'Pending',
            value: stats.pendingShops,
            color: AppColors.accent,
          ),
          ChartDatum(
            label: 'Rejected',
            value: stats.rejectedShops,
            color: AppColors.error,
          ),
        ],
      ),
    );
  }
}
