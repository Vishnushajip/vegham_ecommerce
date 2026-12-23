import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/responsive/app_breakpoints.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_fonts.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/charts/app_charts.dart';
import '../../../../core/widgets/dropdowns/app_dropdown.dart';
import '../../../../core/widgets/icons/app_icon.dart';
import '../../../../core/widgets/inputs/app_segmented_control.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../../../core/widgets/layouts/app_insight_widgets.dart';
import '../../../../core/widgets/layouts/app_layout_widgets.dart';
import '../../../../core/widgets/layouts/app_profile_menu.dart';
import '../../../../core/widgets/loaders/app_loading.dart';
import '../../../../core/widgets/motion/app_fade_in.dart';
import '../../../../core/widgets/states/app_states.dart';
import '../../shops/widgets/shop_status_badges.dart';
import '../repositories/platform_analytics_repository.dart';
import '../viewmodels/admin_analytics_viewmodel.dart';

const List<int> _rangeOptions = [7, 30, 90];
const int _leaderboardPreview = 10;

enum _ShopSort { totalSales, rangeSales, customers }

enum _Presence { all, online, offline }

class AdminAnalyticsView extends ConsumerStatefulWidget {
  const AdminAnalyticsView({super.key});

  @override
  ConsumerState<AdminAnalyticsView> createState() => _AdminAnalyticsViewState();
}

class _AdminAnalyticsViewState extends ConsumerState<AdminAnalyticsView> {
  final _scrollController = ScrollController();
  int _days = 30;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.maxScrollExtent <= 0) return;
    if (position.pixels >=
        position.maxScrollExtent * AppConfig.paginationPrefetchThreshold) {
      ref.read(platformCustomersProvider.notifier).loadMore();
    }
  }

  Future<void> _refresh() async {
    ref.invalidate(platformAnalyticsProvider(_days));
    final customers = ref.read(platformCustomersProvider.notifier).refresh();
    try {
      await ref.read(platformAnalyticsProvider(_days).future);
    } catch (_) {}
    await customers;
  }

  void _openShop(String shopId) {
    if (shopId.isEmpty) return;
    context.go('/admin/shops/$shopId');
  }

  @override
  Widget build(BuildContext context) {
    final analytics = ref.watch(platformAnalyticsProvider(_days));
    final isMobile = AppBreakpoints.isMobile(context);
    final gap = isMobile ? AppSpacing.sm : AppSpacing.md;
    final shops = analytics.valueOrNull?.shops ?? const <PlatformShopSales>[];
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
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        child: AppContentContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppPageHeader(
                title: 'Analytics',
                subtitle: 'Sales and customers across every shop',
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
                      count: 3,
                      height: 150,
                      minItemWidth: 300,
                    ),
                    SizedBox(height: gap),
                    const AppSkeletonCards(
                      count: 6,
                      height: 120,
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
                  onRetry: () =>
                      ref.invalidate(platformAnalyticsProvider(_days)),
                ),
                data: (data) => AppFadeIn(
                  child: _PlatformOverview(
                    data: data,
                    days: _days,
                    gap: gap,
                    onOpenShop: _openShop,
                  ),
                ),
              ),
              SizedBox(height: gap),
              _CustomersByBusiness(shops: shops, onOpenShop: _openShop),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlatformOverview extends StatelessWidget {
  const _PlatformOverview({
    required this.data,
    required this.days,
    required this.gap,
    required this.onOpenShop,
  });

  final PlatformAnalyticsModel data;
  final int days;
  final double gap;
  final ValueChanged<String> onOpenShop;

  @override
  Widget build(BuildContext context) {
    final change = data.rangeChangePercent;
    final sellingShops = data.shops.where((shop) => shop.rangeSales > 0).length;
    final topSales = data.topShopBySales;
    final topCustomers = data.topShopByCustomers;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppResponsiveGrid(
          minItemWidth: 300,
          maxColumns: 3,
          spacing: gap,
          equalHeightRows: true,
          children: [
            _TotalSalesHero(data: data, days: days),
            _LeaderCard(
              title: 'Highest sales',
              icon: AppIcons.trophy,
              gradient: AppColors.amberGradient,
              shopName: topSales?.shopName,
              valueLabel: topSales == null
                  ? ''
                  : '${AppFormatters.price(topSales.value.round())} all-time sales',
              emptyMessage: 'No sales yet',
              onTap: topSales == null
                  ? null
                  : () => onOpenShop(topSales.shopId),
            ),
            _LeaderCard(
              title: 'Most customers',
              icon: AppIcons.crown,
              gradient: AppColors.skyGradient,
              shopName: topCustomers?.shopName,
              valueLabel: topCustomers == null
                  ? ''
                  : '${AppFormatters.count(topCustomers.value)} customers',
              emptyMessage: 'No customers yet',
              onTap: topCustomers == null
                  ? null
                  : () => onOpenShop(topCustomers.shopId),
            ),
          ],
        ),
        SizedBox(height: gap),
        AppKpiGrid(
          cards: [
            AppKpiCard(
              label: 'Sales · last $days days',
              value: data.rangeSales,
              format: AppFormatters.compactPrice,
              icon: AppIcons.wallet,
              color: AppColors.primary,
              background: AppColors.primarySurface,
              badge: changeBadge(change),
              badgePositive: change == null ? null : change >= 0,
            ),
            AppKpiCard(
              label: 'Purchases',
              value: data.rangeOrders.toDouble(),
              format: AppFormatters.count,
              icon: AppIcons.receipt,
              color: AppColors.info,
              background: AppColors.infoSurface,
              badge: '${AppFormatters.count(data.totalOrders)} all time',
            ),
            AppKpiCard(
              label: 'Avg. order value',
              value: data.averageOrderValue,
              format: (v) => AppFormatters.price(v.round()),
              icon: AppIcons.basket,
              color: AppColors.warning,
              background: AppColors.warningSurface,
              badge: 'Last $days days',
            ),
            AppKpiCard(
              label: 'Customers',
              value: data.totalCustomers.toDouble(),
              format: AppFormatters.count,
              icon: AppIcons.customers,
              color: AppColors.violet,
              background: AppColors.violetSurface,
              badge: '+${AppFormatters.count(data.newCustomers)} new',
            ),
            AppKpiCard(
              label: 'Active shops',
              value: data.activeShops.toDouble(),
              format: AppFormatters.count,
              icon: AppIcons.shop,
              color: AppColors.success,
              background: AppColors.successSurface,
              badge: 'of ${AppFormatters.count(data.totalShops)} shops',
            ),
            AppKpiCard(
              label: 'Shops with sales',
              value: sellingShops.toDouble(),
              format: AppFormatters.count,
              icon: AppIcons.trendingUp,
              color: AppColors.teal,
              background: AppColors.tealSurface,
              badge: 'Last $days days',
            ),
          ],
        ),
        SizedBox(height: gap),
        AppTwoColumn(
          primary: AppSectionCard(
            title: 'Sales trend',
            subtitle: 'All shops · last $days days',
            icon: AppIcons.trendingUp,
            child: data.rangeSales <= 0 || data.salesSeries.isEmpty
                ? AppNoDataMessage(message: 'No sales in the last $days days.')
                : AppAreaChart(
                    labels: [for (final point in data.salesSeries) point.label],
                    values: [
                      for (final point in data.salesSeries) point.amount,
                    ],
                    valueFormatter: AppFormatters.compactPrice,
                  ),
          ),
          secondary: AppSectionCard(
            title: 'Sales share',
            subtitle: 'Top shops · last $days days',
            icon: AppIcons.statistics,
            tone: AppTone.sky,
            child: data.rangeSales <= 0
                ? AppNoDataMessage(message: 'No sales in the last $days days.')
                : AppDonutChart(
                    data: _shareData(data.shops),
                    centerValue: AppFormatters.compactPrice(data.rangeSales),
                    centerLabel: 'sales',
                    size: 170,
                    valueFormatter: AppFormatters.compactPrice,
                  ),
          ),
        ),
        SizedBox(height: gap),
        _ShopLeaderboard(shops: data.shops, days: days, onOpenShop: onOpenShop),
      ],
    );
  }

  static const List<Color> _shareColors = [
    AppColors.primary,
    AppColors.sky,
    AppColors.amber,
    AppColors.violet,
  ];

  List<ChartDatum> _shareData(List<PlatformShopSales> shops) {
    final selling = shops.where((shop) => shop.rangeSales > 0).toList()
      ..sort((a, b) => b.rangeSales.compareTo(a.rangeSales));
    final top = selling.take(_shareColors.length).toList();
    final others = selling
        .skip(_shareColors.length)
        .fold<double>(0, (sum, shop) => sum + shop.rangeSales);
    return [
      for (var i = 0; i < top.length; i++)
        ChartDatum(
          label: top[i].shopName,
          value: top[i].rangeSales.round(),
          color: _shareColors[i],
        ),
      if (others > 0)
        ChartDatum(
          label: 'Other shops',
          value: others.round(),
          color: AppColors.textMuted,
        ),
    ];
  }
}

class _TotalSalesHero extends StatelessWidget {
  const _TotalSalesHero({required this.data, required this.days});

  final PlatformAnalyticsModel data;
  final int days;

  @override
  Widget build(BuildContext context) {
    final change = data.rangeChangePercent;
    final trendLabel = change != null
        ? '${AppFormatters.percentChange(change)} vs previous $days days'
        : data.rangeSales > 0
        ? 'New sales this period'
        : 'No sales in the last $days days';
    final trendIcon = change == null
        ? null
        : (change >= 0 ? AppIcons.sortUp : AppIcons.sortDown);

    return AppGradientPanel(
      gradient: AppColors.heroGradient,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const AppGlassBubble(icon: AppIcons.sales),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Total sales · all shops',
                  maxLines: 2,
                  style: AppFonts.note.copyWith(
                    color: AppColors.onDarkMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              AppFormatters.price(data.totalSales.round()),
              style: AppFonts.display.copyWith(
                color: AppColors.textOnPrimary,
                fontSize: 32,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AppGlassPill(label: trendLabel, icon: trendIcon),
              if (data.generatedAt != null)
                Text(
                  'Updated ${AppFormatters.time(data.generatedAt)}',
                  style: AppFonts.hint.copyWith(color: AppColors.onDarkMuted),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LeaderCard extends StatelessWidget {
  const _LeaderCard({
    required this.title,
    required this.icon,
    required this.gradient,
    required this.shopName,
    required this.valueLabel,
    required this.emptyMessage,
    this.onTap,
  });

  final String title;
  final AppIconData icon;
  final Gradient gradient;
  final String? shopName;
  final String valueLabel;
  final String emptyMessage;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AppGradientPanel(
      gradient: gradient,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppGlassBubble(icon: icon),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  title,
                  style: AppFonts.note.copyWith(
                    color: AppColors.textOnPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (onTap != null)
                const AppIcon(
                  AppIcons.chevronRight,
                  size: 18,
                  color: AppColors.textOnPrimary,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            shopName ?? emptyMessage,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.heading.copyWith(
              color: AppColors.textOnPrimary,
              fontSize: 22,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          AppGlassPill(
            label: shopName == null
                ? 'Appears once shops record data'
                : valueLabel,
          ),
        ],
      ),
    );
  }
}

class _ShopLeaderboard extends StatefulWidget {
  const _ShopLeaderboard({
    required this.shops,
    required this.days,
    required this.onOpenShop,
  });

  final List<PlatformShopSales> shops;
  final int days;
  final ValueChanged<String> onOpenShop;

  @override
  State<_ShopLeaderboard> createState() => _ShopLeaderboardState();
}

class _ShopLeaderboardState extends State<_ShopLeaderboard> {
  String _query = '';
  _ShopSort _sort = _ShopSort.totalSales;
  bool _showAll = false;

  double _metric(PlatformShopSales shop) => switch (_sort) {
    _ShopSort.totalSales => shop.totalSales,
    _ShopSort.rangeSales => shop.rangeSales,
    _ShopSort.customers => shop.customers.toDouble(),
  };

  String _metricLabel(PlatformShopSales shop) => switch (_sort) {
    _ShopSort.totalSales => AppFormatters.price(shop.totalSales.round()),
    _ShopSort.rangeSales => AppFormatters.price(shop.rangeSales.round()),
    _ShopSort.customers => '${AppFormatters.count(shop.customers)} customers',
  };

  @override
  Widget build(BuildContext context) {
    final isMobile = AppBreakpoints.isMobile(context);
    final ranked = [...widget.shops]
      ..sort((a, b) {
        final diff = _metric(b).compareTo(_metric(a));
        return diff != 0
            ? diff
            : a.shopName.toLowerCase().compareTo(b.shopName.toLowerCase());
      });
    final ranks = {
      for (var i = 0; i < ranked.length; i++) ranked[i].shopId: i + 1,
    };
    final query = _query.toLowerCase();
    final matches = query.isEmpty
        ? ranked
        : ranked
              .where(
                (shop) =>
                    shop.shopName.toLowerCase().contains(query) ||
                    shop.ownerName.toLowerCase().contains(query) ||
                    shop.deliveryZone.toLowerCase().contains(query),
              )
              .toList();
    final limited = query.isEmpty && !_showAll
        ? matches.take(_leaderboardPreview).toList()
        : matches;
    final topValue = ranked.isEmpty ? 0.0 : _metric(ranked.first);

    final search = AppSearchField(
      hint: 'Search shops, owners or zones',
      onChanged: (value) => setState(() => _query = value),
      maxWidth: 340,
    );
    final sort = AppSegmentedControl<_ShopSort>(
      segments: [
        const AppSegment(_ShopSort.totalSales, 'Total sales'),
        AppSegment(_ShopSort.rangeSales, 'Last ${widget.days} days'),
        const AppSegment(_ShopSort.customers, 'Customers'),
      ],
      selected: _sort,
      onChanged: (value) => setState(() => _sort = value),
      expand: isMobile,
    );

    return AppSectionCard(
      title: 'Sales by shop',
      subtitle:
          '${AppFormatters.count(widget.shops.length)} shops · tap a shop to see its details',
      icon: AppIcons.sales,
      tone: AppTone.amber,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isMobile) ...[
            search,
            const SizedBox(height: AppSpacing.sm),
            sort,
          ] else
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(width: 340, child: search),
                sort,
              ],
            ),
          const SizedBox(height: AppSpacing.md),
          if (widget.shops.isEmpty)
            const AppNoDataMessage(message: 'No shops registered yet.')
          else if (matches.isEmpty)
            AppNoDataMessage(message: 'No shops match "$_query".')
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 760;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (wide) _LeaderboardHeader(days: widget.days),
                    for (var i = 0; i < limited.length; i++) ...[
                      if (i > 0 || wide) const Divider(height: 1),
                      _ShopLeaderRow(
                        shop: limited[i],
                        rank: ranks[limited[i].shopId] ?? i + 1,
                        wide: wide,
                        showPhoto: constraints.maxWidth >= 360,
                        share: topValue <= 0
                            ? 0
                            : (_metric(limited[i]) / topValue).clamp(0, 1),
                        metricLabel: _metricLabel(limited[i]),
                        onTap: () => widget.onOpenShop(limited[i].shopId),
                      ),
                    ],
                  ],
                );
              },
            ),
          if (query.isEmpty && matches.length > _leaderboardPreview) ...[
            const SizedBox(height: AppSpacing.sm),
            Center(
              child: AppButton(
                label: _showAll
                    ? 'Show top $_leaderboardPreview'
                    : 'Show all ${AppFormatters.count(matches.length)} shops',
                variant: AppButtonVariant.ghost,
                icon: _showAll ? AppIcons.chevronUp : AppIcons.chevronDown,
                onPressed: () => setState(() => _showAll = !_showAll),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LeaderboardHeader extends StatelessWidget {
  const _LeaderboardHeader({required this.days});

  final int days;

  @override
  Widget build(BuildContext context) {
    final style = AppFonts.hint.copyWith(
      fontWeight: FontWeight.w600,
      color: AppColors.textSecondary,
    );
    Widget numeric(String label, int flex) => Expanded(
      flex: flex,
      child: Text(label, textAlign: TextAlign.right, style: style),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.xs,
      ),
      child: Row(
        children: [
          const SizedBox(width: 30 + AppSpacing.sm + 40 + AppSpacing.sm),
          Expanded(flex: 5, child: Text('Shop', style: style)),
          Expanded(flex: 3, child: Text('Status', style: style)),
          numeric('Total sales', 3),
          numeric('Last $days days', 3),
          numeric('Purchases', 2),
          numeric('Customers', 2),
          const SizedBox(width: 30),
        ],
      ),
    );
  }
}

class _ShopLeaderRow extends StatelessWidget {
  const _ShopLeaderRow({
    required this.shop,
    required this.rank,
    required this.wide,
    required this.showPhoto,
    required this.share,
    required this.metricLabel,
    required this.onTap,
  });

  final PlatformShopSales shop;
  final int rank;
  final bool wide;
  final bool showPhoto;
  final double share;
  final String metricLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final subtitle = [
      shop.ownerName,
      shop.deliveryZone,
    ].where((part) => part.isNotEmpty).join(' · ');
    final identity = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          shop.shopName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppFonts.label,
        ),
        if (subtitle.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.hint,
          ),
        ],
        const SizedBox(height: 6),
        _ShareBar(value: share),
      ],
    );

    Widget numeric(String value, int flex, {bool strong = false}) => Expanded(
      flex: flex,
      child: Text(
        value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.right,
        style: strong ? AppFonts.label : AppFonts.note,
      ),
    );

    final leading = [
      _RankBadge(rank: rank),
      const SizedBox(width: AppSpacing.sm),
      if (showPhoto) ...[
        AppCachedImage(
          storagePath: shop.photographPath,
          width: 40,
          height: 40,
          borderRadius: AppRadius.smAll,
        ),
        const SizedBox(width: AppSpacing.sm),
      ],
    ];

    final row = wide
        ? Row(
            children: [
              ...leading,
              Expanded(flex: 5, child: identity),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                flex: 3,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: ShopStatusBadges(
                    status: ShopApprovalStatus.fromValue(shop.approvalStatus),
                    isActive: shop.isActive,
                  ),
                ),
              ),
              numeric(
                AppFormatters.price(shop.totalSales.round()),
                3,
                strong: true,
              ),
              numeric(AppFormatters.price(shop.rangeSales.round()), 3),
              numeric(AppFormatters.count(shop.totalOrders), 2),
              numeric(AppFormatters.count(shop.customers), 2),
              const SizedBox(
                width: 30,
                child: AppIcon(
                  AppIcons.chevronRight,
                  size: 18,
                  color: AppColors.icon,
                ),
              ),
            ],
          )
        : Row(
            children: [
              ...leading,
              Expanded(flex: 3, child: identity),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      metricLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.label,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${AppFormatters.count(shop.totalOrders)} purchases',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.hint,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const AppIcon(
                AppIcons.chevronRight,
                size: 18,
                color: AppColors.icon,
              ),
            ],
          );

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.mdAll,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs,
            vertical: AppSpacing.sm,
          ),
          child: row,
        ),
      ),
    );
  }
}

class _RankBadge extends StatelessWidget {
  const _RankBadge({required this.rank});

  final int rank;

  @override
  Widget build(BuildContext context) {
    final podium = rank <= 3;
    return Container(
      width: 30,
      height: 30,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: podium ? AppColors.amberGradient : null,
        color: podium ? null : AppColors.surfaceMuted,
        shape: BoxShape.circle,
      ),
      child: Text(
        '$rank',
        style: AppFonts.label.copyWith(
          fontSize: 13,
          color: podium ? AppColors.textOnPrimary : AppColors.textSecondary,
        ),
      ),
    );
  }
}

class _ShareBar extends StatelessWidget {
  const _ShareBar({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 180),
      child: ClipRRect(
        borderRadius: AppRadius.pillAll,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: value),
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 600),
          curve: Curves.easeOutCubic,
          builder: (context, fraction, _) => LinearProgressIndicator(
            value: fraction,
            minHeight: 5,
            backgroundColor: AppColors.surfaceMuted,
            valueColor: const AlwaysStoppedAnimation(AppColors.primaryLight),
          ),
        ),
      ),
    );
  }
}

class _CustomersByBusiness extends ConsumerWidget {
  const _CustomersByBusiness({required this.shops, required this.onOpenShop});

  final List<PlatformShopSales> shops;
  final ValueChanged<String> onOpenShop;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(platformCustomersProvider);
    final notifier = ref.read(platformCustomersProvider.notifier);
    final isMobile = AppBreakpoints.isMobile(context);
    final selectedShop = shops
        .where((shop) => shop.shopId == state.shopId)
        .map((shop) => shop.shopName)
        .firstOrNull;
    final presence = switch (state.isOnline) {
      null => _Presence.all,
      true => _Presence.online,
      false => _Presence.offline,
    };

    final search = AppSearchField(
      hint: 'Search name, phone, email or shop',
      initialValue: state.search,
      onChanged: notifier.setSearch,
      maxWidth: 340,
    );
    final shopFilter = AppDropdown<String>(
      items: [
        for (final shop in shops)
          AppDropdownItem(
            value: shop.shopId,
            label: shop.shopName,
            subtitle: shop.ownerName.isEmpty ? null : shop.ownerName,
          ),
      ],
      value: state.shopId,
      onChanged: notifier.setShop,
      hint: 'All shops',
      searchable: true,
      allowClear: true,
      maxWidth: 280,
    );
    final presenceControl = AppSegmentedControl<_Presence>(
      segments: const [
        AppSegment(_Presence.all, 'All'),
        AppSegment(_Presence.online, 'Online'),
        AppSegment(_Presence.offline, 'Offline'),
      ],
      selected: presence,
      onChanged: (value) => notifier.setOnline(switch (value) {
        _Presence.all => null,
        _Presence.online => true,
        _Presence.offline => false,
      }),
      expand: isMobile,
    );

    final Widget content;
    if (state.isLoading) {
      content = const AppSkeletonCards(count: 4, height: 64, minItemWidth: 900);
    } else if (state.errorMessage != null) {
      content = AppError(
        message: state.errorMessage!,
        onRetry: notifier.refresh,
      );
    } else if (state.items.isEmpty) {
      content = AppEmpty(
        title: 'No customers found',
        message: state.activeFilterCount > 0
            ? 'No customers match these filters.'
            : 'Customers appear here once shops start adding them.',
        icon: AppIcons.customers,
      );
    } else {
      content = AppFadeIn(
        child: _CustomerList(items: state.items, onOpenShop: onOpenShop),
      );
    }

    return AppSectionCard(
      title: 'Customers by business',
      subtitle: selectedShop == null
          ? 'Customers across every shop'
          : 'Customers of $selectedShop',
      icon: AppIcons.customers,
      tone: AppTone.violet,
      action: state.activeFilterCount > 0
          ? TextButton(
              onPressed: notifier.clearFilters,
              child: const Text('Clear filters'),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isMobile) ...[
            search,
            const SizedBox(height: AppSpacing.sm),
            shopFilter,
            const SizedBox(height: AppSpacing.sm),
            presenceControl,
          ] else
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(width: 340, child: search),
                SizedBox(width: 280, child: shopFilter),
                presenceControl,
              ],
            ),
          const SizedBox(height: AppSpacing.md),
          content,
          if (state.isLoadingMore || state.loadMoreError)
            AppPaginationLoader(
              hasError: state.loadMoreError,
              onRetry: notifier.loadMore,
            )
          else if (state.hasMore && !state.isLoading) ...[
            const SizedBox(height: AppSpacing.sm),
            Center(
              child: AppButton(
                label: 'Load more customers',
                variant: AppButtonVariant.ghost,
                icon: AppIcons.chevronDown,
                onPressed: notifier.loadMore,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CustomerList extends StatelessWidget {
  const _CustomerList({required this.items, required this.onOpenShop});

  final List<PlatformCustomer> items;
  final ValueChanged<String> onOpenShop;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 820;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (wide) const _CustomerHeader(),
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0 || wide) const Divider(height: 1),
              _CustomerRow(item: items[i], wide: wide, onOpenShop: onOpenShop),
            ],
          ],
        );
      },
    );
  }
}

class _CustomerHeader extends StatelessWidget {
  const _CustomerHeader();

  @override
  Widget build(BuildContext context) {
    final style = AppFonts.hint.copyWith(
      fontWeight: FontWeight.w600,
      color: AppColors.textSecondary,
    );
    Widget numeric(String label, int flex) => Expanded(
      flex: flex,
      child: Text(label, textAlign: TextAlign.right, style: style),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.xs,
      ),
      child: Row(
        children: [
          Expanded(flex: 4, child: Text('Customer', style: style)),
          Expanded(flex: 3, child: Text('Shop', style: style)),
          numeric('Purchases', 2),
          numeric('Spent', 2),
          numeric('Points', 2),
          numeric('Last active', 2),
          SizedBox(
            width: 96,
            child: Text('Status', textAlign: TextAlign.right, style: style),
          ),
        ],
      ),
    );
  }
}

class _CustomerRow extends StatelessWidget {
  const _CustomerRow({
    required this.item,
    required this.wide,
    required this.onOpenShop,
  });

  final PlatformCustomer item;
  final bool wide;
  final ValueChanged<String> onOpenShop;

  @override
  Widget build(BuildContext context) {
    final customer = item.customer;
    final contact = customer.phone.isNotEmpty
        ? customer.phone
        : customer.email.isNotEmpty
        ? customer.email
        : customer.username.isNotEmpty
        ? '@${customer.username}'
        : '';
    final status = AppStatusBadge(
      label: customer.isOnline ? 'Online' : 'Offline',
      tone: customer.isOnline ? AppBadgeTone.success : AppBadgeTone.neutral,
    );
    final shopLink = _ShopLink(
      name: item.shopName,
      onTap: customer.shopId.isEmpty ? null : () => onOpenShop(customer.shopId),
    );
    final identity = Row(
      children: [
        AppAvatar(initials: AppFormatters.initials(customer.name), size: 36),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                customer.name.isEmpty ? 'Unnamed customer' : customer.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppFonts.label,
              ),
              if (contact.isNotEmpty)
                Text(
                  contact,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.hint,
                ),
            ],
          ),
        ),
      ],
    );

    if (!wide) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: identity),
                const SizedBox(width: AppSpacing.xs),
                status,
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Padding(
              padding: const EdgeInsets.only(left: 36 + AppSpacing.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  shopLink,
                  const SizedBox(height: 2),
                  Text(
                    '${AppFormatters.count(customer.ordersCount)} purchases · '
                    '${AppFormatters.price(customer.totalSpent.round())} spent · '
                    '${AppFormatters.relative(customer.lastActive)}',
                    style: AppFonts.hint,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    Widget numeric(String value, int flex, {bool strong = false}) => Expanded(
      flex: flex,
      child: Text(
        value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.right,
        style: strong ? AppFonts.label : AppFonts.note,
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(flex: 4, child: identity),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            flex: 3,
            child: Align(alignment: Alignment.centerLeft, child: shopLink),
          ),
          numeric(AppFormatters.count(customer.ordersCount), 2),
          numeric(
            AppFormatters.price(customer.totalSpent.round()),
            2,
            strong: true,
          ),
          numeric(AppFormatters.count(customer.loyaltyPoints), 2),
          numeric(AppFormatters.relative(customer.lastActive), 2),
          SizedBox(
            width: 96,
            child: Align(alignment: Alignment.centerRight, child: status),
          ),
        ],
      ),
    );
  }
}

class _ShopLink extends StatelessWidget {
  const _ShopLink({required this.name, this.onTap});

  final String name;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.smAll,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppIcon(AppIcons.shop, size: 16),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppFonts.note.copyWith(
                  color: onTap == null
                      ? AppColors.textSecondary
                      : AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
