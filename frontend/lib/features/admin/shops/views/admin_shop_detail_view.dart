import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/responsive/app_breakpoints.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_fonts.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/charts/app_charts.dart';
import '../../../../core/widgets/dialogs/app_dialogs.dart';
import '../../../../core/widgets/icons/app_icon.dart';
import '../../../../core/widgets/inputs/app_segmented_control.dart';
import '../../../../core/widgets/layouts/app_insight_widgets.dart';
import '../../../../core/widgets/layouts/app_layout_widgets.dart';
import '../../../../core/widgets/layouts/app_profile_menu.dart';
import '../../../../core/widgets/loaders/app_loading.dart';
import '../../../../core/widgets/motion/app_fade_in.dart';
import '../../../../core/widgets/states/app_states.dart';
import '../../../../services/session/session_service.dart';
import '../../../auth/viewmodels/auth_viewmodel.dart';
import '../../../shared/models/domain_models.dart';
import '../../../shared/repositories/category_repository.dart';
import '../../../shared/widgets/shop_form_dialog.dart';
import '../../../shop/orders/widgets/order_widgets.dart';
import '../viewmodels/admin_shop_detail_viewmodel.dart';
import '../viewmodels/admin_shops_viewmodel.dart';
import '../widgets/shop_status_badges.dart';
import 'delete_shop_dialog.dart';
import 'reject_reason_dialog.dart';
import 'shop_owner_login_dialog.dart';

const List<int> _rangeOptions = [7, 30, 90];

class AdminShopDetailView extends ConsumerStatefulWidget {
  const AdminShopDetailView({
    super.key,
    required this.shopId,
    this.initialShop,
  });

  final String shopId;
  final ShopModel? initialShop;

  @override
  ConsumerState<AdminShopDetailView> createState() =>
      _AdminShopDetailViewState();
}

class _AdminShopDetailViewState extends ConsumerState<AdminShopDetailView> {
  int _days = 30;
  bool _openingAccount = false;

  AdminShopDetailNotifier get _notifier =>
      ref.read(adminShopDetailProvider(widget.shopId).notifier);

  ShopAnalyticsKey get _analyticsKey => (shopId: widget.shopId, days: _days);

  Future<void> _refresh() async {
    ref.invalidate(adminShopAnalyticsProvider(_analyticsKey));
    ref.invalidate(adminShopRecentOrdersProvider(widget.shopId));
    ref.invalidate(adminShopRecentCustomersProvider(widget.shopId));
    await _notifier.refresh();
  }

  void _showError(Object error) {
    if (!mounted) return;
    AppSnackbar.show(context, AppException.describe(error), isError: true);
  }

  void _showSuccess(String message) {
    if (!mounted) return;
    AppSnackbar.show(context, message, isSuccess: true);
  }

  Future<void> _run(Future<void> Function() action, String success) async {
    try {
      await action();
      _showSuccess(success);
    } catch (error) {
      _showError(error);
    }
  }

  Future<void> _approve(ShopModel shop) async {
    final confirmed = await AppConfirmationDialog.show(
      context: context,
      title: 'Approve shop',
      message: 'Approve "${shop.shopName}" and let the owner start selling?',
      confirmLabel: 'Approve',
      icon: AppIcons.approve,
    );
    if (!confirmed || !mounted) return;
    await _run(_notifier.approve, 'Shop approved.');
  }

  Future<void> _reject(ShopModel shop) async {
    final reason = await RejectReasonDialog.show(context, shop.shopName);
    if (reason == null || !mounted) return;
    await _run(() => _notifier.reject(reason), 'Shop rejected.');
  }

  Future<void> _toggleActive(ShopModel shop) async {
    final next = !shop.isActive;
    final confirmed = await AppConfirmationDialog.show(
      context: context,
      title: next ? 'Activate shop' : 'Deactivate shop',
      message: next
          ? 'Activate "${shop.shopName}" so the owner can manage products again?'
          : 'Deactivate "${shop.shopName}"? The owner will not be able to manage products until it is activated again.',
      confirmLabel: next ? 'Activate' : 'Deactivate',
      isDestructive: !next,
      icon: next ? AppIcons.activate : AppIcons.deactivate,
    );
    if (!confirmed || !mounted) return;
    await _run(
      () => _notifier.setActive(next),
      next ? 'Shop activated.' : 'Shop deactivated.',
    );
  }

  Future<void> _editDetails(ShopModel shop) async {
    final payload = await ShopFormDialog.show(context, existingShop: shop);
    if (payload == null || !mounted) return;
    await _run(() => _notifier.saveDetails(payload), 'Shop details updated.');
  }

  Future<void> _editOwnerLogin(ShopModel shop) async {
    final payload = await ShopOwnerLoginDialog.show(context, shop: shop);
    if (payload == null || !mounted) return;
    try {
      final result = await _notifier.updateOwner(payload);
      ref.invalidate(shopOwnerAccountProvider(widget.shopId));
      _showSuccess(
        result.passwordChanged
            ? 'Owner sign-in updated. The new password works right away.'
            : 'Owner sign-in updated.',
      );
    } catch (error) {
      _showError(error);
    }
  }

  Future<void> _openShopAccount(ShopModel shop) async {
    final confirmed = await AppConfirmationDialog.show(
      context: context,
      title: 'Open shop account',
      message:
          'You will see ${shop.shopName} exactly as its owner does, in '
          'read-only mode, for up to 30 minutes. The session is recorded in '
          'the audit log.',
      confirmLabel: 'Open account',
      icon: AppIcons.openAccount,
    );
    if (!confirmed || !mounted) return;
    setState(() => _openingAccount = true);
    final router = GoRouter.of(context);
    final error = await ref
        .read(authProvider.notifier)
        .enterViewSession(shop.id);
    if (error != null) {
      if (!mounted) return;
      setState(() => _openingAccount = false);
      AppSnackbar.show(context, error, isError: true);
      return;
    }
    router.go('/shop');
  }

  Future<void> _deleteShop(ShopModel shop) async {
    final request = await DeleteShopDialog.show(context, shop: shop);
    if (request == null || !mounted) return;
    final deletion = ref
        .read(adminShopsProvider.notifier)
        .deleteShop(
          shop,
          confirmName: request.confirmName,
          deleteOwnerAccount: request.deleteOwnerAccount,
        );
    GoRouter.of(context).go('/admin/shops');
    _notify('Deleting ${shop.shopName}…');
    try {
      final summary = await deletion;
      _notify(
        '${shop.shopName} was deleted with ${summary.products} products, '
        '${summary.customers} customers and ${summary.orders} purchases.',
        isSuccess: true,
      );
    } catch (error) {
      _notify(AppException.describe(error), isError: true);
    }
  }

  static void _notify(
    String message, {
    bool isSuccess = false,
    bool isError = false,
  }) {
    final messengerContext = rootNavigatorKey.currentContext;
    if (messengerContext == null || !messengerContext.mounted) return;
    AppSnackbar.show(
      messengerContext,
      message,
      isSuccess: isSuccess,
      isError: isError,
    );
  }

  void _openProducts(ShopModel shop) {
    context.go('/admin/shops/${shop.id}/products', extra: shop);
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider.select((state) => state.user));
    final shopAsync = ref.watch(adminShopDetailProvider(widget.shopId));
    final shop = shopAsync.valueOrNull ?? widget.initialShop;
    final isMobile = AppBreakpoints.isMobile(context);
    final gap = isMobile ? AppSpacing.sm : AppSpacing.md;
    final back = _BackLink(onTap: () => context.go('/admin/shops'));

    if (shop == null) {
      return SingleChildScrollView(
        child: AppContentContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              back,
              SizedBox(height: gap),
              if (shopAsync.hasError)
                AppError(
                  message: AppException.describe(shopAsync.error!),
                  onRetry: () =>
                      ref.invalidate(adminShopDetailProvider(widget.shopId)),
                )
              else ...[
                const AppSkeletonCards(count: 1, height: 220),
                SizedBox(height: gap),
                const AppSkeletonCards(
                  count: 6,
                  height: 120,
                  minItemWidth: 180,
                ),
              ],
            ],
          ),
        ),
      );
    }

    final ready = shopAsync.hasValue;
    final categories = ref.watch(categoriesProvider).valueOrNull ?? const [];
    final categoryName = categories
        .where((category) => category.id == shop.categoryId)
        .map((category) => category.name)
        .firstOrNull;
    bool can(String permission) => user?.can(permission) ?? false;
    final compactActions = AppBreakpoints.isMobile(context);
    Widget action(
      String label,
      AppIconData icon,
      VoidCallback? onPressed, {
      AppButtonVariant variant = AppButtonVariant.outlined,
      bool isLoading = false,
    }) => compactActions
        ? AppFittedButton(
            label: label,
            icon: icon,
            variant: variant,
            isLoading: isLoading,
            onPressed: onPressed,
          )
        : AppButton(
            label: label,
            icon: icon,
            variant: variant,
            isLoading: isLoading,
            onPressed: onPressed,
          );

    final actions = <Widget>[
      if (can('shops.manage'))
        action(
          'Open shop account',
          AppIcons.openAccount,
          ready && !_openingAccount ? () => _openShopAccount(shop) : null,
          variant: AppButtonVariant.primary,
          isLoading: _openingAccount,
        ),
      if (can('shops.manage'))
        action(
          'Owner sign-in',
          AppIcons.key,
          ready ? () => _editOwnerLogin(shop) : null,
        ),
      if (can('shops.edit'))
        action(
          'Edit details',
          AppIcons.edit,
          ready ? () => _editDetails(shop) : null,
        ),
      action('Products', AppIcons.products, () => _openProducts(shop)),
      if (shop.approvalStatus != ShopApprovalStatus.approved &&
          can('shops.approve'))
        action(
          'Approve',
          AppIcons.approve,
          ready ? () => _approve(shop) : null,
          variant: AppButtonVariant.secondary,
        ),
      if (shop.approvalStatus != ShopApprovalStatus.rejected &&
          can('shops.reject'))
        action(
          'Reject',
          AppIcons.reject,
          ready ? () => _reject(shop) : null,
          variant: AppButtonVariant.dangerSoft,
        ),
      if (shop.approvalStatus == ShopApprovalStatus.approved &&
          can(shop.isActive ? 'shops.deactivate' : 'shops.activate'))
        action(
          shop.isActive ? 'Deactivate' : 'Activate',
          shop.isActive ? AppIcons.deactivate : AppIcons.activate,
          ready ? () => _toggleActive(shop) : null,
          variant: shop.isActive
              ? AppButtonVariant.dangerSoft
              : AppButtonVariant.secondary,
        ),
    ];

    return AppRefreshIndicator(
      onRefresh: _refresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: AppContentContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              back,
              SizedBox(height: gap),
              AppFadeIn(
                child: _ShopHero(
                  shop: shop,
                  categoryName: categoryName,
                  actions: actions,
                ),
              ),
              SizedBox(height: gap + AppSpacing.xs),
              _PerformanceHeader(
                days: _days,
                onChanged: (days) => setState(() => _days = days),
              ),
              SizedBox(height: gap),
              _ShopPerformance(analyticsKey: _analyticsKey, gap: gap),
              SizedBox(height: gap),
              AppTwoColumn(
                primaryFlex: 1,
                secondaryFlex: 1,
                primary: _RecentPurchases(shopId: widget.shopId),
                secondary: _NewestCustomers(shopId: widget.shopId),
              ),
              if (can('shops.delete')) ...[
                SizedBox(height: gap),
                _DangerZone(
                  shopName: shop.shopName,
                  onDelete: ready ? () => _deleteShop(shop) : null,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _BackLink extends StatelessWidget {
  const _BackLink({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: AppButton(
        label: 'All shops',
        icon: AppIcons.back,
        variant: AppButtonVariant.ghost,
        height: 38,
        onPressed: onTap,
      ),
    );
  }
}

class _ShopHero extends StatelessWidget {
  const _ShopHero({
    required this.shop,
    required this.categoryName,
    required this.actions,
  });

  final ShopModel shop;
  final String? categoryName;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final isMobile = AppBreakpoints.isMobile(context);
    final photo = isMobile ? 72.0 : 96.0;
    final details = <({AppIconData icon, String text})>[
      if (shop.mobileNumber.isNotEmpty)
        (icon: AppIcons.phone, text: shop.mobileNumber),
      if (shop.email.isNotEmpty) (icon: AppIcons.mail, text: shop.email),
      if (shop.deliveryZone.isNotEmpty)
        (icon: AppIcons.delivery, text: shop.deliveryZone),
      if (shop.address.isNotEmpty)
        (icon: AppIcons.location, text: shop.address),
      (
        icon: AppIcons.calendar,
        text:
            'Joined ${AppFormatters.date(DateTime.tryParse(shop.createdAt)?.toLocal())}',
      ),
    ];

    return AppCard(
      padding: EdgeInsets.all(isMobile ? AppSpacing.md : AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: AppRadius.lgAll,
                  boxShadow: AppColors.softShadow,
                ),
                child: AppCachedImage(
                  storagePath: shop.photographPath,
                  width: photo,
                  height: photo,
                  borderRadius: AppRadius.lgAll,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      shop.shopName,
                      style: isMobile
                          ? AppFonts.title.copyWith(fontSize: 22)
                          : AppFonts.title,
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      [
                        'Owner · ${shop.ownerName}',
                        ?categoryName,
                      ].join('  •  '),
                      style: AppFonts.subtitle,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    ShopStatusBadges(
                      status: shop.approvalStatus,
                      isActive: shop.isActive,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final detail in details)
                _DetailChip(icon: detail.icon, text: detail.text),
            ],
          ),
          if (shop.approvalStatus == ShopApprovalStatus.rejected &&
              (shop.rejectionReason ?? '').isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                gradient: AppColors.dangerSoftGradient,
                borderRadius: AppRadius.mdAll,
                border: Border.all(color: AppColors.roseBorder),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppIcon(AppIcons.error, size: 18),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      'Rejected: ${shop.rejectionReason}',
                      style: AppFonts.note,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (actions.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            const Divider(height: 1),
            const SizedBox(height: AppSpacing.md),
            if (isMobile)
              _ActionGrid(actions: actions)
            else
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: actions,
              ),
          ],
        ],
      ),
    );
  }
}

class _ActionGrid extends StatelessWidget {
  const _ActionGrid({required this.actions});

  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final full = constraints.maxWidth;
        final half = (full - AppSpacing.xs) / 2;
        final rest = actions.skip(1).toList();
        return Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            SizedBox(width: full, child: actions.first),
            for (var i = 0; i < rest.length; i++)
              SizedBox(
                width: rest.length.isOdd && i == rest.length - 1 ? full : half,
                child: rest[i],
              ),
          ],
        );
      },
    );
  }
}

class _DetailChip extends StatelessWidget {
  const _DetailChip({required this.icon, required this.text});

  final AppIconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 420),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: AppRadius.pillAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIcon(icon, size: 16),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppFonts.note.copyWith(color: AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}

class _PerformanceHeader extends StatelessWidget {
  const _PerformanceHeader({required this.days, required this.onChanged});

  final int days;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final isMobile = AppBreakpoints.isMobile(context);
    final range = AppSegmentedControl<int>(
      segments: [
        for (final option in _rangeOptions) AppSegment(option, '$option days'),
      ],
      selected: days,
      onChanged: onChanged,
      expand: isMobile,
    );
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Performance', style: AppFonts.heading),
        const SizedBox(height: 2),
        Text('Sales generated by this shop', style: AppFonts.hint),
      ],
    );
    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          heading,
          const SizedBox(height: AppSpacing.sm),
          range,
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: heading),
        range,
      ],
    );
  }
}

class _ShopPerformance extends ConsumerWidget {
  const _ShopPerformance({required this.analyticsKey, required this.gap});

  final ShopAnalyticsKey analyticsKey;
  final double gap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final analytics = ref.watch(adminShopAnalyticsProvider(analyticsKey));
    final days = analyticsKey.days;
    return analytics.when(
      loading: () => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AppSkeletonCards(count: 6, height: 120, minItemWidth: 180),
          SizedBox(height: gap),
          const AppSkeletonCards(count: 2, height: 280, minItemWidth: 420),
        ],
      ),
      error: (error, _) => AppError(
        message: AppException.describe(error),
        onRetry: () => ref.invalidate(adminShopAnalyticsProvider(analyticsKey)),
      ),
      data: (data) {
        final change = data.rangeChangePercent;
        final todayChange = data.todayChangePercent;
        final payments = [
          for (final share in data.paymentSplit)
            ChartDatum(
              label: paymentLabel(share.method),
              value: share.amount.round(),
              color: paymentColor(share.method),
            ),
        ];
        return AppFadeIn(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppKpiGrid(
                cards: [
                  AppKpiCard(
                    label: 'Revenue · last $days days',
                    value: data.rangeSales,
                    format: AppFormatters.compactPrice,
                    icon: AppIcons.wallet,
                    color: AppColors.primary,
                    background: AppColors.primarySurface,
                    badge: changeBadge(change),
                    badgePositive: change == null ? null : change >= 0,
                  ),
                  AppKpiCard(
                    label: "Today's sales",
                    value: data.todaySales,
                    format: AppFormatters.compactPrice,
                    icon: AppIcons.today,
                    color: AppColors.success,
                    background: AppColors.successSurface,
                    badge: todayChange == null
                        ? '${data.todayOrders} purchases'
                        : '${AppFormatters.percentChange(todayChange)} vs yday',
                    badgePositive: todayChange == null
                        ? null
                        : todayChange >= 0,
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
                  ),
                  AppKpiCard(
                    label: 'Customers',
                    value: data.totalCustomers.toDouble(),
                    format: AppFormatters.count,
                    icon: AppIcons.customers,
                    color: AppColors.violet,
                    background: AppColors.violetSurface,
                    badge:
                        '${AppFormatters.count(data.onlineCustomers)} online',
                  ),
                  AppKpiCard(
                    label: 'Total sales',
                    value: data.totalSales,
                    format: AppFormatters.compactPrice,
                    icon: AppIcons.savings,
                    color: AppColors.primaryDark,
                    background: AppColors.primarySurface,
                    badge: 'All time',
                  ),
                ],
              ),
              SizedBox(height: gap),
              AppTwoColumn(
                primary: AppSectionCard(
                  title: 'Sales trend',
                  subtitle: 'Last $days days',
                  icon: AppIcons.trendingUp,
                  child: data.rangeSales <= 0 || data.salesSeries.isEmpty
                      ? AppNoDataMessage(
                          message: 'No sales in the last $days days.',
                        )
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
                  child: payments.isEmpty
                      ? const AppNoDataMessage()
                      : AppDonutChart(
                          data: payments,
                          centerValue: AppFormatters.compactPrice(
                            data.rangeSales,
                          ),
                          centerLabel: 'revenue',
                          size: 170,
                          valueFormatter: AppFormatters.price,
                        ),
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
                      ? const AppNoDataMessage()
                      : AppRankedBars(
                          data: [
                            for (final product in data.topProducts)
                              RankedBarDatum(
                                label: product.name,
                                value: product.revenue,
                                valueLabel: AppFormatters.price(
                                  product.revenue.round(),
                                ),
                                caption:
                                    '${AppFormatters.quantity(product.quantity)} units sold',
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
                      ? const AppNoDataMessage()
                      : AppRankedBars(
                          color: AppColors.violet,
                          data: [
                            for (final customer in data.topCustomers)
                              RankedBarDatum(
                                label: customer.name,
                                value: customer.totalSpent,
                                valueLabel: AppFormatters.price(
                                  customer.totalSpent.round(),
                                ),
                                caption: '${customer.ordersCount} purchases',
                              ),
                          ],
                        ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _RecentPurchases extends ConsumerWidget {
  const _RecentPurchases({required this.shopId});

  final String shopId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(adminShopRecentOrdersProvider(shopId));
    return AppSectionCard(
      title: 'Recent purchases',
      subtitle: 'Newest first',
      icon: AppIcons.receipt,
      tone: AppTone.sky,
      child: orders.when(
        loading: () =>
            const AppSkeletonCards(count: 3, height: 64, minItemWidth: 600),
        error: (error, _) => AppError(
          message: AppException.describe(error),
          onRetry: () => ref.invalidate(adminShopRecentOrdersProvider(shopId)),
        ),
        data: (items) => items.isEmpty
            ? const AppNoDataMessage(message: 'No purchases yet.')
            : Column(
                children: [
                  for (var i = 0; i < items.length; i++) ...[
                    if (i > 0) const SizedBox(height: AppSpacing.xs),
                    OrderTile(
                      order: items[i],
                      onTap: () => showOrderDetail(context, items[i]),
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}

class _NewestCustomers extends ConsumerWidget {
  const _NewestCustomers({required this.shopId});

  final String shopId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final customers = ref.watch(adminShopRecentCustomersProvider(shopId));
    return AppSectionCard(
      title: 'Newest customers',
      subtitle: 'Most recently added',
      icon: AppIcons.customers,
      tone: AppTone.violet,
      child: customers.when(
        loading: () =>
            const AppSkeletonCards(count: 3, height: 56, minItemWidth: 600),
        error: (error, _) => AppError(
          message: AppException.describe(error),
          onRetry: () =>
              ref.invalidate(adminShopRecentCustomersProvider(shopId)),
        ),
        data: (items) => items.isEmpty
            ? const AppNoDataMessage(message: 'No customers yet.')
            : Column(
                children: [
                  for (var i = 0; i < items.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.sm,
                      ),
                      child: Row(
                        children: [
                          AppAvatar(
                            initials: AppFormatters.initials(items[i].name),
                            size: 36,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  items[i].name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppFonts.label,
                                ),
                                Text(
                                  items[i].phone.isNotEmpty
                                      ? items[i].phone
                                      : items[i].email,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppFonts.hint,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                AppFormatters.price(
                                  items[i].totalSpent.round(),
                                ),
                                style: AppFonts.label,
                              ),
                              Text(
                                '${AppFormatters.count(items[i].ordersCount)} purchases',
                                style: AppFonts.hint,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}

class _DangerZone extends StatelessWidget {
  const _DangerZone({required this.shopName, required this.onDelete});

  final String shopName;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final isMobile = AppBreakpoints.isMobile(context);
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Delete this shop',
          style: AppFonts.sectionTitle.copyWith(color: AppColors.error),
        ),
        const SizedBox(height: 2),
        Text(
          'Permanently removes $shopName with its products, customers, '
          'purchases and staff. This cannot be undone.',
          style: AppFonts.note,
        ),
      ],
    );
    final button = AppButton(
      label: 'Delete shop',
      icon: AppIcons.delete,
      variant: AppButtonVariant.danger,
      onPressed: onDelete,
    );
    return Container(
      padding: EdgeInsets.all(isMobile ? AppSpacing.md : AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: AppColors.dangerSoftGradient,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.roseBorder),
      ),
      child: isMobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                text,
                const SizedBox(height: AppSpacing.md),
                button,
              ],
            )
          : Row(
              children: [
                const AppIconBubble(icon: AppIcons.warning, tone: AppTone.rose),
                const SizedBox(width: AppSpacing.md),
                Expanded(child: text),
                const SizedBox(width: AppSpacing.md),
                button,
              ],
            ),
    );
  }
}
