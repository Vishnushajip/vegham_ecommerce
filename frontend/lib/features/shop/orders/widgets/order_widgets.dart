import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_fonts.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/dialogs/app_dialogs.dart';
import '../../../../core/widgets/states/app_states.dart';
import '../repositories/orders_repository.dart';

import '../../../../core/widgets/icons/app_icon.dart';

AppIconData paymentIcon(String method) {
  return switch (method) {
    'UPI' => AppIcons.qrCode,
    'CARD' => AppIcons.card,
    _ => AppIcons.cash,
  };
}

String paymentLabel(String method) {
  return switch (method) {
    'UPI' => 'UPI',
    'CARD' => 'Card',
    _ => 'Cash',
  };
}

Color paymentColor(String method) {
  return switch (method) {
    'UPI' => AppColors.primary,
    'CARD' => AppColors.info,
    _ => AppColors.accent,
  };
}

class OrderTile extends StatelessWidget {
  const OrderTile({
    super.key,
    required this.order,
    required this.onTap,
    this.showCustomer = true,
    this.outlined = true,
  });

  final OrderModel order;
  final VoidCallback onTap;
  final bool showCustomer;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: AppRadius.lgAll,
      child: InkWell(
        borderRadius: AppRadius.lgAll,
        onTap: onTap,
        child: Container(
          padding: outlined
              ? const EdgeInsets.all(AppSpacing.md)
              : const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs,
                  vertical: AppSpacing.sm,
                ),
          decoration: BoxDecoration(
            borderRadius: AppRadius.lgAll,
            border: outlined ? Border.all(color: AppColors.border) : null,
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.primarySurface,
                  borderRadius: AppRadius.mdAll,
                ),
                child: AppIcon(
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
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.hint,
                    ),
                    Text(
                      '${AppFormatters.relative(order.placedAt)} • ${paymentLabel(order.paymentMethod)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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
                    style: AppFonts.label.copyWith(fontSize: 15),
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
  final completed = order.status == 'COMPLETED';
  return AppDialog.show<void>(
    context: context,
    title: order.orderNumber,
    maxWidth: 520,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: AppColors.primarySurface,
              child: Text(
                order.customerName.isNotEmpty
                    ? order.customerName[0].toUpperCase()
                    : '?',
                style: AppFonts.label.copyWith(color: AppColors.primary),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(order.customerName, style: AppFonts.label),
                  Text(
                    AppFormatters.dateTime(order.placedAt),
                    style: AppFonts.hint,
                  ),
                ],
              ),
            ),
            AppStatusBadge(
              label: completed ? 'Completed' : order.status,
              tone: completed ? AppBadgeTone.success : AppBadgeTone.warning,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Text('Items', style: AppFonts.hint),
        const SizedBox(height: AppSpacing.xs),
        if (order.items.isEmpty)
          Text(
            order.itemsSummary.isEmpty
                ? 'Item details were not recorded for this order.'
                : order.itemsSummary,
            style: AppFonts.text,
          ),
        for (var i = 0; i < order.items.length; i++) ...[
          if (i > 0) const Divider(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(order.items[i].name, style: AppFonts.text),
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
        ],
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            color: AppColors.surfaceMuted,
            borderRadius: AppRadius.mdAll,
          ),
          child: Column(
            children: [
              _SummaryLine(
                label: 'Paid by',
                value: paymentLabel(order.paymentMethod),
                icon: paymentIcon(order.paymentMethod),
              ),
              const SizedBox(height: 6),
              _SummaryLine(
                label: 'Points earned',
                value: '+${order.pointsEarned}',
                valueColor: AppColors.success,
              ),
              const Divider(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(child: Text('Total', style: AppFonts.label)),
                  Text(
                    AppFormatters.price(order.totalAmount),
                    style: AppFonts.sectionTitle.copyWith(
                      color: AppColors.primaryDark,
                    ),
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

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({
    required this.label,
    required this.value,
    this.icon,
    this.valueColor,
  });

  final String label;
  final String value;
  final AppIconData? icon;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label, style: AppFonts.note)),
        if (icon != null) ...[
          AppIcon(icon!, size: 16),
          const SizedBox(width: 6),
        ],
        Text(value, style: AppFonts.label.copyWith(color: valueColor)),
      ],
    );
  }
}
