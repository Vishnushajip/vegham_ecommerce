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
import '../../../../core/widgets/data/app_data_table.dart';
import '../../../../core/widgets/layouts/app_layout_widgets.dart';
import '../../../../core/widgets/loaders/app_loading.dart';
import '../../../../core/widgets/motion/app_fade_in.dart';
import '../../../../core/widgets/states/app_states.dart';
import '../../../shared/models/domain_models.dart';
import '../../../shop/products/repositories/product_repository.dart';
import '../../../../core/errors/app_exception.dart';

import '../../../../core/widgets/icons/app_icon.dart';

class AdminShopProductsView extends ConsumerStatefulWidget {
  const AdminShopProductsView({
    super.key,
    this.shop,
    required this.shopId,
    this.embedded = false,
  });

  final ShopModel? shop;
  final String shopId;
  final bool embedded;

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
      final page = await ref
          .read(productRepositoryProvider)
          .fetchProducts(
            shopId: widget.shopId,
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
        _error = AppException.describe(e);
        _isLoading = false;
        _isLoadingMore = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final shop = widget.shop;
    final isMobile = AppBreakpoints.isMobile(context);

    final body = LayoutBuilder(
      builder: (context, constraints) {
        final tableFits = AppBreakpoints.canShowDataTable(
          context,
          constraints.maxWidth,
        );
        return AppRefreshIndicator(
          onRefresh: () => _fetch(reset: true),
          child: SingleChildScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            child: AppContentContainer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      AppIconButton(
                        icon: AppIcons.back,
                        tooltip: 'Back to shop',
                        onPressed: () => context.go(
                          '/admin/shops/${widget.shopId}',
                          extra: widget.shop,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              shop?.shopName ?? 'Products',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppFonts.title,
                            ),
                            if (shop != null)
                              Text(
                                '${shop.deliveryZone} • ${shop.address}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppFonts.note,
                              ),
                          ],
                        ),
                      ),
                      if (!isMobile && !_isLoading && _items.isNotEmpty)
                        Text(
                          '${_items.length}${_hasMore ? '+' : ''} products',
                          style: AppFonts.note,
                        ),
                    ],
                  ),
                  SizedBox(height: isMobile ? AppSpacing.sm : AppSpacing.md),
                  if (_isLoading)
                    AppSkeletonCards(
                      count: 6,
                      height: tableFits ? 56 : 96,
                      minItemWidth: tableFits ? 900 : 300,
                    )
                  else if (_error != null)
                    AppError(
                      message: _error!,
                      onRetry: () => _fetch(reset: true),
                    )
                  else if (_items.isEmpty)
                    const AppEmpty(
                      title: 'No products yet',
                      message: 'This shop has not listed any products.',
                      icon: AppIcons.products,
                    )
                  else
                    AppFadeIn(
                      child: tableFits
                          ? _ProductsTable(products: _items)
                          : AppResponsiveGrid(
                              minItemWidth: 300,
                              maxColumns: 3,
                              children: [
                                for (final p in _items)
                                  _AdminProductCard(product: p),
                              ],
                            ),
                    ),
                  if (_isLoadingMore) const AppPaginationLoader(),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (widget.embedded) return body;

    return Scaffold(backgroundColor: AppColors.background, body: body);
  }
}

(String, AppBadgeTone) _stockStatus(ProductModel p) {
  if (!p.isAvailable) return ('Hidden', AppBadgeTone.neutral);
  if (p.availableQuantity <= 0) return ('Out of stock', AppBadgeTone.error);
  return ('Available', AppBadgeTone.success);
}

class _Price extends StatelessWidget {
  const _Price({required this.product});

  final ProductModel product;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          AppFormatters.price(product.offerPrice ?? product.sellingPrice),
          style: AppFonts.label,
        ),
        if (product.hasOffer) ...[
          const SizedBox(width: 6),
          Text(
            AppFormatters.price(product.sellingPrice),
            style: AppFonts.hint.copyWith(
              decoration: TextDecoration.lineThrough,
            ),
          ),
        ],
        Text(' / ${product.unit}', style: AppFonts.hint),
      ],
    );
  }
}

class _ProductsTable extends StatelessWidget {
  const _ProductsTable({required this.products});

  final List<ProductModel> products;

  @override
  Widget build(BuildContext context) {
    return AppDataTable(
      rowHeight: 60,
      columns: const [
        AppTableColumn('Product'),
        AppTableColumn('Price'),
        AppTableColumn('Stock', numeric: true),
        AppTableColumn('Status'),
      ],
      rows: [
        for (final p in products)
          DataRow(
            cells: [
              DataCell(
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ClipRRect(
                      borderRadius: AppRadius.smAll,
                      child: AppCachedImage(
                        storagePath: p.imagePath,
                        width: 40,
                        height: 40,
                        placeholderIcon: AppIcons.purchases,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 360),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppFonts.label,
                          ),
                          if (p.description.isNotEmpty)
                            Text(
                              p.description,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppFonts.hint,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              DataCell(_Price(product: p)),
              DataCell(
                Text(
                  AppFormatters.quantity(p.availableQuantity),
                  style: AppFonts.note,
                ),
              ),
              DataCell(
                AppStatusBadge(
                  label: _stockStatus(p).$1,
                  tone: _stockStatus(p).$2,
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _AdminProductCard extends StatelessWidget {
  const _AdminProductCard({required this.product});

  final ProductModel product;

  @override
  Widget build(BuildContext context) {
    final (label, tone) = _stockStatus(product);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: AppRadius.mdAll,
            child: AppCachedImage(
              storagePath: product.imagePath,
              width: 64,
              height: 64,
              placeholderIcon: AppIcons.purchases,
            ),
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
                  style: AppFonts.label,
                ),
                const SizedBox(height: 2),
                _Price(product: product),
                const SizedBox(height: 6),
                Row(
                  children: [
                    AppStatusBadge(label: label, tone: tone),
                    const Spacer(),
                    Text(
                      '${AppFormatters.quantity(product.availableQuantity)} in stock',
                      style: AppFonts.hint,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
