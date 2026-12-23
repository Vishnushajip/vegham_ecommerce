import 'package:flutter/material.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/widgets/states/app_states.dart';

class ShopStatusBadges extends StatelessWidget {
  const ShopStatusBadges({
    super.key,
    required this.status,
    required this.isActive,
  });

  final ShopApprovalStatus status;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final tone = switch (status) {
      ShopApprovalStatus.approved => AppBadgeTone.success,
      ShopApprovalStatus.pending => AppBadgeTone.warning,
      ShopApprovalStatus.rejected => AppBadgeTone.error,
    };
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: [
        AppStatusBadge(label: status.label, tone: tone),
        if (status == ShopApprovalStatus.approved)
          AppStatusBadge(
            label: isActive ? 'Active' : 'Inactive',
            tone: isActive ? AppBadgeTone.info : AppBadgeTone.neutral,
          ),
      ],
    );
  }
}
