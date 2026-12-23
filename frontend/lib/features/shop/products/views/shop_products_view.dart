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
import '../../../../core/widgets/inputs/app_filter_button.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../../../core/widgets/layouts/app_layout_widgets.dart';
import '../../../../core/widgets/loaders/app_loading.dart';
import '../../../../core/widgets/motion/app_fade_in.dart';
import '../../../../core/widgets/states/app_states.dart';
import '../../../shared/models/domain_models.dart';
import '../../../shared/repositories/category_repository.dart';
import '../viewmodels/products_viewmodel.dart';

const _stockItems = [
  AppDropdownItem<bool>(value: true, label: 'Available'),
  AppDropdownItem<bool>(value: false, label: 'Out of stock'),
];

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
      icon: Icons.delete_outline_rounded,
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
                    trailing: Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        AppIconButton(
                          icon: Icons.refresh_rounded,
                          tooltip: 'Refresh',
                          onPressed: _notifier.refresh,
                        ),
                        if (tableFits)
                          AppIconButton(
                            icon: _tableView
                                ? Icons.grid_view_rounded
                                : Icons.table_rows_outlined,
                            tooltip: _tableView ? 'Card view' : 'Table view',
                            onPressed: () =>
                                setState(() => _tableView = !_tableView),
                          ),
                        AppButton(
                          label: 'Add product',
                          icon: Icons.add_rounded,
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
                            icon: Icons.search_off_rounded,
                            actionLabel: activeFilters > 0
                                ? 'Clear filters'
                                : null,
                            onAction: activeFilters > 0
                                ? () => _notifier.applyFilters()
                                : null,
                          )
                        : AppEmpty(
                            title: 'No products yet',
                            message: 'Add your first product to start selling.',
                            icon: Icons.inventory_2_outlined,
                            actionLabel: 'Add product',
                            onAction: _handleAdd,
                          )
                  else if (tableFits && _tableView)
                    AppFadeIn(
                      child: _ProductsTable(
                        products: state.items,
                        categoryOf: categoryOf,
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
                              onEdit: () => _handleEdit(p),
                              onToggle: () => _handleToggle(p),
                              onDelete: () => _handleDelete(p),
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
  final VoidCallback onToggle;
  final VoidCallback onRestock;

  @override
  Widget build(BuildContext context) {
    if (product.availableQuantity <= 0) {
      return AppButton(
        label: 'Restock',
        icon: Icons.add_rounded,
        variant: AppButtonVariant.outlined,
        height: 34,
        onPressed: onRestock,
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
              onChanged: pending ? null : (_) => onToggle(),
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
    required this.onEdit,
    required this.onToggle,
    required this.onDelete,
  });

  final List<ProductModel> products;
  final String Function(ProductModel) categoryOf;
  final ValueChanged<ProductModel> onEdit;
  final ValueChanged<ProductModel> onToggle;
  final ValueChanged<ProductModel> onDelete;

  @override
  Widget build(BuildContext context) {
    return AppDataTable(
      columns: const [
        AppTableColumn('Product'),
        AppTableColumn('Category'),
        AppTableColumn('Price'),
        AppTableColumn('Stock'),
        AppTableColumn('Availability'),
        AppTableColumn(''),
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
                        placeholderIcon: Icons.shopping_bag_outlined,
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
                onTap: () => onEdit(p),
              ),
              DataCell(Text(categoryOf(p), style: AppFonts.note)),
              DataCell(_PriceText(product: p)),
              DataCell(_StockText(product: p)),
              DataCell(
                _AvailabilitySwitch(
                  product: p,
                  onToggle: () => onToggle(p),
                  onRestock: () => onEdit(p),
                ),
              ),
              DataCell(
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppIconButton(
                      icon: Icons.edit_outlined,
                      tooltip: 'Edit',
                      size: 34,
                      onPressed: () => onEdit(p),
                    ),
                    const SizedBox(width: 4),
                    AppIconButton(
                      icon: Icons.delete_outline_rounded,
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

class _ProductCard extends StatefulWidget {
  const _ProductCard({
    required this.product,
    required this.categoryName,
    required this.onEdit,
    required this.onToggle,
    required this.onDelete,
  });

  final ProductModel product;
  final String categoryName;
  final VoidCallback onEdit;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  @override
  State<_ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<_ProductCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: AppMotion.of(context, AppMotion.hover),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadius.lgAll,
          border: Border.all(
            color: _hovered
                ? AppColors.primary.withValues(alpha: 0.35)
                : AppColors.border,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: AppRadius.lgAll,
            onTap: widget.onEdit,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppCachedImage(
                        storagePath: product.imagePath,
                        width: 60,
                        height: 60,
                        placeholderIcon: Icons.shopping_bag_outlined,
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
                              widget.categoryName,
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
                  const Divider(height: 1),
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: [
                      Expanded(child: _StockText(product: product)),
                      _AvailabilitySwitch(
                        product: product,
                        onToggle: widget.onToggle,
                        onRestock: widget.onEdit,
                      ),
                      const SizedBox(width: 4),
                      AppIconButton(
                        icon: Icons.delete_outline_rounded,
                        tooltip: 'Delete',
                        color: AppColors.error,
                        size: 34,
                        onPressed: widget.onDelete,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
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
