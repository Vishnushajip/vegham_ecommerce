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
import '../../shared/models/domain_models.dart';
import '../../shared/repositories/category_repository.dart';
import '../../shop/widgets/shop_insight_widgets.dart';
import '../shops/viewmodels/admin_shops_viewmodel.dart';
import 'admin_dashboard_viewmodel.dart';
import '../../../core/errors/app_exception.dart';

class AdminDashboardView extends ConsumerWidget {
  const AdminDashboardView({super.key, required this.onViewShops});

  final VoidCallback onViewShops;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(adminDashboardProvider);
    final isMobile = AppBreakpoints.isMobile(context);
    final gap = isMobile ? AppSpacing.sm : AppSpacing.md;
    Future<void> refresh() {
      ref.invalidate(pendingShopsPreviewProvider);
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
                subtitle: AppFormatters.date(DateTime.now()),
                inlineTrailingOnMobile: true,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppIconButton(
                      icon: Icons.refresh_rounded,
                      tooltip: 'Refresh',
                      onPressed: refresh,
                    ),
                    if (!isMobile) ...[
                      const SizedBox(width: AppSpacing.xs),
                      AppButton(
                        label: 'Manage shops',
                        icon: Icons.storefront_rounded,
                        onPressed: onViewShops,
                      ),
                    ],
                  ],
                ),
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
                    onViewShops: onViewShops,
                    onReviewPending: () {
                      ref
                          .read(adminShopsProvider.notifier)
                          .setStatus(ShopApprovalStatus.pending.value);
                      onViewShops();
                    },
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

class _DashboardBody extends StatelessWidget {
  const _DashboardBody({
    required this.stats,
    required this.gap,
    required this.onViewShops,
    required this.onReviewPending,
  });

  final DashboardStatsModel stats;
  final double gap;
  final VoidCallback onViewShops;
  final VoidCallback onReviewPending;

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
        icon: Icons.store_mall_directory_outlined,
        color: AppColors.primary,
      ),
      _MetricCard(
        label: 'Active',
        value: stats.activeShops,
        caption: share(stats.activeShops),
        icon: Icons.verified_outlined,
        color: AppColors.success,
      ),
      _MetricCard(
        label: 'Pending approval',
        value: stats.pendingShops,
        caption: stats.pendingShops > 0 ? 'Needs review' : 'All reviewed',
        captionColor: stats.pendingShops > 0 ? AppColors.warning : null,
        icon: Icons.pending_actions_outlined,
        color: AppColors.warning,
        onTap: stats.pendingShops > 0 ? onReviewPending : null,
      ),
      _MetricCard(
        label: 'Rejected',
        value: stats.rejectedShops,
        caption: share(stats.rejectedShops),
        icon: Icons.block_rounded,
        color: AppColors.error,
      ),
      _MetricCard(
        label: 'Products',
        value: stats.totalProducts,
        caption: perShop,
        icon: Icons.inventory_2_outlined,
        color: AppColors.info,
      ),
    ];

    final pending = _PendingShopsCard(onReviewAll: onReviewPending);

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
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= 900) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 5, child: DashboardCharts(stats: stats)),
                  SizedBox(width: gap),
                  Expanded(flex: 6, child: pending),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DashboardCharts(stats: stats),
                SizedBox(height: gap),
                pending,
              ],
            );
          },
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

    return ShopSectionCard(
      title: 'Waiting for approval',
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
                              child: const Icon(
                                Icons.storefront_outlined,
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
                            const Icon(
                              Icons.chevron_right_rounded,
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
    this.caption = '',
    this.captionColor,
    this.onTap,
  });

  final String label;
  final int value;
  final IconData icon;
  final Color color;
  final String caption;
  final Color? captionColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final reduced = AppMotion.reduced(context);
    final isMobile = AppBreakpoints.isMobile(context);
    return Material(
      color: AppColors.surface,
      borderRadius: AppRadius.lgAll,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.lgAll,
        child: Container(
          padding: EdgeInsets.all(isMobile ? AppSpacing.sm : AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: AppRadius.lgAll,
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.note,
                    ),
                  ),
                  Icon(icon, size: 18, color: color),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: value.toDouble()),
                duration: reduced
                    ? Duration.zero
                    : const Duration(milliseconds: 520),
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
        ),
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

    return AppChartCard(
      title: 'Shops by status',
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
