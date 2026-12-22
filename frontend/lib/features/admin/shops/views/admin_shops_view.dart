import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/responsive/app_breakpoints.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_fonts.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/dialogs/app_dialogs.dart';
import '../../../../core/widgets/dropdowns/app_dropdown.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../../../core/widgets/layouts/app_layout_widgets.dart';
import '../../../../core/widgets/loaders/app_loading.dart';
import '../../../../core/widgets/states/app_states.dart';
import '../../../shared/models/domain_models.dart';
import '../../../shared/repositories/category_repository.dart';
import '../viewmodels/admin_shops_viewmodel.dart';
import 'shop_form_dialog.dart';
import '../../../../core/errors/app_exception.dart';

class AdminShopsView extends ConsumerStatefulWidget {
  const AdminShopsView({super.key});

  @override
  ConsumerState<AdminShopsView> createState() => _AdminShopsViewState();
}

class _AdminShopsViewState extends ConsumerState<AdminShopsView> {
  final _scrollController = ScrollController();
  bool _useGridView = false;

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
    final pos = _scrollController.position;
    if (pos.maxScrollExtent <= 0) return;
    if (pos.pixels >=
        pos.maxScrollExtent * AppConfig.paginationPrefetchThreshold) {
      ref.read(adminShopsProvider.notifier).loadMore();
    }
  }

  Future<void> _persistShop(
    Map<String, dynamic>? payload, {
    ShopModel? existing,
    required String successMessage,
  }) async {
    if (payload == null || !mounted) return;
    final messengerContext = context;
    try {
      await ref
          .read(adminShopsProvider.notifier)
          .saveShop(existing: existing, payload: payload);
      if (messengerContext.mounted) {
        AppSnackbar.show(messengerContext, successMessage, isSuccess: true);
      }
    } catch (e) {
      if (messengerContext.mounted) {
        AppSnackbar.show(
          messengerContext,
          AppException.describe(e),
          isError: true,
        );
      }
    }
  }

  Future<void> _handleAddShop() async {
    final payload = await ShopFormDialog.show(context);
    await _persistShop(payload, successMessage: 'Shop added successfully.');
  }

  Future<void> _handleEditShop(ShopModel shop) async {
    final payload = await ShopFormDialog.show(context, existingShop: shop);
    await _persistShop(
      payload,
      existing: shop,
      successMessage: 'Shop details updated.',
    );
  }

  Future<void> _handleApprove(ShopModel shop) async {
    final confirmed = await AppConfirmationDialog.show(
      context: context,
      title: 'Approve Shop',
      message: 'Approve "${shop.shopName}" and allow them to manage products?',
      confirmLabel: 'Approve',
    );
    if (!confirmed || !mounted) return;
    try {
      await ref.read(adminShopsProvider.notifier).approve(shop.id);
      if (mounted) {
        AppSnackbar.show(context, 'Shop approved.', isSuccess: true);
      }
    } catch (e) {
      if (mounted)
        AppSnackbar.show(context, AppException.describe(e), isError: true);
    }
  }

  Future<void> _handleReject(ShopModel shop) async {
    final reason = await RejectReasonDialog.show(context, shop.shopName);
    if (reason == null || !mounted) return;
    try {
      await ref
          .read(adminShopsProvider.notifier)
          .reject(shop.id, reason: reason);
      if (mounted) {
        AppSnackbar.show(context, 'Shop rejected.', isSuccess: true);
      }
    } catch (e) {
      if (mounted)
        AppSnackbar.show(context, AppException.describe(e), isError: true);
    }
  }

  Future<void> _handleToggleActive(ShopModel shop) async {
    final next = !shop.isActive;
    final confirmed = await AppConfirmationDialog.show(
      context: context,
      title: next ? 'Activate Shop' : 'Deactivate Shop',
      message: next
          ? 'Activate "${shop.shopName}"?'
          : 'Deactivate "${shop.shopName}"? Their product management will be paused.',
      confirmLabel: next ? 'Activate' : 'Deactivate',
      isDestructive: !next,
    );
    if (!confirmed || !mounted) return;
    try {
      await ref.read(adminShopsProvider.notifier).setActive(shop.id, next);
      if (mounted) {
        AppSnackbar.show(
          context,
          next ? 'Shop activated.' : 'Shop deactivated.',
          isSuccess: true,
        );
      }
    } catch (e) {
      if (mounted)
        AppSnackbar.show(context, AppException.describe(e), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(adminShopsProvider);
    final categories = (ref.watch(categoriesProvider).valueOrNull ?? []);
    final categoryNames = {for (final c in categories) c.id: c.name};
    final isDesktop = AppBreakpoints.isDesktop(context);

    return AppRefreshIndicator(
      onRefresh: () => ref.read(adminShopsProvider.notifier).refresh(),
      child: SingleChildScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        child: AppContentContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppPageHeader(
                title: 'Shop Management',
                subtitle: 'Approve, filter, edit, and inspect partner shops.',
                trailing: Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (isDesktop)
                      AppIconButton(
                        icon: _useGridView
                            ? Icons.table_rows_outlined
                            : Icons.grid_view_rounded,
                        tooltip: _useGridView ? 'Table View' : 'Grid View',
                        onPressed: () =>
                            setState(() => _useGridView = !_useGridView),
                      ),
                    AppButton(
                      label: 'Add Shop',
                      icon: Icons.add_rounded,
                      onPressed: _handleAddShop,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              _ShopsFilterBar(
                state: state,
                categories: categories,
                onSearchChanged: (q) =>
                    ref.read(adminShopsProvider.notifier).setSearch(q),
                onCategoryChanged: (v) =>
                    ref.read(adminShopsProvider.notifier).setCategory(v),
                onZoneChanged: (v) =>
                    ref.read(adminShopsProvider.notifier).setZone(v),
                onStatusChanged: (v) =>
                    ref.read(adminShopsProvider.notifier).setStatus(v),
                onApply: (category, zone, status) => ref
                    .read(adminShopsProvider.notifier)
                    .applyFilters(
                      categoryId: category,
                      deliveryZone: zone,
                      approvalStatus: status,
                    ),
              ),
              const SizedBox(height: AppSpacing.md),
              if (state.isLoading)
                const AppSkeletonCards(count: 6, height: 72, minItemWidth: 900)
              else if (state.errorMessage != null)
                AppError(
                  message: state.errorMessage!,
                  onRetry: () =>
                      ref.read(adminShopsProvider.notifier).refresh(),
                )
              else if (state.items.isEmpty)
                AppEmpty(
                  title: 'No shops found',
                  message:
                      state.search.isNotEmpty ||
                          state.categoryId != null ||
                          state.deliveryZone != null ||
                          state.approvalStatus != null
                      ? 'No shops match your search or filters.'
                      : 'Registered shops will appear here.',
                  icon: Icons.storefront_outlined,
                )
              else if (isDesktop && !_useGridView)
                _buildDesktopTable(state.items, categoryNames)
              else
                LayoutBuilder(
                  builder: (context, constraints) {
                    final w = constraints.maxWidth;
                    final cols = w >= 1060
                        ? 3
                        : w >= 640
                        ? 2
                        : 1;
                    const spacing = AppSpacing.md;
                    final cardW = (w - spacing * (cols - 1)) / cols;
                    return Wrap(
                      spacing: spacing,
                      runSpacing: spacing,
                      children: state.items
                          .map(
                            (shop) => SizedBox(
                              width: cardW,
                              child: _ShopMobileCard(
                                shop: shop,
                                categoryName:
                                    categoryNames[shop.categoryId] ??
                                    shop.categoryId,
                                onEdit: () => _handleEditShop(shop),
                                onApprove: () => _handleApprove(shop),
                                onReject: () => _handleReject(shop),
                                onToggleActive: () => _handleToggleActive(shop),
                                onViewProducts: () => _openShopProducts(shop),
                              ),
                            ),
                          )
                          .toList(),
                    );
                  },
                ),
              if (state.isLoadingMore || state.loadMoreError)
                AppPaginationLoader(
                  hasError: state.loadMoreError,
                  onRetry: () =>
                      ref.read(adminShopsProvider.notifier).loadMore(),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _openShopProducts(ShopModel shop) {
    context.go('/admin/shops/${shop.id}/products', extra: shop);
  }

  Widget _buildDesktopTable(
    List<ShopModel> shops,
    Map<String, String> categoryNames,
  ) {
    return Card(
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: constraints.maxWidth),
            child: DataTable(
              headingRowColor: WidgetStateProperty.all(AppColors.background),
              horizontalMargin: 20,
              columnSpacing: 20,
              dataRowMinHeight: 66,
              dataRowMaxHeight: 76,
              columns: [
                DataColumn(label: Text('Shop', style: AppFonts.label)),
                DataColumn(label: Text('Owner', style: AppFonts.label)),
                DataColumn(label: Text('Category', style: AppFonts.label)),
                DataColumn(label: Text('Zone', style: AppFonts.label)),
                DataColumn(label: Text('Status', style: AppFonts.label)),
                DataColumn(label: Text('Actions', style: AppFonts.label)),
              ],
              rows: shops.map((shop) {
                final statusTone = switch (shop.approvalStatus) {
                  ShopApprovalStatus.approved => AppBadgeTone.success,
                  ShopApprovalStatus.pending => AppBadgeTone.warning,
                  ShopApprovalStatus.rejected => AppBadgeTone.error,
                };
                return DataRow(
                  cells: [
                    DataCell(
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AppCachedImage(
                            storagePath: shop.photographPath,
                            width: 36,
                            height: 36,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(shop.shopName, style: AppFonts.label),
                              Text(shop.email, style: AppFonts.hint),
                            ],
                          ),
                        ],
                      ),
                    ),
                    DataCell(
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(shop.ownerName, style: AppFonts.note),
                          Text(shop.mobileNumber, style: AppFonts.hint),
                        ],
                      ),
                    ),
                    DataCell(
                      Text(
                        categoryNames[shop.categoryId] ?? shop.categoryId,
                        style: AppFonts.note,
                      ),
                    ),
                    DataCell(Text(shop.deliveryZone, style: AppFonts.note)),
                    DataCell(
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          AppStatusBadge(
                            label: shop.approvalStatus.label,
                            tone: statusTone,
                          ),
                          if (shop.approvalStatus ==
                              ShopApprovalStatus.approved)
                            AppStatusBadge(
                              label: shop.isActive ? 'Active' : 'Inactive',
                              tone: shop.isActive
                                  ? AppBadgeTone.info
                                  : AppBadgeTone.neutral,
                            ),
                        ],
                      ),
                    ),
                    DataCell(
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AppIconButton(
                            icon: Icons.inventory_2_outlined,
                            tooltip: 'View Products',
                            size: 32,
                            onPressed: () => _openShopProducts(shop),
                          ),
                          const SizedBox(width: 4),
                          AppIconButton(
                            icon: Icons.edit_outlined,
                            tooltip: 'Edit Shop',
                            size: 32,
                            onPressed: () => _handleEditShop(shop),
                          ),
                          if (shop.approvalStatus !=
                              ShopApprovalStatus.approved) ...[
                            const SizedBox(width: 4),
                            AppIconButton(
                              icon: Icons.check_rounded,
                              color: AppColors.success,
                              tooltip: 'Approve',
                              size: 32,
                              onPressed: () => _handleApprove(shop),
                            ),
                          ],
                          if (shop.approvalStatus !=
                              ShopApprovalStatus.rejected) ...[
                            const SizedBox(width: 4),
                            AppIconButton(
                              icon: Icons.close_rounded,
                              color: AppColors.error,
                              tooltip: 'Reject',
                              size: 32,
                              onPressed: () => _handleReject(shop),
                            ),
                          ],
                          if (shop.approvalStatus ==
                              ShopApprovalStatus.approved) ...[
                            const SizedBox(width: 4),
                            AppIconButton(
                              icon: shop.isActive
                                  ? Icons.pause_circle_outline_rounded
                                  : Icons.play_circle_outline_rounded,
                              color: shop.isActive
                                  ? AppColors.warning
                                  : AppColors.success,
                              tooltip: shop.isActive
                                  ? 'Deactivate'
                                  : 'Activate',
                              size: 32,
                              onPressed: () => _handleToggleActive(shop),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }
}

typedef _FilterApply = void Function(
  String? category,
  String? zone,
  String? status,
);

class _ShopsFilterBar extends StatelessWidget {
  const _ShopsFilterBar({
    required this.state,
    required this.categories,
    required this.onSearchChanged,
    required this.onCategoryChanged,
    required this.onZoneChanged,
    required this.onStatusChanged,
    required this.onApply,
  });

  final ShopsListState state;
  final List<CategoryModel> categories;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String?> onCategoryChanged;
  final ValueChanged<String?> onZoneChanged;
  final ValueChanged<String?> onStatusChanged;
  final _FilterApply onApply;

  int get _activeCount => [
    state.categoryId,
    state.deliveryZone,
    state.approvalStatus,
  ].whereType<String>().length;

  List<AppDropdownItem<String>> get _categoryItems => categories
      .where((c) => c.type == 'SHOP' || c.type == 'BOTH')
      .map((c) => AppDropdownItem(value: c.id, label: c.name))
      .toList();

  @override
  Widget build(BuildContext context) {
    final isMobile = AppBreakpoints.isMobile(context);
    final search = AppSearchField(
      hint: 'Search shop, owner or phone',
      maxWidth: isMobile ? double.infinity : 360,
      onChanged: onSearchChanged,
    );

    if (isMobile) {
      return Row(
        children: [
          Expanded(child: search),
          const SizedBox(width: AppSpacing.xs),
          _FilterButton(
            count: _activeCount,
            onPressed: () => _openSheet(context),
          ),
        ],
      );
    }

    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        search,
        AppDropdown<String>(
          hint: 'All categories',
          maxWidth: 220,
          value: state.categoryId,
          allowClear: true,
          searchable: true,
          items: _categoryItems,
          onChanged: onCategoryChanged,
        ),
        AppDropdown<String>(
          hint: 'All zones',
          maxWidth: 170,
          value: state.deliveryZone,
          allowClear: true,
          items: AppConstants.deliveryZones
              .map((z) => AppDropdownItem(value: z, label: z))
              .toList(),
          onChanged: onZoneChanged,
        ),
        AppDropdown<String>(
          hint: 'All statuses',
          maxWidth: 180,
          value: state.approvalStatus,
          allowClear: true,
          items: ShopApprovalStatus.values
              .map((s) => AppDropdownItem(value: s.value, label: s.label))
              .toList(),
          onChanged: onStatusChanged,
        ),
        if (_activeCount > 0)
          AppButton(
            label: 'Clear filters',
            icon: Icons.filter_alt_off_outlined,
            variant: AppButtonVariant.ghost,
            onPressed: () => onApply(null, null, null),
          ),
      ],
    );
  }

  void _openSheet(BuildContext context) {
    AppBottomSheet.show<void>(
      context: context,
      title: 'Filter shops',
      builder: (_) => _ShopFilterSheet(
        categoryItems: _categoryItems,
        category: state.categoryId,
        zone: state.deliveryZone,
        status: state.approvalStatus,
        onApply: onApply,
      ),
    );
  }
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({required this.count, required this.onPressed});

  final int count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Badge(
      isLabelVisible: count > 0,
      label: Text('$count'),
      backgroundColor: AppColors.primary,
      child: AppIconButton(
        icon: Icons.tune_rounded,
        tooltip: 'Filters',
        size: 48,
        onPressed: onPressed,
      ),
    );
  }
}

class _ShopFilterSheet extends StatefulWidget {
  const _ShopFilterSheet({
    required this.categoryItems,
    required this.category,
    required this.zone,
    required this.status,
    required this.onApply,
  });

  final List<AppDropdownItem<String>> categoryItems;
  final String? category;
  final String? zone;
  final String? status;
  final _FilterApply onApply;

  @override
  State<_ShopFilterSheet> createState() => _ShopFilterSheetState();
}

class _ShopFilterSheetState extends State<_ShopFilterSheet> {
  late String? _category = widget.category;
  late String? _zone = widget.zone;
  late String? _status = widget.status;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Category', style: AppFonts.label),
        const SizedBox(height: AppSpacing.xs),
        AppDropdown<String>(
          hint: 'All categories',
          value: _category,
          allowClear: true,
          searchable: true,
          items: widget.categoryItems,
          onChanged: (v) => setState(() => _category = v),
        ),
        const SizedBox(height: AppSpacing.md),
        Text('Delivery zone', style: AppFonts.label),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (final zone in AppConstants.deliveryZones)
              ChoiceChip(
                label: Text(zone),
                selected: _zone == zone,
                selectedColor: AppColors.selected,
                onSelected: (on) => setState(() => _zone = on ? zone : null),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Text('Status', style: AppFonts.label),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (final status in ShopApprovalStatus.values)
              ChoiceChip(
                label: Text(status.label),
                selected: _status == status.value,
                selectedColor: AppColors.selected,
                onSelected: (on) =>
                    setState(() => _status = on ? status.value : null),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            Expanded(
              child: AppButton(
                label: 'Reset',
                variant: AppButtonVariant.outlined,
                expandOnMobile: true,
                onPressed: () => setState(() {
                  _category = null;
                  _zone = null;
                  _status = null;
                }),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: AppButton(
                label: 'Show results',
                expandOnMobile: true,
                onPressed: () {
                  widget.onApply(_category, _zone, _status);
                  Navigator.of(context).pop();
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ShopMobileCard extends StatefulWidget {
  const _ShopMobileCard({
    required this.shop,
    required this.categoryName,
    required this.onEdit,
    required this.onApprove,
    required this.onReject,
    required this.onToggleActive,
    required this.onViewProducts,
  });

  final ShopModel shop;
  final String categoryName;
  final VoidCallback onEdit;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final VoidCallback onToggleActive;
  final VoidCallback onViewProducts;

  @override
  State<_ShopMobileCard> createState() => _ShopMobileCardState();
}

class _ShopMobileCardState extends State<_ShopMobileCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final shop = widget.shop;
    final statusTone = switch (shop.approvalStatus) {
      ShopApprovalStatus.approved => AppBadgeTone.success,
      ShopApprovalStatus.pending => AppBadgeTone.warning,
      ShopApprovalStatus.rejected => AppBadgeTone.error,
    };

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, _hovered ? -2 : 0, 0),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadius.xlAll,
          border: Border.all(
            color: _hovered
                ? AppColors.primary.withValues(alpha: 0.35)
                : AppColors.border,
          ),
          boxShadow: [
            BoxShadow(
              color: _hovered
                  ? AppColors.primary.withValues(alpha: 0.10)
                  : AppColors.secondary.withValues(alpha: 0.04),
              blurRadius: _hovered ? 22 : 12,
              offset: Offset(0, _hovered ? 8 : 3),
            ),
          ],
        ),
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppCachedImage(
                  storagePath: shop.photographPath,
                  width: 56,
                  height: 56,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        shop.shopName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppFonts.heading,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${shop.ownerName} • ${shop.deliveryZone}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppFonts.note,
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          AppStatusBadge(
                            label: shop.approvalStatus.label,
                            tone: statusTone,
                          ),
                          if (shop.approvalStatus ==
                              ShopApprovalStatus.approved)
                            AppStatusBadge(
                              label: shop.isActive ? 'Active' : 'Inactive',
                              tone: shop.isActive
                                  ? AppBadgeTone.info
                                  : AppBadgeTone.neutral,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              '${widget.categoryName} • ${shop.mobileNumber}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppFonts.hint.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 2),
            SizedBox(
              height: 36,
              child: Text(
                shop.address,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppFonts.hint,
              ),
            ),
            if (shop.rejectionReason != null &&
                shop.rejectionReason!.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Reason: ${shop.rejectionReason}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppFonts.hint.copyWith(color: AppColors.error),
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            const Divider(height: 1),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Products',
                    variant: AppButtonVariant.outlined,
                    icon: Icons.inventory_2_outlined,
                    height: 36,
                    onPressed: widget.onViewProducts,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                AppIconButton(
                  icon: Icons.edit_outlined,
                  tooltip: 'Edit Shop',
                  size: 36,
                  onPressed: widget.onEdit,
                ),
                if (shop.approvalStatus != ShopApprovalStatus.approved) ...[
                  const SizedBox(width: AppSpacing.xs),
                  AppIconButton(
                    icon: Icons.check_rounded,
                    color: AppColors.success,
                    backgroundColor: AppColors.successSurface,
                    tooltip: 'Approve Shop',
                    size: 36,
                    onPressed: widget.onApprove,
                  ),
                ],
                if (shop.approvalStatus != ShopApprovalStatus.rejected) ...[
                  const SizedBox(width: AppSpacing.xs),
                  AppIconButton(
                    icon: Icons.close_rounded,
                    color: AppColors.error,
                    backgroundColor: AppColors.errorSurface,
                    tooltip: 'Reject Shop',
                    size: 36,
                    onPressed: widget.onReject,
                  ),
                ],
                if (shop.approvalStatus == ShopApprovalStatus.approved) ...[
                  const SizedBox(width: AppSpacing.xs),
                  AppIconButton(
                    icon: shop.isActive
                        ? Icons.pause_circle_outline_rounded
                        : Icons.play_circle_outline_rounded,
                    color: shop.isActive
                        ? AppColors.warning
                        : AppColors.success,
                    backgroundColor: shop.isActive
                        ? AppColors.warningSurface
                        : AppColors.successSurface,
                    tooltip: shop.isActive
                        ? 'Deactivate Shop'
                        : 'Activate Shop',
                    size: 36,
                    onPressed: widget.onToggleActive,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
