import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/responsive/app_breakpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/buttons/app_button.dart';
import '../../../core/widgets/data/app_data_table.dart';
import '../../../core/widgets/inputs/app_text_field.dart';
import '../../../core/widgets/layouts/app_layout_widgets.dart';
import '../../../core/widgets/loaders/app_loading.dart';
import '../../../core/widgets/motion/app_fade_in.dart';
import '../../../core/widgets/states/app_states.dart';
import 'repositories/orders_repository.dart';
import 'widgets/order_widgets.dart';
import '../../../core/errors/app_exception.dart';

import '../../../core/widgets/icons/app_icon.dart';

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
    final width = MediaQuery.sizeOf(context).width;
    final isMobile = width < AppBreakpoints.tabletMin;
    final loadedTotal = _orders.fold<double>(0, (s, o) => s + o.totalAmount);

    return LayoutBuilder(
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
                  AppPageHeader(
                    title: 'Purchases',
                    subtitle: 'Every order placed at your shop',
                    icon: AppIcons.purchases,
                    tone: AppTone.amber,
                    inlineTrailingOnMobile: true,
                    trailing: AppIconButton(
                      icon: AppIcons.refresh,
                      tooltip: 'Refresh',
                      onPressed: () => _fetch(reset: true),
                    ),
                  ),
                  SizedBox(height: isMobile ? AppSpacing.sm : AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: AppSearchField(
                            hint: 'Search by order number',
                            maxWidth: isMobile ? null : 360,
                            onChanged: (q) {
                              _query = q.trim();
                              _fetch(reset: true);
                            },
                          ),
                        ),
                      ),
                      if (!isMobile && _orders.isNotEmpty) ...[
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          '${_orders.length}${_hasMore ? '+' : ''} purchases • ${AppFormatters.price(loadedTotal)}',
                          style: AppFonts.note,
                        ),
                      ],
                    ],
                  ),
                  SizedBox(height: isMobile ? AppSpacing.sm : AppSpacing.md),
                  if (_isLoading)
                    AppSkeletonCards(
                      count: 6,
                      height: tableFits ? 56 : 84,
                      minItemWidth: 900,
                    )
                  else if (_error != null)
                    AppError(
                      message: _error!,
                      onRetry: () => _fetch(reset: true),
                    )
                  else if (_orders.isEmpty)
                    AppEmpty(
                      title: _query.isEmpty
                          ? 'No purchases yet'
                          : 'No order found',
                      message: _query.isEmpty
                          ? 'Purchases appear here as soon as customers buy.'
                          : 'Check the order number and try again.',
                      icon: _query.isEmpty
                          ? AppIcons.receipt
                          : AppIcons.noResults,
                    )
                  else
                    AppFadeIn(
                      child: tableFits
                          ? _OrdersTable(orders: _orders)
                          : Column(
                              children: [
                                for (final order in _orders)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      bottom: AppSpacing.xs,
                                    ),
                                    child: OrderTile(
                                      order: order,
                                      onTap: () =>
                                          showOrderDetail(context, order),
                                    ),
                                  ),
                              ],
                            ),
                    ),
                  if (_isLoadingMore)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                      child: AppLoading(mode: AppLoadingMode.pagination),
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

class _OrdersTable extends StatelessWidget {
  const _OrdersTable({required this.orders});

  final List<OrderModel> orders;

  @override
  Widget build(BuildContext context) {
    return AppDataTable(
      rowHeight: 60,
      columns: const [
        AppTableColumn('Order'),
        AppTableColumn('Customer'),
        AppTableColumn('Items'),
        AppTableColumn('Date'),
        AppTableColumn('Payment'),
        AppTableColumn('Points', numeric: true),
        AppTableColumn('Total', numeric: true),
      ],
      rows: [
        for (final order in orders)
          DataRow(
            onSelectChanged: (_) => showOrderDetail(context, order),
            cells: [
              DataCell(Text(order.orderNumber, style: AppFonts.label)),
              DataCell(Text(order.customerName, style: AppFonts.text)),
              DataCell(
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 260),
                  child: Text(
                    order.itemsSummary,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.note,
                  ),
                ),
              ),
              DataCell(
                Text(
                  AppFormatters.dateTime(order.placedAt),
                  style: AppFonts.note,
                ),
              ),
              DataCell(
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppIcon(
                      paymentIcon(order.paymentMethod),
                      size: 16,
                      color: AppColors.icon,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      paymentLabel(order.paymentMethod),
                      style: AppFonts.note,
                    ),
                  ],
                ),
              ),
              DataCell(
                Text(
                  '+${order.pointsEarned}',
                  style: AppFonts.note.copyWith(color: AppColors.success),
                ),
              ),
              DataCell(
                Text(
                  AppFormatters.price(order.totalAmount),
                  style: AppFonts.label,
                ),
              ),
            ],
          ),
      ],
    );
  }
}
