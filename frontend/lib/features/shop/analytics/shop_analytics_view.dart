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
import '../widgets/shop_insight_widgets.dart';
import '../../../core/errors/app_exception.dart';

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
      icon: Icons.refresh_rounded,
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
        ShopKpiGrid(
          cards: [
            ShopKpiCard(
              label: 'Revenue',
              value: data.rangeSales,
              format: (v) => AppFormatters.compactPrice(v),
              icon: Icons.account_balance_wallet_rounded,
              color: AppColors.primary,
              background: AppColors.primarySurface,
              badge: changeBadge(change),
              badgePositive: change == null ? null : change >= 0,
            ),
            ShopKpiCard(
              label: "Today's sales",
              value: data.todaySales,
              format: (v) => AppFormatters.compactPrice(v),
              icon: Icons.today_rounded,
              color: AppColors.success,
              background: AppColors.successSurface,
              badge: todayChange == null
                  ? '${data.todayOrders} orders'
                  : '${AppFormatters.percentChange(todayChange)} vs yday',
              badgePositive: todayChange == null ? null : todayChange >= 0,
            ),
            ShopKpiCard(
              label: 'Purchases',
              value: data.rangeOrders.toDouble(),
              format: (v) => v.round().toString(),
              icon: Icons.receipt_long_rounded,
              color: AppColors.info,
              background: AppColors.infoSurface,
              badge: '${data.totalOrders} all time',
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
              label: 'New customers',
              value: data.newCustomers.toDouble(),
              format: (v) => v.round().toString(),
              icon: Icons.person_add_alt_1_rounded,
              color: AppColors.accent,
              background: AppColors.accentSurface,
              badge: '${data.totalCustomers} total',
            ),
            ShopKpiCard(
              label: 'Total sales',
              value: data.totalSales,
              format: (v) => AppFormatters.compactPrice(v),
              icon: Icons.savings_rounded,
              color: AppColors.primaryDark,
              background: AppColors.primarySurface,
            ),
          ],
        ),
        SizedBox(height: gap),
        ShopTwoColumn(
          primary: ShopSectionCard(
            title: 'Sales trend',
            subtitle: 'Last $days days',
            child: data.salesSeries.isEmpty
                ? const _NoData()
                : AppAreaChart(
                    labels: [for (final p in data.salesSeries) p.label],
                    values: [for (final p in data.salesSeries) p.amount],
                    valueFormatter: AppFormatters.compactPrice,
                  ),
          ),
          secondary: ShopSectionCard(
            title: 'Payment methods',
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
        ShopSectionCard(
          title: 'Purchases per day',
          subtitle: 'Last $days days',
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
        ShopTwoColumn(
          primaryFlex: 1,
          secondaryFlex: 1,
          primary: ShopSectionCard(
            title: 'Top sellers',
            subtitle: 'By revenue',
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
          secondary: ShopSectionCard(
            title: 'Best customers',
            subtitle: 'By amount spent',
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
