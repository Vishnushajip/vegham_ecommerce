import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/responsive/app_breakpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/inputs/app_text_field.dart';
import '../../../core/widgets/layouts/app_layout_widgets.dart';
import '../../../core/widgets/loaders/app_loading.dart';
import '../../../core/widgets/states/app_states.dart';
import 'repositories/orders_repository.dart';
import 'widgets/order_widgets.dart';
import '../../../core/errors/app_exception.dart';

class ShopOrdersView extends ConsumerStatefulWidget {
  const ShopOrdersView({super.key});

  @override
  ConsumerState<ShopOrdersView> createState() => _ShopOrdersViewState();
}

class _ShopOrdersViewState extends ConsumerState<ShopOrdersView> {
  static const double _prefetchThreshold = 0.8;

  final ScrollController _scrollController = ScrollController();
  final List<OrderModel> _orders = [];
  String? _nextCursor;
  bool _hasMore = false;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _error;
  String _query = '';
  int _requestToken = 0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _fetch(reset: true);
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients || _query.isNotEmpty) return;
    final position = _scrollController.position;
    if (position.maxScrollExtent <= 0) return;
    if (position.pixels / position.maxScrollExtent >= _prefetchThreshold) {
      _fetch(reset: false);
    }
  }

  Future<void> _fetch({required bool reset}) async {
    if (!reset && (_isLoadingMore || _isLoading || !_hasMore)) return;
    final token = ++_requestToken;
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
          .read(ordersRepositoryProvider)
          .fetchOrders(
            orderNumber: _query,
            cursor: reset ? null : _nextCursor,
            limit: 20,
          );
      if (!mounted || token != _requestToken) return;
      setState(() {
        if (reset) {
          _orders
            ..clear()
            ..addAll(page.items);
        } else {
          final ids = _orders.map((o) => o.id).toSet();
          _orders.addAll(page.items.where((o) => !ids.contains(o.id)));
        }
        _nextCursor = page.nextCursor;
        _hasMore = page.hasMore;
        _isLoading = false;
        _isLoadingMore = false;
      });
    } catch (e) {
      if (!mounted || token != _requestToken) return;
      setState(() {
        _error = AppException.describe(e);
        _isLoading = false;
        _isLoadingMore = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = AppBreakpoints.isMobile(context);
    final loadedTotal = _orders.fold<double>(0, (s, o) => s + o.totalAmount);

    return AppRefreshIndicator(
      onRefresh: () => _fetch(reset: true),
      child: SingleChildScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        child: AppContentContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AppPageHeader(
                title: 'Purchases',
                subtitle: 'Every customer purchase, newest first. Open an order to see its items, payment and points.',
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: isMobile ? double.infinity : 340,
                    child: AppSearchField(
                      hint: 'Find order by number, e.g. ORD-1042',
                      maxWidth: isMobile ? null : 340,
                      onChanged: (q) {
                        _query = q.trim();
                        _fetch(reset: true);
                      },
                    ),
                  ),
                  if (_orders.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primarySurface,
                        borderRadius: AppRadius.pillAll,
                      ),
                      child: Text(
                        '${_orders.length}${_hasMore ? '+' : ''} purchases • ${AppFormatters.price(loadedTotal)}',
                        style: AppFonts.note.copyWith(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              if (_isLoading)
                const AppLoading(label: 'Loading purchases...')
              else if (_error != null)
                AppError(message: _error!, onRetry: () => _fetch(reset: true))
              else if (_orders.isEmpty)
                AppEmpty(
                  title: _query.isEmpty ? 'No purchases yet' : 'No order found',
                  message: _query.isEmpty
                      ? 'Customer purchases will appear here as soon as they are placed.'
                      : 'Check the order number and try again.',
                  icon: Icons.receipt_long_outlined,
                )
              else
                _OrdersList(orders: _orders, showMoreLoader: _isLoadingMore),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrdersList extends StatelessWidget {
  const _OrdersList({required this.orders, required this.showMoreLoader});

  final List<OrderModel> orders;
  final bool showMoreLoader;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1000 ? 2 : 1;
        const spacing = AppSpacing.sm;
        final width =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        return Column(
          children: [
            Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                for (final order in orders)
                  SizedBox(
                    width: width,
                    child: OrderTile(
                      order: order,
                      onTap: () => showOrderDetail(context, order),
                    ),
                  ),
              ],
            ),
            if (showMoreLoader)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: AppLoading(mode: AppLoadingMode.pagination),
              ),
          ],
        );
      },
    );
  }
}
