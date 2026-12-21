import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/buttons/app_button.dart';
import '../../../core/widgets/charts/app_charts.dart';
import '../../../core/widgets/layouts/app_layout_widgets.dart';
import '../../../core/widgets/loaders/app_loading.dart';
import '../../../core/widgets/states/app_states.dart';
import '../../shared/models/domain_models.dart';
import 'admin_dashboard_viewmodel.dart';

class AdminDashboardView extends ConsumerWidget {
  const AdminDashboardView({super.key, required this.onViewShops});

  final VoidCallback onViewShops;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(adminDashboardProvider);

    return AppRefreshIndicator(
      onRefresh: () => ref.read(adminDashboardProvider.notifier).refresh(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: AppContentContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppPageHeader(
                title: 'Dashboard',
                subtitle: 'Live overview of registered shops and catalog inventory.',
                trailing: Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    AppButton(
                      label: 'Refresh',
                      variant: AppButtonVariant.outlined,
                      icon: Icons.refresh_rounded,
                      onPressed: () =>
                          ref.read(adminDashboardProvider.notifier).refresh(),
                    ),
                    AppButton(
                      label: 'Manage Shops',
                      icon: Icons.storefront_outlined,
                      onPressed: onViewShops,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              statsAsync.when(
                loading: () =>
                    const AppLoading(label: 'Loading dashboard metrics...'),
                error: (err, _) => AppError(
                  message: err.toString(),
                  onRetry: () =>
                      ref.read(adminDashboardProvider.notifier).refresh(),
                ),
                data: (stats) {
                  final activePct = stats.totalShops > 0
                      ? ((stats.activeShops / stats.totalShops) * 100).round()
                      : 0;
                  final cards = [
                    _MetricCard(
                      label: 'Total Registered Shops',
                      value: stats.totalShops,
                      badge: 'All Zones',
                      icon: Icons.store_mall_directory_outlined,
                      accentColor: AppColors.primary,
                      accentBg: AppColors.primarySurface,
                    ),
                    _MetricCard(
                      label: 'Active Shops',
                      value: stats.activeShops,
                      badge: '$activePct% Live',
                      icon: Icons.verified_outlined,
                      accentColor: AppColors.success,
                      accentBg: AppColors.successSurface,
                    ),
                    _MetricCard(
                      label: 'Pending Approvals',
                      value: stats.pendingShops,
                      badge: stats.pendingShops > 0 ? 'Needs Review' : 'Clear',
                      icon: Icons.pending_actions_outlined,
                      accentColor: AppColors.warning,
                      accentBg: AppColors.warningSurface,
                    ),
                    _MetricCard(
                      label: 'Rejected Shops',
                      value: stats.rejectedShops,
                      badge: 'Declined',
                      icon: Icons.block_outlined,
                      accentColor: AppColors.error,
                      accentBg: AppColors.errorSurface,
                    ),
                    _MetricCard(
                      label: 'Total Products',
                      value: stats.totalProducts,
                      badge: 'Catalog',
                      icon: Icons.inventory_2_outlined,
                      accentColor: AppColors.info,
                      accentBg: AppColors.infoSurface,
                    ),
                  ];

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final width = constraints.maxWidth;
                          final cols = width >= 960
                              ? 5
                              : width >= 720
                                  ? 3
                                  : width >= 480
                                      ? 2
                                      : 1;
                          const spacing = AppSpacing.md;
                          final cardWidth =
                              (width - spacing * (cols - 1)) / cols;
                          return Wrap(
                            spacing: spacing,
                            runSpacing: spacing,
                            children: cards
                                .map((c) => SizedBox(width: cardWidth, child: c))
                                .toList(),
                          );
                        },
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      DashboardCharts(stats: stats),
                      const SizedBox(height: AppSpacing.lg),
                      Container(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.primarySurface, AppColors.surface],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: AppRadius.lgAll,
                          border: Border.all(color: AppColors.border),
                        ),
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: AppSpacing.md,
                          runSpacing: AppSpacing.md,
                          children: [
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 620),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Partner Store Operations',
                                    style: AppFonts.sectionTitle,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Approve or reject pending registrations, toggle store availability across Zones 1–6, and inspect live product catalogs.',
                                    style: AppFonts.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            AppButton(
                              label: 'Open Shop Directory',
                              icon: Icons.arrow_forward_rounded,
                              onPressed: onViewShops,
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.badge,
    required this.icon,
    required this.accentColor,
    required this.accentBg,
  });

  final String label;
  final int value;
  final String badge;
  final IconData icon;
  final Color accentColor;
  final Color accentBg;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: accentBg,
                  borderRadius: AppRadius.mdAll,
                ),
                child: Icon(icon, size: 20, color: accentColor),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: accentBg,
                  borderRadius: AppRadius.pillAll,
                ),
                child: Text(
                  badge,
                  style: AppFonts.caption.copyWith(
                    color: accentColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(value.toString(), style: AppFonts.metricValue),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.bodySmall,
          ),
        ],
      ),
    );
  }
}

class DashboardCharts extends StatelessWidget {
  const DashboardCharts({required this.stats});

  final DashboardStatsModel stats;

  @override
  Widget build(BuildContext context) {
    final approved = (stats.totalShops - stats.pendingShops - stats.rejectedShops)
        .clamp(0, 999999);
    final inactiveApproved = (approved - stats.activeShops).clamp(0, 999999);
    final avgProducts = stats.totalShops > 0
        ? (stats.totalProducts / stats.totalShops).toStringAsFixed(1)
        : '0';

    final barChart = AppChartCard(
      title: 'Shops by status',
      subtitle: 'Registrations at each stage of the approval pipeline',
      child: AppBarChart(
        height: 236,
        data: [
          ChartDatum(label: 'Total', value: stats.totalShops, color: AppColors.primary),
          ChartDatum(label: 'Active', value: stats.activeShops, color: AppColors.success),
          ChartDatum(label: 'Pending', value: stats.pendingShops, color: AppColors.accent),
          ChartDatum(label: 'Rejected', value: stats.rejectedShops, color: AppColors.error),
          ChartDatum(label: 'Products', value: stats.totalProducts, color: AppColors.info),
        ],
      ),
    );

    final donut = AppChartCard(
      title: 'Approval breakdown',
      subtitle: '$avgProducts products per shop on average',
      child: AppDonutChart(
        centerValue: '${stats.totalShops}',
        centerLabel: 'shops',
        data: [
          ChartDatum(label: 'Active', value: stats.activeShops, color: AppColors.success),
          ChartDatum(label: 'Approved, inactive', value: inactiveApproved, color: AppColors.info),
          ChartDatum(label: 'Pending', value: stats.pendingShops, color: AppColors.accent),
          ChartDatum(label: 'Rejected', value: stats.rejectedShops, color: AppColors.error),
        ],
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 900) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 6, child: barChart),
              const SizedBox(width: AppSpacing.md),
              Expanded(flex: 5, child: donut),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [barChart, const SizedBox(height: AppSpacing.md), donut],
        );
      },
    );
  }
}
