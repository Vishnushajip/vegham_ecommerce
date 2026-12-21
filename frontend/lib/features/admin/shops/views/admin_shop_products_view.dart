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
    if (pos.pixels >= pos.maxScrollExtent * AppConfig.paginationPrefetchThreshold) {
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
      appBar: AppBar(title: Text('${widget.shop.shopName} — Products')),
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
                    : ListView.separated(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(AppSpacing.md),
                        itemCount: _items.length + (_isLoadingMore ? 1 : 0),
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: AppSpacing.sm),
                        itemBuilder: (context, index) {
                          if (index >= _items.length) {
                            return const AppPaginationLoader();
                          }
                          final p = _items[index];
                          return Card(
                            child: Padding(
                              padding: const EdgeInsets.all(AppSpacing.md),
                              child: Row(
                                children: [
                                  AppCachedImage(
                                    storagePath: p.imagePath,
                                    width: 56,
                                    height: 56,
                                    placeholderIcon: Icons.shopping_bag_outlined,
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(p.name, style: AppFonts.heading),
                                        Text(
                                          '₹${p.offerPrice ?? p.sellingPrice} / ${p.unit} • Qty: ${p.availableQuantity}',
                                          style: AppFonts.bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  AppStatusBadge(
                                    label: p.isOutOfStock
                                        ? 'Out of Stock'
                                        : 'Available',
                                    tone: p.isOutOfStock
                                        ? AppBadgeTone.error
                                        : AppBadgeTone.success,
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
      ),
    );
  }
}
