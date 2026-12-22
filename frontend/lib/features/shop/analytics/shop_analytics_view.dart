import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/charts/app_charts.dart';
import '../../../core/widgets/layouts/app_layout_widgets.dart';
import '../../../core/widgets/loaders/app_loading.dart';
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

    return AppRefreshIndicator(
      onRefresh: _refresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: AppContentContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppPageHeader(
                title: 'Sales Analytics',
                subtitle: 'Revenue, purchases and customer trends computed from your real order records.',
                trailing: _RangeSelector(
                  selected: _days,
                  onChanged: (days) => setState(() => _days = days),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              analytics.when(
                loading: () =>
                    const AppLoading(label: 'Crunching your numbers...'),
                error: (error, _) => AppError(
                  message: AppException.describe(error),
                  onRetry: () => ref.invalidate(shopAnalyticsProvider(_days)),
                ),
                data: (data) => _AnalyticsBody(data: data, days: _days),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RangeSelector extends StatelessWidget {
  const _RangeSelector({required this.selected, required this.onChanged});

  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.xs,
      children: [
        for (final days in _rangeOptions)
          ChoiceChip(
            label: Text('Last $days days'),
            selected: selected == days,
            selectedColor: AppColors.primarySurface,
            onSelected: (_) => onChanged(days),
          ),
      ],
    );
  }
}

class _AnalyticsBody extends StatelessWidget {
  const _AnalyticsBody({required this.data, required this.days});

  final ShopAnalyticsModel data;
  final int days;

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
              label: 'Revenue • last $days days',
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
              label: 'Purchases • last $days days',
              value: data.rangeOrders.toDouble(),
              format: (v) => v.round().toString(),
              icon: Icons.receipt_long_rounded,
              color: AppColors.info,
              background: AppColors.infoSurface,
              badge: '${data.totalOrders} all time',
            ),
            ShopKpiCard(
              label: 'Average order value',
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
              label: 'All-time sales',
              value: data.totalSales,
              format: (v) => AppFormatters.compactPrice(v),
              icon: Icons.savings_rounded,
              color: AppColors.primaryDark,
              background: AppColors.primarySurface,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        ShopTwoColumn(
          primary: ShopSectionCard(
            title: 'Sales trend',
            subtitle:
                'Daily revenue, last $days days. Hover or tap for details.',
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
            subtitle: 'Share of revenue by how customers paid',
            child: paymentData.isEmpty
                ? const _NoData()
                : AppDonutChart(
                    data: paymentData,
                    centerValue: AppFormatters.compactPrice(data.rangeSales),
                    centerLabel: 'revenue',
                    size: 170,
                  ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ShopSectionCard(
          title: 'Purchases per day',
          subtitle: 'Number of orders placed each day',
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
        const SizedBox(height: AppSpacing.md),
        ShopTwoColumn(
          primaryFlex: 1,
          secondaryFlex: 1,
          primary: ShopSectionCard(
            title: 'Top selling products',
            subtitle: 'By revenue, last $days days',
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
            subtitle: 'Highest spenders, last $days days',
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
        child: Text(
          'No sales recorded in this period yet.',
          style: AppFonts.note,
        ),
      ),
    );
  }
}
