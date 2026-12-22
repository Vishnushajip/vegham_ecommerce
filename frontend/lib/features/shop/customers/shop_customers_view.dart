import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/responsive/app_breakpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/buttons/app_button.dart';
import '../../../core/widgets/inputs/app_text_field.dart';
import '../../../core/widgets/layouts/app_layout_widgets.dart';
import '../../../core/widgets/loaders/app_loading.dart';
import '../../../core/widgets/states/app_states.dart';
import 'repositories/customers_repository.dart';

class ShopCustomersView extends ConsumerStatefulWidget {
  const ShopCustomersView({super.key});

  @override
  ConsumerState<ShopCustomersView> createState() => _ShopCustomersViewState();
}

class _ShopCustomersViewState extends ConsumerState<ShopCustomersView> {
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
      final page = await ref.read(customersRepositoryProvider).fetchCustomers(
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
        _error = e.toString();
        _isLoading = false;
        _isLoadingMore = false;
      });
    }
  }

  void _openCustomerSheet(CustomerModel customer) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (ctx) => _CustomerOrdersSheet(customer: customer),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = AppBreakpoints.isMobile(context);
    final onlineCount = _items.where((c) => c.isOnline).length;
    final totalPoints = _items.fold<int>(0, (s, c) => s + c.loyaltyPoints);

    return AppRefreshIndicator(
      onRefresh: () => _fetch(reset: true),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: AppContentContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AppPageHeader(
                title: 'Customers',
                subtitle:
                    'Live customer directory, online status, loyalty points, and paginated purchase history.',
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: _MiniStat(
                      label: 'Loaded Customers',
                      value: '${_items.length}',
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _MiniStat(
                      label: 'Online Now',
                      value: '$onlineCount',
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _MiniStat(
                      label: 'Total Points',
                      value: '$totalPoints',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: isMobile ? double.infinity : 340,
                    child: AppSearchField(
                      hint: 'Search name, username, phone...',
                      maxWidth: isMobile ? null : 340,
                      onChanged: (q) {
                        _query = q;
                        _fetch(reset: true);
                      },
                    ),
                  ),
                  ChoiceChip(
                    label: const Text('All'),
                    selected: _onlineFilter == null,
                    onSelected: (_) {
                      setState(() => _onlineFilter = null);
                      _fetch(reset: true);
                    },
                  ),
                  ChoiceChip(
                    label: const Text('Online'),
                    selected: _onlineFilter == true,
                    selectedColor: AppColors.successSurface,
                    onSelected: (_) {
                      setState(() => _onlineFilter = true);
                      _fetch(reset: true);
                    },
                  ),
                  ChoiceChip(
                    label: const Text('Offline'),
                    selected: _onlineFilter == false,
                    onSelected: (_) {
                      setState(() => _onlineFilter = false);
                      _fetch(reset: true);
                    },
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              if (_isLoading)
                const AppLoading(label: 'Loading customers...')
              else if (_error != null)
                AppError(message: _error!, onRetry: () => _fetch(reset: true))
              else if (_items.isEmpty)
                const AppEmpty(
                  title: 'No customers found',
                  message: 'Try clearing your search or status filter.',
                  icon: Icons.people_outline_rounded,
                )
              else
                LayoutBuilder(
                  builder: (context, constraints) {
                    final w = constraints.maxWidth;
                    final cols = w >= 1060
                        ? 3
                        : w >= 660
                            ? 2
                            : 1;
                    const spacing = AppSpacing.md;
                    final cardW = (w - spacing * (cols - 1)) / cols;
                    return Wrap(
                      spacing: spacing,
                      runSpacing: spacing,
                      children: _items
                          .map(
                            (c) => SizedBox(
                              width: cardW,
                              child: InkWell(
                                borderRadius: AppRadius.xlAll,
                                onTap: () => _openCustomerSheet(c),
                                child: Container(
                                  padding: const EdgeInsets.all(AppSpacing.md),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: AppRadius.xlAll,
                                    border: Border.all(color: AppColors.border),
                                    boxShadow: AppColors.softShadow,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          CircleAvatar(
                                            radius: 22,
                                            backgroundColor:
                                                AppColors.primarySurface,
                                            child: Text(
                                              c.name.isNotEmpty
                                                  ? c.name[0].toUpperCase()
                                                  : 'C',
                                              style: AppFonts.heading.copyWith(
                                                color: AppColors.primary,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: AppSpacing.sm),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  c.name,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: AppFonts.heading,
                                                ),
                                                Text(
                                                  '@${c.username}',
                                                  style: AppFonts.hint,
                                                ),
                                              ],
                                            ),
                                          ),
                                          AppStatusBadge(
                                            label: c.isOnline
                                                ? 'Online'
                                                : 'Offline',
                                            tone: c.isOnline
                                                ? AppBadgeTone.success
                                                : AppBadgeTone.neutral,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: AppSpacing.sm),
                                      Text(c.phone, style: AppFonts.note),
                                      const SizedBox(height: AppSpacing.sm),
                                      const Divider(height: 1),
                                      const SizedBox(height: AppSpacing.sm),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            'Spent: ${AppFormatters.price(c.totalSpent)}',
                                            style: AppFonts.label,
                                          ),
                                          AppStatusBadge(
                                            label: '${c.loyaltyPoints} pts',
                                            tone: AppBadgeTone.info,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    );
                  },
                ),
              if (_hasMore) ...[
                const SizedBox(height: AppSpacing.md),
                Center(
                  child: AppButton(
                    label: _isLoadingMore ? 'Loading...' : 'Load more customers',
                    variant: AppButtonVariant.outlined,
                    isLoading: _isLoadingMore,
                    onPressed: () => _fetch(reset: false),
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

class _CustomerOrdersSheet extends ConsumerStatefulWidget {
  const _CustomerOrdersSheet({required this.customer});

  final CustomerModel customer;

  @override
  ConsumerState<_CustomerOrdersSheet> createState() =>
      _CustomerOrdersSheetState();
}

class _CustomerOrdersSheetState extends ConsumerState<_CustomerOrdersSheet> {
  final List<CustomerOrderModel> _orders = [];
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
      final page =
          await ref.read(customersRepositoryProvider).fetchCustomerOrders(
                widget.customer.id,
                cursor: reset ? null : _nextCursor,
                limit: 5,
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
        _error = e.toString();
        _loading = false;
        _loadingMore = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.customer;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: AppColors.primarySurface,
                    child: Text(
                      c.name.isNotEmpty ? c.name[0].toUpperCase() : 'C',
                      style: AppFonts.heading.copyWith(color: AppColors.primary),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(c.name, style: AppFonts.sectionTitle),
                        Text('@${c.username} • ${c.phone}', style: AppFonts.hint),
                      ],
                    ),
                  ),
                  AppStatusBadge(
                    label: c.isOnline ? 'Online' : 'Offline',
                    tone: c.isOnline
                        ? AppBadgeTone.success
                        : AppBadgeTone.neutral,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: _MiniStat(
                      label: 'Total Spent',
                      value: AppFormatters.price(c.totalSpent),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _MiniStat(
                      label: 'Loyalty Points',
                      value: '${c.loyaltyPoints} pts',
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _MiniStat(
                      label: 'Total Orders',
                      value: '${c.ordersCount}',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text('Purchase History', style: AppFonts.label),
              const SizedBox(height: AppSpacing.xs),
              Flexible(
                child: _loading
                    ? const AppLoading(label: 'Loading orders...')
                    : _error != null
                        ? AppError(
                            message: _error!,
                            onRetry: () => _load(reset: true),
                          )
                        : _orders.isEmpty
                            ? const AppEmpty(
                                title: 'No orders yet',
                                message: 'This customer has no purchase history.',
                                icon: Icons.receipt_long_outlined,
                              )
                            : ListView(
                                shrinkWrap: true,
                                children: [
                                  ..._orders.map(
                                    (o) => Container(
                                      margin: const EdgeInsets.only(
                                        bottom: AppSpacing.xs,
                                      ),
                                      padding:
                                          const EdgeInsets.all(AppSpacing.sm),
                                      decoration: BoxDecoration(
                                        color: AppColors.background,
                                        borderRadius: AppRadius.mdAll,
                                        border:
                                            Border.all(color: AppColors.border),
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  '${o.orderNumber} • ${o.createdAt.length >= 10 ? o.createdAt.substring(0, 10) : o.createdAt}',
                                                  style: AppFonts.label,
                                                ),
                                                Text(
                                                  o.itemsSummary,
                                                  style: AppFonts.hint,
                                                ),
                                              ],
                                            ),
                                          ),
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.end,
                                            children: [
                                              Text(
                                                AppFormatters.price(
                                                  o.totalAmount,
                                                ),
                                                style: AppFonts.label.copyWith(
                                                  color: AppColors.primaryDark,
                                                ),
                                              ),
                                              Text(
                                                '+${o.pointsEarned} pts',
                                                style: AppFonts.hint.copyWith(
                                                  color: AppColors.success,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  if (_hasMore)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: AppSpacing.xs,
                                      ),
                                      child: Center(
                                        child: AppButton(
                                          label: _loadingMore
                                              ? 'Loading...'
                                              : 'Load more orders',
                                          variant: AppButtonVariant.outlined,
                                          isLoading: _loadingMore,
                                          onPressed: () => _load(reset: false),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: AppFonts.sectionTitle),
          Text(label, style: AppFonts.hint),
        ],
      ),
    );
  }
}
