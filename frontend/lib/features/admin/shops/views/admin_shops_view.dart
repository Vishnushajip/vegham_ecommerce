import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
import '../../dashboard/admin_dashboard_viewmodel.dart';
import '../viewmodels/admin_shops_viewmodel.dart';
import 'admin_shop_products_view.dart';
import 'shop_form_dialog.dart';

class AdminShopsView extends ConsumerStatefulWidget {
  const AdminShopsView({super.key});

  @override
  ConsumerState<AdminShopsView> createState() => _AdminShopsViewState();
}

class _AdminShopsViewState extends ConsumerState<AdminShopsView> {
  final _scrollController = ScrollController();
  bool _useGridView = true;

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
    if (pos.pixels >= pos.maxScrollExtent * AppConfig.paginationPrefetchThreshold) {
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
        AppSnackbar.show(messengerContext, e.toString(), isError: true);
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
      if (mounted) AppSnackbar.show(context, e.toString(), isError: true);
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
      if (mounted) AppSnackbar.show(context, e.toString(), isError: true);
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
      if (mounted) AppSnackbar.show(context, e.toString(), isError: true);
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
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      AppSearchField(
                        hint: 'Search shop, owner, phone...',
                        maxWidth: 260,
                        onChanged: (q) =>
                            ref.read(adminShopsProvider.notifier).setSearch(q),
                      ),
                      AppDropdown<String>(
                        hint: 'All Categories',
                        maxWidth: 190,
                        value: state.categoryId,
                        allowClear: true,
                        searchable: true,
                        items: categories
                            .where((c) => c.type == 'SHOP' || c.type == 'BOTH')
                            .map((c) => AppDropdownItem(value: c.id, label: c.name))
                            .toList(),
                        onChanged: (v) =>
                            ref.read(adminShopsProvider.notifier).setCategory(v),
                      ),
                      AppDropdown<String>(
                        hint: 'All Zones',
                        maxWidth: 150,
                        value: state.deliveryZone,
                        allowClear: true,
                        items: AppConstants.deliveryZones
                            .map((z) => AppDropdownItem(value: z, label: z))
                            .toList(),
                        onChanged: (v) =>
                            ref.read(adminShopsProvider.notifier).setZone(v),
                      ),
                      AppDropdown<String>(
                        hint: 'All Statuses',
                        maxWidth: 160,
                        value: state.approvalStatus,
                        allowClear: true,
                        items: ShopApprovalStatus.values
                            .map(
                              (s) => AppDropdownItem(
                                value: s.value,
                                label: s.label,
                              ),
                            )
                            .toList(),
                        onChanged: (v) =>
                            ref.read(adminShopsProvider.notifier).setStatus(v),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              if (state.isLoading)
                const AppLoading(label: 'Loading shops...')
              else if (state.errorMessage != null)
                AppError(
                  message: state.errorMessage!,
                  onRetry: () => ref.read(adminShopsProvider.notifier).refresh(),
                )
              else if (state.items.isEmpty)
                const AppEmpty(
                  title: 'No shops found',
                  message: 'Try adjusting your filters or add a new shop.',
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
                  onRetry: () => ref.read(adminShopsProvider.notifier).loadMore(),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _openShopProducts(ShopModel shop) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AdminShopProductsView(shop: shop),
      ),
    );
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
                          Text(shop.email, style: AppFonts.caption),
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
                      Text(shop.ownerName, style: AppFonts.bodySmall),
                      Text(shop.mobileNumber, style: AppFonts.caption),
                    ],
                  ),
                ),
                DataCell(
                  Text(
                    categoryNames[shop.categoryId] ?? shop.categoryId,
                    style: AppFonts.bodySmall,
                  ),
                ),
                DataCell(Text(shop.deliveryZone, style: AppFonts.bodySmall)),
                DataCell(
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      AppStatusBadge(
                        label: shop.approvalStatus.label,
                        tone: statusTone,
                      ),
                      if (shop.approvalStatus == ShopApprovalStatus.approved)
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
                      if (shop.approvalStatus != ShopApprovalStatus.approved) ...[
                        const SizedBox(width: 4),
                        AppIconButton(
                          icon: Icons.check_rounded,
                          color: AppColors.success,
                          tooltip: 'Approve',
                          size: 32,
                          onPressed: () => _handleApprove(shop),
                        ),
                      ],
                      if (shop.approvalStatus != ShopApprovalStatus.rejected) ...[
                        const SizedBox(width: 4),
                        AppIconButton(
                          icon: Icons.close_rounded,
                          color: AppColors.error,
                          tooltip: 'Reject',
                          size: 32,
                          onPressed: () => _handleReject(shop),
                        ),
                      ],
                      if (shop.approvalStatus == ShopApprovalStatus.approved) ...[
                        const SizedBox(width: 4),
                        AppIconButton(
                          icon: shop.isActive
                              ? Icons.pause_circle_outline_rounded
                              : Icons.play_circle_outline_rounded,
                          color: shop.isActive
                              ? AppColors.warning
                              : AppColors.success,
                          tooltip: shop.isActive ? 'Deactivate' : 'Activate',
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

class _ShopMobileCard extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final statusTone = switch (shop.approvalStatus) {
      ShopApprovalStatus.approved => AppBadgeTone.success,
      ShopApprovalStatus.pending => AppBadgeTone.warning,
      ShopApprovalStatus.rejected => AppBadgeTone.error,
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AppCachedImage(
                  storagePath: shop.photographPath,
                  width: 52,
                  height: 52,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(shop.shopName, style: AppFonts.heading),
                      Text(
                        '${shop.ownerName} • ${shop.deliveryZone}',
                        style: AppFonts.bodySmall,
                      ),
                    ],
                  ),
                ),
                AppStatusBadge(
                  label: shop.approvalStatus.label,
                  tone: statusTone,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              '$categoryName • ${shop.mobileNumber}',
              style: AppFonts.caption,
            ),
            Text(shop.address, style: AppFonts.caption),
            if (shop.rejectionReason != null &&
                shop.rejectionReason!.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Reason: ${shop.rejectionReason}',
                style: AppFonts.caption.copyWith(color: AppColors.error),
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                AppButton(
                  label: 'Products',
                  variant: AppButtonVariant.outlined,
                  icon: Icons.inventory_2_outlined,
                  height: 36,
                  onPressed: onViewProducts,
                ),
                AppButton(
                  label: 'Edit',
                  variant: AppButtonVariant.outlined,
                  height: 36,
                  onPressed: onEdit,
                ),
                if (shop.approvalStatus != ShopApprovalStatus.approved)
                  AppButton(
                    label: 'Approve',
                    height: 36,
                    onPressed: onApprove,
                  ),
                if (shop.approvalStatus != ShopApprovalStatus.rejected)
                  AppButton(
                    label: 'Reject',
                    variant: AppButtonVariant.danger,
                    height: 36,
                    onPressed: onReject,
                  ),
                if (shop.approvalStatus == ShopApprovalStatus.approved)
                  AppButton(
                    label: shop.isActive ? 'Deactivate' : 'Activate',
                    variant: AppButtonVariant.secondary,
                    height: 36,
                    onPressed: onToggleActive,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
