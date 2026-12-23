import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/responsive/app_breakpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/buttons/app_button.dart';
import '../../../core/widgets/data/app_data_table.dart';
import '../../../core/widgets/dialogs/app_dialogs.dart';
import '../../../core/widgets/inputs/app_segmented_control.dart';
import '../../../core/widgets/inputs/app_text_field.dart';
import '../../../core/widgets/layouts/app_layout_widgets.dart';
import '../../../core/widgets/loaders/app_loading.dart';
import '../../../core/widgets/motion/app_fade_in.dart';
import '../../../core/widgets/states/app_states.dart';
import '../orders/repositories/orders_repository.dart';
import '../orders/widgets/order_widgets.dart';
import 'repositories/customers_repository.dart';
import '../../../core/errors/app_exception.dart';

import '../../../core/widgets/icons/app_icon.dart';

class ShopCustomersView extends ConsumerStatefulWidget {
  const ShopCustomersView({super.key});

  @override
  ConsumerState<ShopCustomersView> createState() => _ShopCustomersViewState();
}

class _ShopCustomersViewState extends ConsumerState<ShopCustomersView> {
  static const _prefetchThreshold = 0.8;

  final ScrollController _scrollController = ScrollController();
  final List<CustomerModel> _items = [];
  String? _nextCursor;
  bool _hasMore = false;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _error;
  String _query = '';
  bool? _onlineFilter;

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
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.maxScrollExtent <= 0) return;
    if (position.pixels / position.maxScrollExtent >= _prefetchThreshold) {
      _fetch(reset: false);
    }
  }

  void _setOnlineFilter(bool? value) {
    if (value == _onlineFilter) return;
    setState(() => _onlineFilter = value);
    _fetch(reset: true);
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
          .read(customersRepositoryProvider)
          .fetchCustomers(
            search: _query,
            isOnline: _onlineFilter,
            cursor: reset ? null : _nextCursor,
            limit: 12,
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

  void _openCustomer(CustomerModel customer) {
    final history = _CustomerHistory(customer: customer);
    if (AppBreakpoints.isMobile(context)) {
      AppBottomSheet.show<void>(
        context: context,
        title: customer.name,
        builder: (_) => history,
      );
    } else {
      AppDialog.show<void>(
        context: context,
        title: customer.name,
        maxWidth: 560,
        child: history,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isMobile = width < AppBreakpoints.tabletMin;

    final filter = AppSegmentedControl<bool?>(
      segments: const [
        AppSegment(null, 'All'),
        AppSegment(true, 'Online'),
        AppSegment(false, 'Offline'),
      ],
      selected: _onlineFilter,
      onChanged: _setOnlineFilter,
    );
    final search = AppSearchField(
      hint: 'Search name, username or phone',
      maxWidth: isMobile ? null : 360,
      onChanged: (q) {
        _query = q.trim();
        _fetch(reset: true);
      },
    );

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
                    title: 'Customers',
                    subtitle: 'People who shop with you and their points',
                    icon: AppIcons.customers,
                    tone: AppTone.sky,
                    inlineTrailingOnMobile: true,
                    trailing: AppIconButton(
                      icon: AppIcons.refresh,
                      tooltip: 'Refresh',
                      onPressed: () => _fetch(reset: true),
                    ),
                  ),
                  SizedBox(height: isMobile ? AppSpacing.sm : AppSpacing.md),
                  if (isMobile) ...[
                    search,
                    const SizedBox(height: AppSpacing.sm),
                    Align(alignment: Alignment.centerLeft, child: filter),
                  ] else
                    Row(
                      children: [
                        Flexible(child: search),
                        const SizedBox(width: AppSpacing.sm),
                        filter,
                        const Spacer(),
                        if (!_isLoading && _items.isNotEmpty)
                          Text(
                            '${_items.length}${_hasMore ? '+' : ''} customers',
                            style: AppFonts.note,
                          ),
                      ],
                    ),
                  SizedBox(height: isMobile ? AppSpacing.sm : AppSpacing.md),
                  if (_isLoading)
                    AppSkeletonCards(
                      count: 6,
                      height: tableFits ? 56 : 120,
                      minItemWidth: tableFits ? 900 : 300,
                    )
                  else if (_error != null)
                    AppError(
                      message: _error!,
                      onRetry: () => _fetch(reset: true),
                    )
                  else if (_items.isEmpty)
                    AppEmpty(
                      title: _query.isEmpty && _onlineFilter == null
                          ? 'No customers yet'
                          : 'No customers found',
                      message: _query.isEmpty && _onlineFilter == null
                          ? 'Customers appear here after their first purchase.'
                          : 'Try a different search or status.',
                      icon: AppIcons.customers,
                    )
                  else
                    AppFadeIn(
                      child: tableFits
                          ? _CustomersTable(
                              customers: _items,
                              onOpen: _openCustomer,
                            )
                          : AppResponsiveGrid(
                              minItemWidth: 300,
                              children: [
                                for (final customer in _items)
                                  _CustomerCard(
                                    customer: customer,
                                    onTap: () => _openCustomer(customer),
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

class _CustomerAvatar extends StatelessWidget {
  const _CustomerAvatar({required this.customer, this.radius = 18});

  final CustomerModel customer;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        CircleAvatar(
          radius: radius,
          backgroundColor: AppColors.primarySurface,
          child: Text(
            customer.name.isNotEmpty ? customer.name[0].toUpperCase() : 'C',
            style: AppFonts.label.copyWith(color: AppColors.primary),
          ),
        ),
        if (customer.isOnline)
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: AppColors.success,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.surface, width: 2),
              ),
            ),
          ),
      ],
    );
  }
}

String _activity(CustomerModel c) => c.isOnline
    ? 'Active now'
    : 'Active ${AppFormatters.relative(c.lastActive)}';

class _CustomersTable extends StatelessWidget {
  const _CustomersTable({required this.customers, required this.onOpen});

  final List<CustomerModel> customers;
  final ValueChanged<CustomerModel> onOpen;

  @override
  Widget build(BuildContext context) {
    return AppDataTable(
      rowHeight: 60,
      columns: const [
        AppTableColumn('Customer'),
        AppTableColumn('Phone'),
        AppTableColumn('Last active'),
        AppTableColumn('Orders', numeric: true),
        AppTableColumn('Points', numeric: true),
        AppTableColumn('Total spent', numeric: true),
      ],
      rows: [
        for (final c in customers)
          DataRow(
            onSelectChanged: (_) => onOpen(c),
            cells: [
              DataCell(
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _CustomerAvatar(customer: c),
                    const SizedBox(width: AppSpacing.sm),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(c.name, style: AppFonts.label),
                        Text('@${c.username}', style: AppFonts.hint),
                      ],
                    ),
                  ],
                ),
              ),
              DataCell(Text(c.phone, style: AppFonts.note)),
              DataCell(
                Text(
                  _activity(c),
                  style: AppFonts.note.copyWith(
                    color: c.isOnline ? AppColors.success : null,
                  ),
                ),
              ),
              DataCell(
                Text(AppFormatters.count(c.ordersCount), style: AppFonts.note),
              ),
              DataCell(
                Text(
                  AppFormatters.count(c.loyaltyPoints),
                  style: AppFonts.note,
                ),
              ),
              DataCell(
                Text(AppFormatters.price(c.totalSpent), style: AppFonts.label),
              ),
            ],
          ),
      ],
    );
  }
}

class _CustomerCard extends StatelessWidget {
  const _CustomerCard({required this.customer, required this.onTap});

  final CustomerModel customer;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = customer;
    return Material(
      color: AppColors.surface,
      borderRadius: AppRadius.lgAll,
      child: InkWell(
        borderRadius: AppRadius.lgAll,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: AppRadius.lgAll,
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _CustomerAvatar(customer: c, radius: 20),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppFonts.label,
                        ),
                        Text(
                          '${c.phone} • ${_activity(c)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppFonts.hint,
                        ),
                      ],
                    ),
                  ),
                  const AppIcon(
                    AppIcons.chevronRight,
                    color: AppColors.icon,
                    size: 20,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  _Figure(
                    label: 'Spent',
                    value: AppFormatters.price(c.totalSpent),
                  ),
                  _Figure(
                    label: 'Orders',
                    value: AppFormatters.count(c.ordersCount),
                  ),
                  _Figure(
                    label: 'Points',
                    value: AppFormatters.count(c.loyaltyPoints),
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

class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppFonts.hint),
          const SizedBox(height: 2),
          Text(value, style: AppFonts.label),
        ],
      ),
    );
  }
}

class _CustomerHistory extends ConsumerStatefulWidget {
  const _CustomerHistory({required this.customer});

  final CustomerModel customer;

  @override
  ConsumerState<_CustomerHistory> createState() => _CustomerHistoryState();
}

class _CustomerHistoryState extends ConsumerState<_CustomerHistory> {
  final List<OrderModel> _orders = [];
  String? _nextCursor;
  bool _hasMore = false;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load(reset: true);
  }

  Future<void> _load({required bool reset}) async {
    if (!reset && (_loadingMore || !_hasMore)) return;
    setState(() {
      if (reset) {
        _loading = true;
        _error = null;
      } else {
        _loadingMore = true;
      }
    });
    try {
      final page = await ref
          .read(ordersRepositoryProvider)
          .fetchOrders(
            customerId: widget.customer.id,
            cursor: reset ? null : _nextCursor,
            limit: 8,
          );
      if (!mounted) return;
      setState(() {
        if (reset) {
          _orders
            ..clear()
            ..addAll(page.items);
        } else {
          final ids = _orders.map((e) => e.id).toSet();
          _orders.addAll(page.items.where((e) => !ids.contains(e.id)));
        }
        _nextCursor = page.nextCursor;
        _hasMore = page.hasMore;
        _loading = false;
        _loadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = AppException.describe(e);
        _loading = false;
        _loadingMore = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.customer;
    final contact = [
      '@${c.username}',
      c.phone,
      if (c.email.isNotEmpty) c.email,
    ].join(' • ');

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            _CustomerAvatar(customer: c, radius: 22),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(contact, style: AppFonts.note),
                  Text(
                    '${_activity(c)} • Customer since ${AppFormatters.date(c.joined)}',
                    style: AppFonts.hint,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.surfaceMuted,
            borderRadius: AppRadius.mdAll,
          ),
          child: Row(
            children: [
              _Figure(
                label: 'Total spent',
                value: AppFormatters.price(c.totalSpent),
              ),
              _Figure(
                label: 'Orders',
                value: AppFormatters.count(c.ordersCount),
              ),
              _Figure(
                label: 'Points',
                value: AppFormatters.count(c.loyaltyPoints),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text('Purchase history', style: AppFonts.label),
        const SizedBox(height: AppSpacing.xs),
        if (_loading)
          const AppSkeletonCards(count: 3, height: 64, minItemWidth: 600)
        else if (_error != null)
          AppError(message: _error!, onRetry: () => _load(reset: true))
        else if (_orders.isEmpty)
          const AppEmpty(
            title: 'No purchases yet',
            message: 'Purchases by this customer will show here.',
            icon: AppIcons.receipt,
          )
        else ...[
          for (var i = 0; i < _orders.length; i++) ...[
            if (i > 0) const Divider(height: 1),
            OrderTile(
              order: _orders[i],
              showCustomer: false,
              outlined: false,
              onTap: () => showOrderDetail(context, _orders[i]),
            ),
          ],
          if (_hasMore)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Center(
                child: AppButton(
                  label: 'Show more',
                  variant: AppButtonVariant.ghost,
                  isLoading: _loadingMore,
                  onPressed: () => _load(reset: false),
                ),
              ),
            ),
        ],
      ],
    );
  }
}
