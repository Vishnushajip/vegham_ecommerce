import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/config/app_config.dart';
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
import '../../../../services/connectivity/connectivity_service.dart';
import '../../../auth/viewmodels/auth_viewmodel.dart';
import '../../../shared/models/domain_models.dart';
import '../../../shared/repositories/category_repository.dart';
import '../viewmodels/products_viewmodel.dart';
import 'product_form_dialog.dart';

class ShopProductsView extends ConsumerStatefulWidget {
  const ShopProductsView({super.key, required this.shop});

  final ShopModel shop;

  @override
  ConsumerState<ShopProductsView> createState() => _ShopProductsViewState();
}

class _ShopProductsViewState extends ConsumerState<ShopProductsView> {
  final _scrollController = ScrollController();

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

  Future<void> _persist(
    ProductDraft? draft, {
    ProductModel? existing,
    required String successMessage,
  }) async {
    if (draft == null || !mounted) return;
    final messengerContext = context;
    try {
      await ref
          .read(shopProductsProvider.notifier)
          .saveProduct(existing: existing, draft: draft);
      if (messengerContext.mounted) {
        AppSnackbar.show(messengerContext, successMessage, isSuccess: true);
      }
    } catch (e) {
      if (messengerContext.mounted) {
        AppSnackbar.show(messengerContext, e.toString(), isError: true);
      }
    }
  }

  Future<void> _handleAdd() async {
    final draft = await ProductFormDialog.show(context);
    await _persist(draft, successMessage: 'Product added.');
  }

  Future<void> _handleEdit(ProductModel product) async {
    final draft =
        await ProductFormDialog.show(context, existingProduct: product);
    await _persist(draft, existing: product, successMessage: 'Product updated.');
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
    final categories = (ref.watch(categoriesProvider).valueOrNull ?? [])
        .where((c) => c.type == 'PRODUCT' || c.type == 'BOTH')
        .toList();
    final categoryNames = {for (final c in categories) c.id: c.name};

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.shop.shopName, style: AppFonts.heading),
            Text(widget.shop.deliveryZone, style: AppFonts.caption),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => ref.read(shopProductsProvider.notifier).refresh(),
            icon: const Icon(Icons.refresh_rounded, color: AppColors.icon),
          ),
          IconButton(
            tooltip: 'Logout',
            onPressed: () => ref.read(authProvider.notifier).logout(),
            icon: const Icon(Icons.logout_rounded, color: AppColors.icon),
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
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: AppRadius.lgAll,
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            AppCachedImage(
                              storagePath: widget.shop.photographPath,
                              width: 54,
                              height: 54,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.shop.shopName,
                                    style: AppFonts.heading,
                                  ),
                                  Text(
                                    '${widget.shop.deliveryZone} • ${widget.shop.address}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppFonts.caption,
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
                      AppPageHeader(
                        title: 'Products',
                        subtitle: 'Manage pricing, stock, and availability.',
                        trailing: AppButton(
                          label: 'Add Product',
                          icon: Icons.add_rounded,
                          onPressed: _handleAdd,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.sm,
                            children: [
                              AppSearchField(
                                hint: 'Search products...',
                                onChanged: (q) => ref
                                    .read(shopProductsProvider.notifier)
                                    .setSearch(q),
                              ),
                              AppDropdown<String>(
                                hint: 'All Categories',
                                value: state.categoryId,
                                allowClear: true,
                                searchable: true,
                                items: categories
                                    .map(
                                      (c) => AppDropdownItem(
                                        value: c.id,
                                        label: c.name,
                                      ),
                                    )
                                    .toList(),
                                onChanged: (v) => ref
                                    .read(shopProductsProvider.notifier)
                                    .setCategory(v),
                              ),
                              AppDropdown<bool>(
                                hint: 'All Stock',
                                value: state.isAvailable,
                                allowClear: true,
                                items: const [
                                  AppDropdownItem(
                                    value: true,
                                    label: 'Available',
                                  ),
                                  AppDropdownItem(
                                    value: false,
                                    label: 'Out of Stock',
                                  ),
                                ],
                                onChanged: (v) => ref
                                    .read(shopProductsProvider.notifier)
                                    .setAvailability(v),
                              ),
                            ],
                          ),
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
                      Text(categoryName, style: AppFonts.caption),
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
                  '₹${product.offerPrice ?? product.sellingPrice}',
                  style: AppFonts.sectionTitle.copyWith(
                    color: AppColors.primary,
                  ),
                ),
                if (product.hasOffer) ...[
                  const SizedBox(width: 6),
                  Text(
                    '₹${product.sellingPrice}',
                    style: AppFonts.bodySmall.copyWith(
                      decoration: TextDecoration.lineThrough,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
                Text(' / ${product.unit}', style: AppFonts.caption),
                const Spacer(),
                Text(
                  'Qty: ${product.availableQuantity}',
                  style: AppFonts.caption,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              product.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppFonts.bodySmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                AppButton(
                  label: 'Edit',
                  variant: AppButtonVariant.outlined,
                  height: 34,
                  onPressed: onEdit,
                ),
                AppButton(
                  label: product.isAvailable ? 'Mark OOS' : 'Mark Available',
                  variant: AppButtonVariant.secondary,
                  height: 34,
                  onPressed: onToggle,
                ),
                AppIconButton(
                  icon: Icons.delete_outline_rounded,
                  color: AppColors.error,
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
