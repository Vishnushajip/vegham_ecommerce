import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/responsive/app_breakpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/buttons/app_button.dart';
import '../../../core/widgets/charts/app_charts.dart';
import '../../../core/widgets/layouts/app_layout_widgets.dart';
import '../../../core/widgets/layouts/app_profile_menu.dart';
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
    final isMobile = AppBreakpoints.isMobile(context);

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
                subtitle: isMobile
                    ? 'Pull down anytime to refresh live metrics.'
                    : 'Live overview of registered shops and catalog inventory.',
                trailing: Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (!isMobile)
                      AppIconButton(
                        icon: Icons.refresh_rounded,
                        tooltip: 'Refresh Metrics',
                        size: 44,
                        onPressed: () =>
                            ref.read(adminDashboardProvider.notifier).refresh(),
                      ),
                    AppButton(
                      label: 'Manage Shops',
                      icon: Icons.storefront_rounded,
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
                      badge: 'Zones 1–6',
                      shortBadge: 'All',
                      iconUrl: AppFlatIcons.shop,
                      fallbackIcon: Icons.store_mall_directory_rounded,
                      accentColor: AppColors.primary,
                      accentBg: AppColors.primarySurface,
                    ),
                    _MetricCard(
                      label: 'Active Shops',
                      value: stats.activeShops,
                      badge: '$activePct% Live',
                      shortBadge: '$activePct%',
                      iconUrl: AppFlatIcons.activeShop,
                      fallbackIcon: Icons.verified_rounded,
                      accentColor: AppColors.success,
                      accentBg: AppColors.successSurface,
                    ),
                    _MetricCard(
                      label: 'Pending Approvals',
                      value: stats.pendingShops,
                      badge: stats.pendingShops > 0 ? 'Review' : 'Clear',
                      shortBadge: stats.pendingShops > 0 ? 'Review' : 'Clear',
                      iconUrl: AppFlatIcons.pending,
                      fallbackIcon: Icons.pending_actions_rounded,
                      accentColor: AppColors.warning,
                      accentBg: AppColors.warningSurface,
                    ),
                    _MetricCard(
                      label: 'Rejected Shops',
                      value: stats.rejectedShops,
                      badge: 'Declined',
                      shortBadge: 'Off',
                      iconUrl: AppFlatIcons.rejected,
                      fallbackIcon: Icons.block_rounded,
                      accentColor: AppColors.error,
                      accentBg: AppColors.errorSurface,
                    ),
                    _MetricCard(
                      label: 'Total Products',
                      value: stats.totalProducts,
                      badge: 'Catalog',
                      shortBadge: 'Catalog',
                      iconUrl: AppFlatIcons.products,
                      fallbackIcon: Icons.inventory_2_rounded,
                      accentColor: AppColors.info,
                      accentBg: AppColors.infoSurface,
                    ),
                  ];

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (statsAsync.isRefreshing)
                        const Padding(
                          padding: EdgeInsets.only(bottom: AppSpacing.xs),
                          child: LinearProgressIndicator(
                            minHeight: 2,
                            color: AppColors.primary,
                            backgroundColor: AppColors.primarySurface,
                          ),
                        ),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final width = constraints.maxWidth;
                          final spacing = isMobile
                              ? AppSpacing.sm
                              : AppSpacing.md;

                          if (width >= 1040) {
                            return Row(
                              children: [
                                for (var i = 0; i < cards.length; i++) ...[
                                  if (i > 0) SizedBox(width: spacing),
                                  Expanded(child: cards[i]),
                                ],
                              ],
                            );
                          }

                          if (width >= 760) {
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
                          borderRadius: AppRadius.xlAll,
                          border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.18),
                          ),
                          boxShadow: AppColors.softShadow,
                        ),
                        padding: EdgeInsets.all(
                          isMobile ? AppSpacing.md : AppSpacing.lg,
                        ),
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: AppSpacing.md,
                          runSpacing: AppSpacing.md,
                          children: [
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 620),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: AppColors.surface,
                                      borderRadius: AppRadius.mdAll,
                                      border: Border.all(
                                        color: AppColors.border,
                                      ),
                                    ),
                                    alignment: Alignment.center,
                                    child: const AppFlatIcon(
                                      url: AppFlatIcons.shop,
                                      fallbackIcon: Icons.storefront_rounded,
                                      size: 26,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Partner Store Operations',
                                          style: AppFonts.sectionTitle,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Approve or reject pending registrations, toggle store availability across Zones 1–6, and inspect live product catalogs.',
                                          style: AppFonts.note,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            AppButton(
                              label: 'Open Shop Directory',
                              icon: Icons.arrow_forward_rounded,
                              expandOnMobile: true,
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

class _MetricCard extends StatefulWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.badge,
    required this.shortBadge,
    required this.iconUrl,
    required this.fallbackIcon,
    required this.accentColor,
    required this.accentBg,
  });

  final String label;
  final int value;
  final String badge;
  final String shortBadge;
  final String iconUrl;
  final IconData fallbackIcon;
  final Color accentColor;
  final Color accentBg;

  @override
  State<_MetricCard> createState() => _MetricCardState();
}

class _MetricCardState extends State<_MetricCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final isMobile = AppBreakpoints.isMobile(context);
    final reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, _hovered ? -3 : 0, 0),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadius.xlAll,
          border: Border.all(
            color: _hovered
                ? widget.accentColor.withValues(alpha: 0.45)
                : AppColors.border,
          ),
          boxShadow: [
            BoxShadow(
              color: _hovered
                  ? widget.accentColor.withValues(alpha: 0.14)
                  : AppColors.secondary.withValues(alpha: 0.05),
              blurRadius: _hovered ? 24 : 14,
              offset: Offset(0, _hovered ? 10 : 4),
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
                  colors: [
                    widget.accentColor,
                    widget.accentColor.withValues(alpha: 0.35),
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(
                isMobile ? AppSpacing.sm : AppSpacing.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: isMobile ? 34 : 40,
                        height: isMobile ? 34 : 40,
                        decoration: BoxDecoration(
                          color: widget.accentBg,
                          borderRadius: AppRadius.mdAll,
                        ),
                        alignment: Alignment.center,
                        child: AppFlatIcon(
                          url: widget.iconUrl,
                          fallbackIcon: widget.fallbackIcon,
                          size: isMobile ? 19 : 22,
                          color: widget.accentColor,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: widget.accentBg,
                          borderRadius: AppRadius.pillAll,
                        ),
                        child: Text(
                          isMobile ? widget.shortBadge : widget.badge,
                          maxLines: 1,
                          style: AppFonts.hint.copyWith(
                            fontSize: 10.5,
                            color: widget.accentColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: isMobile ? AppSpacing.sm : AppSpacing.md),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: widget.value.toDouble()),
                    duration: reduced
                        ? Duration.zero
                        : const Duration(milliseconds: 520),
                    curve: Curves.easeOutCubic,
                    builder: (context, val, _) => Text(
                      val.round().toString(),
                      style: AppFonts.metricValue.copyWith(
                        fontSize: isMobile ? 24 : 30,
                      ),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    widget.label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.note.copyWith(
                      fontSize: isMobile ? 12 : 13,
                    ),
                  ),
                ],
              ),
            ),
          ],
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
