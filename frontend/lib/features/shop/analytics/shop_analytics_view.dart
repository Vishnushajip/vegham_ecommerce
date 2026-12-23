import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/responsive/app_breakpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/buttons/app_button.dart';
import '../../../core/widgets/charts/app_charts.dart';
import '../../../core/widgets/inputs/app_segmented_control.dart';
import '../../../core/widgets/layouts/app_layout_widgets.dart';
import '../../../core/widgets/loaders/app_loading.dart';
import '../../../core/widgets/motion/app_fade_in.dart';
import '../../../core/widgets/states/app_states.dart';
import '../orders/repositories/orders_repository.dart';
import '../orders/widgets/order_widgets.dart';
import '../../../core/widgets/layouts/app_insight_widgets.dart';
import '../../../core/errors/app_exception.dart';

import '../../../core/widgets/icons/app_icon.dart';

const List<int> _rangeOptions = [7, 30, 90];

class ShopAnalyticsView extends ConsumerStatefulWidget {
  const ShopAnalyticsView({super.key});

  @override
  ConsumerState<ShopAnalyticsView> createState() => _ShopAnalyticsViewState();
}

class _ShopAnalyticsViewState extends ConsumerState<ShopAnalyticsView> {
  int _days = 7;

  Future<void> _refresh() async {
    ref.invalidate(shopAnalyticsProvider(_days));
    try {
      await ref.read(shopAnalyticsProvider(_days).future);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final analytics = ref.watch(shopAnalyticsProvider(_days));
    final isMobile = AppBreakpoints.isMobile(context);
    final gap = isMobile ? AppSpacing.sm : AppSpacing.md;
    final range = AppSegmentedControl<int>(
      segments: [
        for (final days in _rangeOptions) AppSegment(days, '$days days'),
      ],
      selected: _days,
      onChanged: (days) => setState(() => _days = days),
      expand: isMobile,
    );
    final refreshButton = AppIconButton(
      icon: AppIcons.refresh,
      tooltip: 'Refresh',
      onPressed: _refresh,
    );

    return AppRefreshIndicator(
      onRefresh: _refresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: AppContentContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppPageHeader(
                title: 'Analytics',
                subtitle: 'Sales, purchases and customers over time',
                icon: AppIcons.analytics,
                tone: AppTone.violet,
                inlineTrailingOnMobile: true,
                trailing: isMobile
                    ? refreshButton
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          range,
                          const SizedBox(width: AppSpacing.xs),
                          refreshButton,
                        ],
                      ),
              ),
              if (isMobile) ...[const SizedBox(height: AppSpacing.sm), range],
              SizedBox(height: gap),
              analytics.when(
                loading: () => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const AppSkeletonCards(
                      count: 6,
                      height: 104,
                      minItemWidth: 180,
                    ),
                    SizedBox(height: gap),
                    const AppSkeletonCards(
                      count: 2,
                      height: 300,
                      minItemWidth: 420,
                    ),
                  ],
                ),
                error: (error, _) => AppError(
                  message: AppException.describe(error),
                  onRetry: () => ref.invalidate(shopAnalyticsProvider(_days)),
                ),
                data: (data) => AppFadeIn(
                  child: _AnalyticsBody(data: data, days: _days, gap: gap),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnalyticsBody extends StatelessWidget {
  const _AnalyticsBody({
    required this.data,
    required this.days,
    required this.gap,
  });

  final ShopAnalyticsModel data;
  final int days;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final change = data.rangeChangePercent;
    final todayChange = data.todayChangePercent;
    final paymentData = [
      for (final share in data.paymentSplit)
        ChartDatum(
          label: paymentLabel(share.method),
          value: share.amount.round(),
          color: paymentColor(share.method),
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppKpiGrid(
          cards: [
            AppKpiCard(
              label: 'Revenue',
              value: data.rangeSales,
              format: (v) => AppFormatters.compactPrice(v),
              icon: AppIcons.wallet,
              color: AppColors.primary,
              background: AppColors.primarySurface,
              badge: changeBadge(change),
              badgePositive: change == null ? null : change >= 0,
            ),
            AppKpiCard(
              label: "Today's sales",
              value: data.todaySales,
              format: (v) => AppFormatters.compactPrice(v),
              icon: AppIcons.today,
              color: AppColors.success,
              background: AppColors.successSurface,
              badge: todayChange == null
                  ? '${data.todayOrders} orders'
                  : '${AppFormatters.percentChange(todayChange)} vs yday',
              badgePositive: todayChange == null ? null : todayChange >= 0,
            ),
            AppKpiCard(
              label: 'Purchases',
              value: data.rangeOrders.toDouble(),
              format: (v) => v.round().toString(),
              icon: AppIcons.receipt,
              color: AppColors.info,
              background: AppColors.infoSurface,
              badge: '${data.totalOrders} all time',
            ),
            AppKpiCard(
              label: 'Avg. order',
              value: data.averageOrderValue,
              format: (v) => AppFormatters.price(v.round()),
              icon: AppIcons.basket,
              color: AppColors.warning,
              background: AppColors.warningSurface,
            ),
            AppKpiCard(
              label: 'New customers',
              value: data.newCustomers.toDouble(),
              format: (v) => v.round().toString(),
              icon: AppIcons.addUser,
              color: AppColors.accent,
              background: AppColors.accentSurface,
              badge: '${data.totalCustomers} total',
            ),
            AppKpiCard(
              label: 'Total sales',
              value: data.totalSales,
              format: (v) => AppFormatters.compactPrice(v),
              icon: AppIcons.savings,
              color: AppColors.primaryDark,
              background: AppColors.primarySurface,
            ),
          ],
        ),
        SizedBox(height: gap),
        AppTwoColumn(
          primary: AppSectionCard(
            title: 'Sales trend',
            subtitle: 'Last $days days',
            icon: AppIcons.trendingUp,
            child: data.salesSeries.isEmpty
                ? const _NoData()
                : AppAreaChart(
                    labels: [for (final p in data.salesSeries) p.label],
                    values: [for (final p in data.salesSeries) p.amount],
                    valueFormatter: AppFormatters.compactPrice,
                  ),
          ),
          secondary: AppSectionCard(
            title: 'Payment methods',
            subtitle: 'Last $days days',
            icon: AppIcons.wallet,
            tone: AppTone.sky,
            child: paymentData.isEmpty
                ? const _NoData()
                : AppDonutChart(
                    data: paymentData,
                    centerValue: AppFormatters.compactPrice(data.rangeSales),
                    centerLabel: 'revenue',
                    size: 170,
                    valueFormatter: AppFormatters.price,
                  ),
          ),
        ),
        SizedBox(height: gap),
        AppSectionCard(
          title: 'Purchases per day',
          subtitle: 'Last $days days',
          icon: AppIcons.receipt,
          tone: AppTone.sky,
          child: data.salesSeries.isEmpty
              ? const _NoData()
              : AppBarChart(
                  height: 200,
                  data: [
                    for (final p in data.salesSeries)
                      ChartDatum(
                        label: p.label,
                        value: p.orders,
                        color: AppColors.info,
                      ),
                  ],
                ),
        ),
        SizedBox(height: gap),
        AppTwoColumn(
          primaryFlex: 1,
          secondaryFlex: 1,
          primary: AppSectionCard(
            title: 'Top sellers',
            subtitle: 'By revenue',
            icon: AppIcons.trophy,
            tone: AppTone.amber,
            child: data.topProducts.isEmpty
                ? const _NoData()
                : AppRankedBars(
                    data: [
                      for (final p in data.topProducts)
                        RankedBarDatum(
                          label: p.name,
                          value: p.revenue,
                          valueLabel: AppFormatters.price(p.revenue.round()),
                          caption:
                              '${AppFormatters.quantity(p.quantity)} units sold',
                        ),
                    ],
                  ),
          ),
          secondary: AppSectionCard(
            title: 'Best customers',
            subtitle: 'By amount spent',
            icon: AppIcons.star,
            tone: AppTone.violet,
            child: data.topCustomers.isEmpty
                ? const _NoData()
                : AppRankedBars(
                    color: AppColors.info,
                    data: [
                      for (final c in data.topCustomers)
                        RankedBarDatum(
                          label: c.name,
                          value: c.totalSpent,
                          valueLabel: AppFormatters.price(c.totalSpent.round()),
                          caption: '${c.ordersCount} purchases',
                        ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}

class _NoData extends StatelessWidget {
  const _NoData();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      child: Center(
        child: Text('No sales in this period.', style: AppFonts.note),
      ),
    );
  }
}
