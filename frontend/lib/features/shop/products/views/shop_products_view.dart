import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/responsive/app_breakpoints.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_fonts.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/dialogs/app_dialogs.dart';
import '../../../../core/widgets/dropdowns/app_dropdown.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../../../core/widgets/layouts/app_layout_widgets.dart';
import '../../../../core/widgets/layouts/app_profile_menu.dart';
import '../../../../core/widgets/loaders/app_loading.dart';
import '../../../../core/widgets/states/app_states.dart';
import '../../../../services/connectivity/connectivity_service.dart';
import '../../../auth/viewmodels/auth_viewmodel.dart';
import '../../../shared/models/domain_models.dart';
import '../../../shared/repositories/category_repository.dart';
import '../viewmodels/products_viewmodel.dart';

class ShopProductsView extends ConsumerStatefulWidget {
  const ShopProductsView({
    super.key,
    required this.shop,
    this.embedded = false,
  });

  final ShopModel shop;
  final bool embedded;

  @override
  ConsumerState<ShopProductsView> createState() => _ShopProductsViewState();
}

class _ShopProductsViewState extends ConsumerState<ShopProductsView> {
  final _scrollController = ScrollController();
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    Future.microtask(
      () => ref.read(shopProductsProvider.notifier).scopeToShop(widget.shop.id),
    );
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
      ref.read(shopProductsProvider.notifier).loadMore();
    }
  }

  void _handleAdd() {
    context.go('/shop/products/new');
  }

  void _handleEdit(ProductModel product) {
    context.go('/shop/products/${product.id}/edit', extra: product);
  }

  Future<void> _handleToggle(ProductModel product) async {
    try {
      await ref.read(shopProductsProvider.notifier).toggleAvailability(product);
      if (mounted) {
        AppSnackbar.show(context, 'Availability updated.', isSuccess: true);
      }
    } catch (e) {
      if (mounted) AppSnackbar.show(context, e.toString(), isError: true);
    }
  }

  Future<void> _handleDelete(ProductModel product) async {
    final confirmed = await AppConfirmationDialog.show(
      context: context,
      title: 'Delete Product',
      message: 'Are you sure you want to delete "${product.name}"?',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;
    try {
      await ref.read(shopProductsProvider.notifier).deleteProduct(product.id);
      if (mounted) {
        AppSnackbar.show(context, 'Product deleted.', isSuccess: true);
      }
    } catch (e) {
      if (mounted) AppSnackbar.show(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(shopProductsProvider);
    final network = ref.watch(connectivityProvider);
    final user = ref.watch(authProvider).user;
    final isMobile = AppBreakpoints.isMobile(context);
    final categories = (ref.watch(categoriesProvider).valueOrNull ?? [])
        .where((c) => c.type == 'PRODUCT' || c.type == 'BOTH')
        .toList();
    final categoryNames = {for (final c in categories) c.id: c.name};

    final activeFilterCount =
        (state.categoryId != null ? 1 : 0) + (state.isAvailable != null ? 1 : 0);

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.background,
      endDrawer: _ProductFilterSidebar(
        categories: categories,
        selectedCategoryId: state.categoryId,
        selectedAvailability: state.isAvailable,
        onApply: (categoryId, isAvailable) {
          final notifier = ref.read(shopProductsProvider.notifier);
          notifier.setCategory(categoryId);
          notifier.setAvailability(isAvailable);
        },
        onClearAll: () {
          final notifier = ref.read(shopProductsProvider.notifier);
          notifier.setCategory(null);
          notifier.setAvailability(null);
        },
      ),
      appBar: widget.embedded
          ? null
          : AppBar(
              backgroundColor: AppColors.surface,
              elevation: 0,
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(1),
                child: Container(height: 1, color: AppColors.border),
              ),
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.shop.shopName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.heading,
                  ),
                  Text(
                    widget.shop.deliveryZone,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.hint,
                  ),
                ],
              ),
              actions: [
                if (!isMobile)
                  IconButton(
                    tooltip: 'Refresh Products',
                    onPressed: () =>
                        ref.read(shopProductsProvider.notifier).refresh(),
                    icon: const Icon(
                      Icons.refresh_rounded,
                      color: AppColors.icon,
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: AppProfileMenuButton(
                    name: user?.name ?? widget.shop.ownerName,
                    email: user?.email ?? widget.shop.email,
                    roleLabel: 'Shop Owner',
                    subtitle: widget.shop.deliveryZone,
                    shopName: widget.shop.shopName,
                    phone: widget.shop.mobileNumber,
                    address: widget.shop.address,
                    compact: isMobile,
                    onLogout: () => ref.read(authProvider.notifier).logout(),
                  ),
                ),
              ],
            ),
      body: Column(
        children: [
          if (network.isOffline || network.isSlow)
            AppSlowInternetBanner(
              isOffline: network.isOffline,
              onRetry: () => ref.read(connectivityProvider.notifier).checkNow(),
            ),
          Expanded(
            child: AppRefreshIndicator(
              onRefresh: () => ref.read(shopProductsProvider.notifier).refresh(),
              child: SingleChildScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                child: AppContentContainer(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (isMobile)
                        Row(
                          children: [
                            Expanded(
                              child: AppSearchField(
                                hint: 'Search products...',
                                onChanged: (q) => ref
                                    .read(shopProductsProvider.notifier)
                                    .setSearch(q),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            _FilterSidebarButton(
                              activeCount: activeFilterCount,
                              showLabel: false,
                              onPressed: () =>
                                  _scaffoldKey.currentState?.openEndDrawer(),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            AppIconButton(
                              icon: Icons.add_rounded,
                              tooltip: 'Add Product',
                              color: AppColors.textOnPrimary,
                              backgroundColor: AppColors.primary,
                              size: 48,
                              onPressed: _handleAdd,
                            ),
                          ],
                        )
                      else
                        Row(
                          children: [
                            SizedBox(
                              width: 340,
                              child: AppSearchField(
                                hint: 'Search products...',
                                maxWidth: 340,
                                onChanged: (q) => ref
                                    .read(shopProductsProvider.notifier)
                                    .setSearch(q),
                              ),
                            ),
                            const Spacer(),
                            _FilterSidebarButton(
                              activeCount: activeFilterCount,
                              showLabel: true,
                              onPressed: () =>
                                  _scaffoldKey.currentState?.openEndDrawer(),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            AppButton(
                              label: 'Add Product',
                              icon: Icons.add_rounded,
                              height: 48,
                              onPressed: _handleAdd,
                            ),
                          ],
                        ),
                      if (activeFilterCount > 0) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: [
                            if (state.categoryId != null)
                              InputChip(
                                label: Text(
                                  categoryNames[state.categoryId] ??
                                      state.categoryId!,
                                  style: AppFonts.hint.copyWith(
                                    color: AppColors.primaryDark,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                backgroundColor: AppColors.primarySurface,
                                side: BorderSide.none,
                                deleteIconColor: AppColors.primaryDark,
                                onDeleted: () => ref
                                    .read(shopProductsProvider.notifier)
                                    .setCategory(null),
                              ),
                            if (state.isAvailable != null)
                              InputChip(
                                label: Text(
                                  state.isAvailable!
                                      ? 'Available'
                                      : 'Out of Stock',
                                  style: AppFonts.hint.copyWith(
                                    color: AppColors.primaryDark,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                backgroundColor: AppColors.primarySurface,
                                side: BorderSide.none,
                                deleteIconColor: AppColors.primaryDark,
                                onDeleted: () => ref
                                    .read(shopProductsProvider.notifier)
                                    .setAvailability(null),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: AppSpacing.sm),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: AppSpacing.xs,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: AppRadius.lgAll,
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            AppCachedImage(
                              storagePath: widget.shop.photographPath,
                              width: 38,
                              height: 38,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.shop.shopName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppFonts.label,
                                  ),
                                  Text(
                                    '${widget.shop.deliveryZone} • ${widget.shop.address}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppFonts.hint,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            const AppStatusBadge(
                              label: 'Approved',
                              tone: AppBadgeTone.success,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (state.isLoading)
                        const AppLoading(label: 'Loading products...')
                      else if (state.errorMessage != null)
                        AppError(
                          message: state.errorMessage!,
                          onRetry: () =>
                              ref.read(shopProductsProvider.notifier).refresh(),
                        )
                      else if (state.items.isEmpty)
                        AppEmpty(
                          title: 'No products listed yet',
                          message: 'Add your first product to start selling on Vegham.',
                          icon: Icons.inventory_2_outlined,
                          actionLabel: 'Add Product',
                          onAction: _handleAdd,
                        )
                      else
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final width = constraints.maxWidth;
                            final cols = width >= 1100
                                ? 3
                                : width >= 680
                                    ? 2
                                    : 1;
                            const spacing = AppSpacing.md;
                            final cardWidth =
                                (width - spacing * (cols - 1)) / cols;
                            return Wrap(
                              spacing: spacing,
                              runSpacing: spacing,
                              children: state.items
                                  .map(
                                    (p) => SizedBox(
                                      width: cardWidth,
                                      child: _ProductCard(
                                        product: p,
                                        categoryName:
                                            categoryNames[p.categoryId] ??
                                                p.categoryId,
                                        onEdit: () => _handleEdit(p),
                                        onToggle: () => _handleToggle(p),
                                        onDelete: () => _handleDelete(p),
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
                              ref.read(shopProductsProvider.notifier).loadMore(),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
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
  final VoidCallback onEdit;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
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
                  width: 64,
                  height: 64,
                  placeholderIcon: Icons.shopping_bag_outlined,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppFonts.heading,
                      ),
                      Text(categoryName, style: AppFonts.hint),
                      const SizedBox(height: 6),
                      AppStatusBadge(
                        label: product.isOutOfStock
                            ? 'Out of Stock'
                            : 'Available',
                        tone: product.isOutOfStock
                            ? AppBadgeTone.error
                            : AppBadgeTone.success,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Text(
                  AppFormatters.price(
                    product.offerPrice ?? product.sellingPrice,
                  ),
                  style: AppFonts.sectionTitle.copyWith(
                    color: AppColors.primary,
                  ),
                ),
                if (product.hasOffer) ...[
                  const SizedBox(width: 6),
                  Text(
                    AppFormatters.price(product.sellingPrice),
                    style: AppFonts.note.copyWith(
                      decoration: TextDecoration.lineThrough,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.accentSurface,
                      borderRadius: AppRadius.pillAll,
                    ),
                    child: Text(
                      '${(((product.sellingPrice - product.offerPrice!) / product.sellingPrice) * 100).round()}% OFF',
                      style: AppFonts.hint.copyWith(
                        fontSize: 10,
                        color: AppColors.warning,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
                Text(' / ${product.unit}', style: AppFonts.hint),
                const Spacer(),
                Text(
                  'Qty: ${AppFormatters.quantity(product.availableQuantity)}',
                  style: AppFonts.hint,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            SizedBox(
              height: 38,
              child: Text(
                product.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppFonts.note,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            const Divider(height: 1),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                AppButton(
                  label: 'Edit',
                  variant: AppButtonVariant.outlined,
                  height: 34,
                  onPressed: onEdit,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: product.availableQuantity <= 0
                      ? AppButton(
                          label: 'Restock',
                          variant: AppButtonVariant.secondary,
                          icon: Icons.add_box_outlined,
                          height: 34,
                          onPressed: onEdit,
                        )
                      : AppButton(
                          label: product.isAvailable
                              ? 'Mark OOS'
                              : 'Mark Available',
                          variant: AppButtonVariant.secondary,
                          height: 34,
                          onPressed: onToggle,
                        ),
                ),
                const SizedBox(width: AppSpacing.xs),
                AppIconButton(
                  icon: Icons.delete_outline_rounded,
                  color: AppColors.error,
                  backgroundColor: AppColors.errorSurface,
                  tooltip: 'Delete',
                  size: 34,
                  onPressed: onDelete,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterSidebarButton extends StatelessWidget {
  const _FilterSidebarButton({
    required this.activeCount,
    required this.showLabel,
    required this.onPressed,
  });

  final int activeCount;
  final bool showLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final hasActive = activeCount > 0;
    return Material(
      color: hasActive ? AppColors.primarySurface : AppColors.surface,
      borderRadius: AppRadius.mdAll,
      child: InkWell(
        borderRadius: AppRadius.mdAll,
        onTap: onPressed,
        child: Container(
          height: 48,
          padding: EdgeInsets.symmetric(horizontal: showLabel ? 14 : 12),
          decoration: BoxDecoration(
            borderRadius: AppRadius.mdAll,
            border: Border.all(
              color: hasActive ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.tune_rounded,
                size: 19,
                color: hasActive ? AppColors.primaryDark : AppColors.icon,
              ),
              if (showLabel) ...[
                const SizedBox(width: 6),
                Text(
                  'Filters',
                  style: AppFonts.label.copyWith(
                    color: hasActive
                        ? AppColors.primaryDark
                        : AppColors.textPrimary,
                  ),
                ),
              ],
              if (hasActive) ...[
                const SizedBox(width: 6),
                Container(
                  width: 20,
                  height: 20,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '$activeCount',
                    style: AppFonts.hint.copyWith(
                      fontSize: 11,
                      color: AppColors.textOnPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ProductFilterSidebar extends StatefulWidget {
  const _ProductFilterSidebar({
    required this.categories,
    required this.selectedCategoryId,
    required this.selectedAvailability,
    required this.onApply,
    required this.onClearAll,
  });

  final List<CategoryModel> categories;
  final String? selectedCategoryId;
  final bool? selectedAvailability;
  final void Function(String? categoryId, bool? isAvailable) onApply;
  final VoidCallback onClearAll;

  @override
  State<_ProductFilterSidebar> createState() => _ProductFilterSidebarState();
}

class _ProductFilterSidebarState extends State<_ProductFilterSidebar> {
  String? _categoryId;
  bool? _isAvailable;

  @override
  void initState() {
    super.initState();
    _categoryId = widget.selectedCategoryId;
    _isAvailable = widget.selectedAvailability;
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      width: 320,
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(
          left: Radius.circular(AppRadius.xl),
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.primarySurface,
                      borderRadius: AppRadius.mdAll,
                    ),
                    child: const Icon(
                      Icons.tune_rounded,
                      size: 18,
                      color: AppColors.primaryDark,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text('Filter Products', style: AppFonts.sectionTitle),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, color: AppColors.icon),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              const Divider(height: 1),
              const SizedBox(height: AppSpacing.lg),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppDropdown<String>(
                        label: 'Category',
                        hint: 'All Categories',
                        value: _categoryId,
                        allowClear: true,
                        searchable: true,
                        items: widget.categories
                            .map(
                              (c) => AppDropdownItem(
                                value: c.id,
                                label: c.name,
                              ),
                            )
                            .toList(),
                        onChanged: (v) => setState(() => _categoryId = v),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text('Stock Status', style: AppFonts.label),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: [
                          ChoiceChip(
                            label: const Text('All'),
                            selected: _isAvailable == null,
                            selectedColor: AppColors.primarySurface,
                            onSelected: (_) =>
                                setState(() => _isAvailable = null),
                          ),
                          ChoiceChip(
                            label: const Text('Available'),
                            selected: _isAvailable == true,
                            selectedColor: AppColors.successSurface,
                            onSelected: (_) =>
                                setState(() => _isAvailable = true),
                          ),
                          ChoiceChip(
                            label: const Text('Out of Stock'),
                            selected: _isAvailable == false,
                            selectedColor: AppColors.errorSurface,
                            onSelected: (_) =>
                                setState(() => _isAvailable = false),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              const Divider(height: 1),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: 'Clear All',
                      variant: AppButtonVariant.outlined,
                      onPressed: () {
                        widget.onClearAll();
                        Navigator.of(context).pop();
                      },
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: AppButton(
                      label: 'Apply Filters',
                      onPressed: () {
                        widget.onApply(_categoryId, _isAvailable);
                        Navigator.of(context).pop();
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
