import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_fonts.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/dialogs/app_dialogs.dart';
import '../../../../core/widgets/states/app_states.dart';
import '../repositories/orders_repository.dart';

IconData paymentIcon(String method) {
  return switch (method) {
    'UPI' => Icons.qr_code_2_rounded,
    'CARD' => Icons.credit_card_rounded,
    _ => Icons.payments_outlined,
  };
}

String paymentLabel(String method) {
  return switch (method) {
    'UPI' => 'UPI',
    'CARD' => 'Card',
    _ => 'Cash',
  };
}

class OrderTile extends StatelessWidget {
  const OrderTile({
    super.key,
    required this.order,
    required this.onTap,
    this.showCustomer = true,
  });

  final OrderModel order;
  final VoidCallback onTap;
  final bool showCustomer;

  @override
  Widget build(BuildContext context) {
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
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.primarySurface,
                  borderRadius: AppRadius.mdAll,
                ),
                child: Icon(
                  paymentIcon(order.paymentMethod),
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      showCustomer
                          ? '${order.orderNumber} • ${order.customerName}'
                          : order.orderNumber,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.label,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      order.itemsSummary,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.hint,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${AppFormatters.dateTime(order.placedAt)} • ${paymentLabel(order.paymentMethod)}',
                      style: AppFonts.hint.copyWith(color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    AppFormatters.price(order.totalAmount),
                    style: AppFonts.heading.copyWith(
                      color: AppColors.primaryDark,
                    ),
                  ),
                  Text(
                    '+${order.pointsEarned} pts',
                    style: AppFonts.hint.copyWith(color: AppColors.success),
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

Future<void> showOrderDetail(BuildContext context, OrderModel order) {
  return AppDialog.show<void>(
    context: context,
    title: 'Order ${order.orderNumber}',
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            AppStatusBadge(
              label: order.status == 'COMPLETED' ? 'Completed' : order.status,
              tone: order.status == 'COMPLETED'
                  ? AppBadgeTone.success
                  : AppBadgeTone.warning,
            ),
            AppStatusBadge(
              label: paymentLabel(order.paymentMethod),
              tone: AppBadgeTone.info,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(order.customerName, style: AppFonts.heading),
        Text(AppFormatters.dateTime(order.placedAt), style: AppFonts.hint),
        const SizedBox(height: AppSpacing.md),
        Container(
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: AppRadius.mdAll,
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              if (order.items.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          order.itemsSummary.isEmpty
                              ? 'Item details were not recorded for this order.'
                              : order.itemsSummary,
                          style: AppFonts.label,
                        ),
                      ),
                      Text(
                        AppFormatters.price(order.totalAmount),
                        style: AppFonts.label,
                      ),
                    ],
                  ),
                ),
              for (var i = 0; i < order.items.length; i++) ...[
                if (i > 0) const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(order.items[i].name, style: AppFonts.label),
                            Text(
                              '${AppFormatters.quantity(order.items[i].quantity)} ${order.items[i].unit} × ${AppFormatters.price(order.items[i].unitPrice)}',
                              style: AppFonts.hint,
                            ),
                          ],
                        ),
                      ),
                      Text(
                        AppFormatters.price(order.items[i].lineTotal),
                        style: AppFonts.label,
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Loyalty points earned', style: AppFonts.note),
            Text(
              '+${order.pointsEarned} pts',
              style: AppFonts.label.copyWith(color: AppColors.success),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Total paid', style: AppFonts.heading),
            Text(
              AppFormatters.price(order.totalAmount),
              style: AppFonts.sectionTitle.copyWith(
                color: AppColors.primaryDark,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Align(
          alignment: Alignment.centerRight,
          child: Builder(
            builder: (ctx) => AppButton(
              label: 'Close',
              variant: AppButtonVariant.outlined,
              onPressed: () => Navigator.of(ctx).pop(),
            ),
          ),
        ),
      ],
    ),
  );
}
