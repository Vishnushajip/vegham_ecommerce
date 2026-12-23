import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/responsive/app_breakpoints.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_fonts.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/data/app_data_table.dart';
import '../../../../core/widgets/dialogs/app_dialogs.dart';
import '../../../../core/widgets/dropdowns/app_dropdown.dart';
import '../../../../core/widgets/icons/app_icon.dart';
import '../../../../core/widgets/inputs/app_filter_button.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../../../core/widgets/layouts/app_layout_widgets.dart';
import '../../../../core/widgets/loaders/app_loading.dart';
import '../../../../core/widgets/motion/app_fade_in.dart';
import '../../../../core/widgets/states/app_states.dart';
import '../../../auth/viewmodels/auth_viewmodel.dart';
import '../../../shared/models/domain_models.dart';
import '../../../shared/repositories/category_repository.dart';
import '../viewmodels/products_viewmodel.dart';

const _stockItems = [
  AppDropdownItem<bool>(value: true, label: 'Available'),
  AppDropdownItem<bool>(value: false, label: 'Out of stock'),
];

class _ProductAccess {
  const _ProductAccess({
    required this.canCreate,
    required this.canEdit,
    required this.canDelete,
    required this.canShow,
    required this.canHide,
  });

  factory _ProductAccess.of(AppUser? user) => _ProductAccess(
    canCreate: user?.can('products.create') ?? false,
    canEdit: user?.can('products.edit') ?? false,
    canDelete: user?.can('products.delete') ?? false,
    canShow: user?.can('products.activate') ?? false,
    canHide: user?.can('products.deactivate') ?? false,
  );

  final bool canCreate;
  final bool canEdit;
  final bool canDelete;
  final bool canShow;
  final bool canHide;

  bool canToggle(ProductModel product) =>
      product.isAvailable ? canHide : canShow;

  bool get readOnly =>
      !canCreate && !canEdit && !canDelete && !canShow && !canHide;
}

class ShopProductsView extends ConsumerStatefulWidget {
  const ShopProductsView({super.key, required this.shop});

  final ShopModel shop;

  @override
  ConsumerState<ShopProductsView> createState() => _ShopProductsViewState();
}

class _ShopProductsViewState extends ConsumerState<ShopProductsView> {
  final _scrollController = ScrollController();
  bool _tableView = true;

  ProductsNotifier get _notifier => ref.read(shopProductsProvider.notifier);

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    Future.microtask(() => _notifier.scopeToShop(widget.shop.id));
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
      _notifier.loadMore();
    }
  }

  void _handleAdd() => context.go('/shop/products/new');

  void _handleEdit(ProductModel product) {
    context.go('/shop/products/${product.id}/edit', extra: product);
  }

  Future<void> _handleToggle(ProductModel product) async {
    try {
      await _notifier.toggleAvailability(product);
      if (!mounted) return;
      AppSnackbar.show(
        context,
        product.isAvailable
            ? '${product.name} is now hidden from customers.'
            : '${product.name} is visible to customers again.',
        isSuccess: true,
      );
    } catch (e) {
      if (mounted) {
        AppSnackbar.show(context, AppException.describe(e), isError: true);
      }
    }
  }

  Future<void> _handleDelete(ProductModel product) async {
    final confirmed = await AppConfirmationDialog.show(
      context: context,
      title: 'Delete product?',
      message: '"${product.name}" will be removed from your shop.',
      confirmLabel: 'Delete',
      isDestructive: true,
      icon: AppIcons.delete,
    );
    if (!confirmed || !mounted) return;
    try {
      await _notifier.deleteProduct(product.id);
      if (mounted) {
        AppSnackbar.show(context, 'Product deleted.', isSuccess: true);
      }
    } catch (e) {
      if (mounted) {
        AppSnackbar.show(context, AppException.describe(e), isError: true);
      }
    }
  }

  Future<void> _openFilterSheet(List<AppDropdownItem<String>> categoryItems) {
    final state = ref.read(shopProductsProvider);
    return AppBottomSheet.show<void>(
      context: context,
      title: 'Filter products',
      builder: (_) => _ProductFilterSheet(
        categoryItems: categoryItems,
        categoryId: state.categoryId,
        isAvailable: state.isAvailable,
        onApply: (categoryId, isAvailable) => _notifier.applyFilters(
          categoryId: categoryId,
          isAvailable: isAvailable,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(shopProductsProvider);
    final access = _ProductAccess.of(
      ref.watch(authProvider.select((auth) => auth.user)),
    );
    final width = MediaQuery.sizeOf(context).width;
    final isMobile = width < AppBreakpoints.tabletMin;
    final isDesktop = width >= AppBreakpoints.desktopMin;
    final categories = (ref.watch(categoriesProvider).valueOrNull ?? [])
        .where((c) => c.type == 'PRODUCT' || c.type == 'BOTH')
        .toList();
    final categoryNames = {for (final c in categories) c.id: c.name};
    final categoryItems = [
      for (final c in categories) AppDropdownItem(value: c.id, label: c.name),
    ];
    final activeFilters =
        (state.categoryId != null ? 1 : 0) +
        (state.isAvailable != null ? 1 : 0);
    final hasQuery = activeFilters > 0 || state.search.isNotEmpty;
    String categoryOf(ProductModel p) =>
        categoryNames[p.categoryId] ?? 'Uncategorised';

    return LayoutBuilder(
      builder: (context, constraints) {
        final tableFits = AppBreakpoints.canShowDataTable(
          context,
          constraints.maxWidth,
        );
        return AppRefreshIndicator(
          onRefresh: _notifier.refresh,
          child: SingleChildScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            child: AppContentContainer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppPageHeader(
                    title: 'Products',
                    subtitle: access.readOnly
                        ? 'Read-only view of the catalogue'
                        : 'Prices, stock and what customers can see',
                    icon: AppIcons.products,
                    trailing: Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        AppIconButton(
                          icon: AppIcons.refresh,
                          tooltip: 'Refresh',
                          onPressed: _notifier.refresh,
                        ),
                        if (tableFits)
                          AppIconButton(
                            icon: _tableView
                                ? AppIcons.gridView
                                : AppIcons.listView,
                            tooltip: _tableView ? 'Card view' : 'Table view',
                            onPressed: () =>
                                setState(() => _tableView = !_tableView),
                          ),
                        if (access.canCreate)
                          AppButton(
                            label: 'Add product',
                            icon: AppIcons.add,
                            onPressed: _handleAdd,
                          ),
                      ],
                    ),
                  ),
                  SizedBox(height: isMobile ? AppSpacing.sm : AppSpacing.md),
                  if (!isDesktop)
                    Row(
                      children: [
                        Expanded(
                          child: AppSearchField(
                            hint: 'Search products',
                            onChanged: _notifier.setSearch,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        AppFilterButton(
                          activeCount: activeFilters,
                          onPressed: () => _openFilterSheet(categoryItems),
                        ),
                      ],
                    )
                  else
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SizedBox(
                          width: 360,
                          child: AppSearchField(
                            hint: 'Search products',
                            maxWidth: 360,
                            onChanged: _notifier.setSearch,
                          ),
                        ),
                        SizedBox(
                          width: 220,
                          child: AppDropdown<String>(
                            hint: 'All categories',
                            value: state.categoryId,
                            allowClear: true,
                            searchable: true,
                            items: categoryItems,
                            onChanged: _notifier.setCategory,
                          ),
                        ),
                        SizedBox(
                          width: 180,
                          child: AppDropdown<bool>(
                            hint: 'Any stock',
                            value: state.isAvailable,
                            allowClear: true,
                            items: _stockItems,
                            onChanged: _notifier.setAvailability,
                          ),
                        ),
                        if (activeFilters > 0)
                          AppButton(
                            label: 'Clear filters',
                            variant: AppButtonVariant.ghost,
                            onPressed: () => _notifier.applyFilters(),
                          ),
                      ],
                    ),
                  if (!isDesktop && activeFilters > 0) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: [
                        if (state.categoryId != null)
                          _FilterChip(
                            label:
                                categoryNames[state.categoryId] ?? 'Category',
                            onRemove: () => _notifier.setCategory(null),
                          ),
                        if (state.isAvailable != null)
                          _FilterChip(
                            label: state.isAvailable!
                                ? 'Available'
                                : 'Out of stock',
                            onRemove: () => _notifier.setAvailability(null),
                          ),
                      ],
                    ),
                  ],
                  SizedBox(height: isMobile ? AppSpacing.sm : AppSpacing.md),
                  if (state.isLoading)
                    AppSkeletonCards(
                      count: 6,
                      height: tableFits && _tableView ? 64 : 150,
                      minItemWidth: tableFits && _tableView ? 900 : 300,
                    )
                  else if (state.errorMessage != null)
                    AppError(
                      message: state.errorMessage!,
                      onRetry: _notifier.refresh,
                    )
                  else if (state.items.isEmpty)
                    hasQuery
                        ? AppEmpty(
                            title: 'No matching products',
                            message:
                                'Try a different search or clear the filters.',
                            icon: AppIcons.noResults,
                            actionLabel: activeFilters > 0
                                ? 'Clear filters'
                                : null,
                            onAction: activeFilters > 0
                                ? () => _notifier.applyFilters()
                                : null,
                          )
                        : AppEmpty(
                            title: 'No products yet',
                            message: access.canCreate
                                ? 'Add your first product to start selling.'
                                : 'This shop has not added any products yet.',
                            icon: AppIcons.products,
                            actionLabel: access.canCreate
                                ? 'Add product'
                                : null,
                            onAction: access.canCreate ? _handleAdd : null,
                          )
                  else if (tableFits && _tableView)
                    AppFadeIn(
                      child: _ProductsTable(
                        products: state.items,
                        categoryOf: categoryOf,
                        access: access,
                        onEdit: _handleEdit,
                        onToggle: _handleToggle,
                        onDelete: _handleDelete,
                      ),
                    )
                  else
                    AppFadeIn(
                      child: AppResponsiveGrid(
                        minItemWidth: 300,
                        children: [
                          for (final p in state.items)
                            _ProductCard(
                              product: p,
                              categoryName: categoryOf(p),
                              onEdit: access.canEdit
                                  ? () => _handleEdit(p)
                                  : null,
                              onToggle: access.canToggle(p)
                                  ? () => _handleToggle(p)
                                  : null,
                              onDelete: access.canDelete
                                  ? () => _handleDelete(p)
                                  : null,
                            ),
                        ],
                      ),
                    ),
                  if (state.isLoadingMore || state.loadMoreError)
                    AppPaginationLoader(
                      hasError: state.loadMoreError,
                      onRetry: _notifier.loadMore,
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PriceText extends StatelessWidget {
  const _PriceText({required this.product});

  final ProductModel product;

  @override
  Widget build(BuildContext context) {
    final price = product.offerPrice ?? product.sellingPrice;
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: AppFormatters.price(price),
            style: AppFonts.label.copyWith(color: AppColors.textPrimary),
          ),
          if (product.hasOffer) ...[
            const TextSpan(text: ' '),
            TextSpan(
              text: AppFormatters.price(product.sellingPrice),
              style: AppFonts.hint.copyWith(
                decoration: TextDecoration.lineThrough,
                color: AppColors.textMuted,
              ),
            ),
          ],
          TextSpan(text: ' / ${product.unit}', style: AppFonts.hint),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}

class _StockText extends StatelessWidget {
  const _StockText({required this.product});

  final ProductModel product;

  @override
  Widget build(BuildContext context) {
    final qty = product.availableQuantity;
    final low = qty > 0 && qty <= 20;
    final color = qty <= 0
        ? AppColors.error
        : (low ? AppColors.warning : AppColors.textSecondary);
    return Text(
      qty <= 0
          ? 'No stock'
          : '${AppFormatters.quantity(qty)} ${product.unit} left',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppFonts.hint.copyWith(
        color: color,
        fontWeight: qty <= 20 ? FontWeight.w600 : FontWeight.w500,
      ),
    );
  }
}

class _AvailabilitySwitch extends StatelessWidget {
  const _AvailabilitySwitch({
    required this.product,
    required this.onToggle,
    required this.onRestock,
  });

  final ProductModel product;
  final VoidCallback? onToggle;
  final VoidCallback? onRestock;

  @override
  Widget build(BuildContext context) {
    if (product.availableQuantity <= 0) {
      if (onRestock == null) {
        return const AppStatusBadge(
          label: 'No stock',
          tone: AppBadgeTone.error,
        );
      }
      return AppButton(
        label: 'Restock',
        icon: AppIcons.add,
        variant: AppButtonVariant.outlined,
        height: 34,
        onPressed: onRestock,
      );
    }
    if (onToggle == null) {
      return AppStatusBadge(
        label: product.isAvailable ? 'Available' : 'Hidden',
        tone: product.isAvailable ? AppBadgeTone.success : AppBadgeTone.neutral,
      );
    }
    final pending = ProductsNotifier.isPending(product.id);
    return Tooltip(
      message: product.isAvailable ? 'Mark out of stock' : 'Mark available',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Transform.scale(
            scale: 0.8,
            child: Switch(
              value: product.isAvailable,
              activeThumbColor: AppColors.surface,
              activeTrackColor: AppColors.primary,
              onChanged: pending ? null : (_) => onToggle!(),
            ),
          ),
          AnimatedSwitcher(
            duration: AppMotion.of(context, AppMotion.fast),
            child: Text(
              product.isAvailable ? 'Available' : 'Hidden',
              key: ValueKey(product.isAvailable),
              style: AppFonts.hint.copyWith(
                color: product.isAvailable
                    ? AppColors.success
                    : AppColors.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductsTable extends StatelessWidget {
  const _ProductsTable({
    required this.products,
    required this.categoryOf,
    required this.access,
    required this.onEdit,
    required this.onToggle,
    required this.onDelete,
  });

  final List<ProductModel> products;
  final String Function(ProductModel) categoryOf;
  final _ProductAccess access;
  final ValueChanged<ProductModel> onEdit;
  final ValueChanged<ProductModel> onToggle;
  final ValueChanged<ProductModel> onDelete;

  @override
  Widget build(BuildContext context) {
    final showActions = access.canEdit || access.canDelete;
    return AppDataTable(
      columns: [
        const AppTableColumn('Product'),
        const AppTableColumn('Category'),
        const AppTableColumn('Price'),
        const AppTableColumn('Stock'),
        const AppTableColumn('Availability'),
        if (showActions) const AppTableColumn(''),
      ],
      rows: [
        for (final p in products)
          DataRow(
            cells: [
              DataCell(
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 320),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppCachedImage(
                        storagePath: p.imagePath,
                        width: 44,
                        height: 44,
                        placeholderIcon: AppIcons.purchases,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Flexible(
                        child: Text(
                          p.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppFonts.label,
                        ),
                      ),
                    ],
                  ),
                ),
                onTap: access.canEdit ? () => onEdit(p) : null,
              ),
              DataCell(Text(categoryOf(p), style: AppFonts.note)),
              DataCell(_PriceText(product: p)),
              DataCell(_StockText(product: p)),
              DataCell(
                _AvailabilitySwitch(
                  product: p,
                  onToggle: access.canToggle(p) ? () => onToggle(p) : null,
                  onRestock: access.canEdit ? () => onEdit(p) : null,
                ),
              ),
              if (showActions)
                DataCell(
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (access.canEdit)
                        AppIconButton(
                          icon: AppIcons.edit,
                          tooltip: 'Edit',
                          size: 34,
                          onPressed: () => onEdit(p),
                        ),
                      if (access.canEdit && access.canDelete)
                        const SizedBox(width: 4),
                      if (access.canDelete)
                        AppIconButton(
                          icon: AppIcons.delete,
                          tooltip: 'Delete',
                          color: AppColors.error,
                          size: 34,
                          onPressed: () => onDelete(p),
                        ),
                    ],
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.product,
    required this.categoryName,
    required this.onEdit,
    required this.onToggle,
    required this.onDelete,
  });

  final ProductModel product;
  final String categoryName;
  final VoidCallback? onEdit;
  final VoidCallback? onToggle;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onEdit,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppCachedImage(
                storagePath: product.imagePath,
                width: 64,
                height: 64,
                borderRadius: AppRadius.mdAll,
                placeholderIcon: AppIcons.groceries,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.label.copyWith(fontSize: 15),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      categoryName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.hint,
                    ),
                    const SizedBox(height: 6),
                    _PriceText(product: product),
                  ],
                ),
              ),
              if (product.hasOffer)
                AppStatusBadge(
                  label:
                      '${(((product.sellingPrice - product.offerPrice!) / product.sellingPrice) * 100).round()}% off',
                  tone: AppBadgeTone.warning,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.sm,
              AppSpacing.xxs,
              AppSpacing.xxs,
              AppSpacing.xxs,
            ),
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: AppRadius.mdAll,
            ),
            child: Row(
              children: [
                Expanded(child: _StockText(product: product)),
                _AvailabilitySwitch(
                  product: product,
                  onToggle: onToggle,
                  onRestock: onEdit,
                ),
                if (onDelete != null) ...[
                  const SizedBox(width: 4),
                  AppIconButton(
                    icon: AppIcons.delete,
                    tooltip: 'Delete',
                    color: AppColors.error,
                    size: 34,
                    onPressed: onDelete,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.onRemove});

  final String label;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return InputChip(
      label: Text(
        label,
        style: AppFonts.hint.copyWith(
          color: AppColors.primaryDark,
          fontWeight: FontWeight.w600,
        ),
      ),
      backgroundColor: AppColors.primarySurface,
      side: BorderSide.none,
      deleteIconColor: AppColors.primaryDark,
      onDeleted: onRemove,
    );
  }
}

class _ProductFilterSheet extends StatefulWidget {
  const _ProductFilterSheet({
    required this.categoryItems,
    required this.categoryId,
    required this.isAvailable,
    required this.onApply,
  });

  final List<AppDropdownItem<String>> categoryItems;
  final String? categoryId;
  final bool? isAvailable;
  final void Function(String? categoryId, bool? isAvailable) onApply;

  @override
  State<_ProductFilterSheet> createState() => _ProductFilterSheetState();
}

class _ProductFilterSheetState extends State<_ProductFilterSheet> {
  late String? _categoryId = widget.categoryId;
  late bool? _isAvailable = widget.isAvailable;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Category', style: AppFonts.label),
        const SizedBox(height: AppSpacing.xs),
        AppDropdown<String>(
          hint: 'All categories',
          value: _categoryId,
          allowClear: true,
          searchable: true,
          items: widget.categoryItems,
          onChanged: (v) => setState(() => _categoryId = v),
        ),
        const SizedBox(height: AppSpacing.md),
        Text('Stock', style: AppFonts.label),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (final item in _stockItems)
              ChoiceChip(
                label: Text(item.label),
                selected: _isAvailable == item.value,
                selectedColor: AppColors.selected,
                onSelected: (on) =>
                    setState(() => _isAvailable = on ? item.value : null),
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
                  _categoryId = null;
                  _isAvailable = null;
                }),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: AppButton(
                label: 'Show results',
                expandOnMobile: true,
                onPressed: () {
                  widget.onApply(_categoryId, _isAvailable);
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
