import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_fonts.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/layouts/app_layout_widgets.dart';
import '../../../../core/widgets/loaders/app_loading.dart';
import '../../../../core/widgets/states/app_states.dart';
import '../../../shared/models/domain_models.dart';
import '../../../shop/products/repositories/product_repository.dart';

class AdminShopProductsView extends ConsumerStatefulWidget {
  const AdminShopProductsView({super.key, required this.shop});

  final ShopModel shop;

  @override
  ConsumerState<AdminShopProductsView> createState() =>
      _AdminShopProductsViewState();
}

class _AdminShopProductsViewState extends ConsumerState<AdminShopProductsView> {
  final _scrollController = ScrollController();
  final List<ProductModel> _items = [];
  String? _nextCursor;
  bool _hasMore = false;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _fetch(reset: true);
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
      _fetch(reset: false);
    }
  }

  Future<void> _fetch({required bool reset}) async {
    if (!reset && (_isLoadingMore || !_hasMore)) return;
    setState(() {
      if (reset) {
        _isLoading = true;
        _error = null;
      } else {
        _isLoadingMore = true;
      }
    });
    try {
      final page = await ref.read(productRepositoryProvider).fetchProducts(
            shopId: widget.shop.id,
            cursor: reset ? null : _nextCursor,
          );
      if (!mounted) return;
      setState(() {
        if (reset) {
          _items
            ..clear()
            ..addAll(page.items);
        } else {
          final ids = _items.map((e) => e.id).toSet();
          _items.addAll(page.items.where((e) => !ids.contains(e.id)));
        }
        _nextCursor = page.nextCursor;
        _hasMore = page.hasMore;
        _isLoading = false;
        _isLoadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
        _isLoadingMore = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${widget.shop.shopName} — Products', style: AppFonts.heading),
            Text(
              '${widget.shop.deliveryZone} • ${widget.shop.address}',
              style: AppFonts.caption,
            ),
          ],
        ),
      ),
      body: AppRefreshIndicator(
        onRefresh: () => _fetch(reset: true),
        child: _isLoading
            ? const AppLoading(label: 'Loading products...')
            : _error != null
                ? AppError(message: _error!, onRetry: () => _fetch(reset: true))
                : _items.isEmpty
                    ? const AppEmpty(
                        title: 'No products yet',
                        message: 'This shop has not listed any products.',
                        icon: Icons.inventory_2_outlined,
                      )
                    : SingleChildScrollView(
                        controller: _scrollController,
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: AppContentContainer(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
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
                                    children: _items
                                        .map(
                                          (p) => SizedBox(
                                            width: cardW,
                                            child: _AdminProductCard(product: p),
                                          ),
                                        )
                                        .toList(),
                                  );
                                },
                              ),
                              if (_isLoadingMore) const AppPaginationLoader(),
                            ],
                          ),
                        ),
                      ),
      ),
    );
  }
}

class _AdminProductCard extends StatelessWidget {
  const _AdminProductCard({required this.product});

  final ProductModel product;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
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
                  width: 68,
                  height: 68,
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
                      const SizedBox(height: 4),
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
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          AppStatusBadge(
                            label: product.isOutOfStock
                                ? 'Out of Stock'
                                : 'Available',
                            tone: product.isOutOfStock
                                ? AppBadgeTone.error
                                : AppBadgeTone.success,
                          ),
                          const Spacer(),
                          Text(
                            'Qty: ${product.availableQuantity}',
                            style: AppFonts.caption,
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
              product.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppFonts.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
