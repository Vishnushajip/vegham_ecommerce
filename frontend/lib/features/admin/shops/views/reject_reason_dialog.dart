import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_fonts.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/dialogs/app_dialogs.dart';
import '../../../../core/widgets/icons/app_icon.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';

class RejectReasonDialog extends StatefulWidget {
  const RejectReasonDialog({super.key, required this.shopName});

  final String shopName;

  static Future<String?> show(BuildContext context, String shopName) {
    return AppDialog.show<String>(
      context: context,
      title: 'Reject shop',
      subtitle: 'The owner of $shopName will see this reason.',
      icon: AppIcons.reject,
      tone: AppTone.rose,
      maxWidth: 460,
      child: RejectReasonDialog(shopName: shopName),
    );
  }

  @override
  State<RejectReasonDialog> createState() => _RejectReasonDialogState();
}

class _RejectReasonDialogState extends State<RejectReasonDialog> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Explain what needs to change so the owner can fix it and apply again.',
          style: AppFonts.note.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          controller: _reason,
          label: 'Reason (optional)',
          hint: 'e.g. Storefront photo is unclear',
          maxLines: 3,
        ),
        const SizedBox(height: AppSpacing.lg),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: [
            AppButton(
              label: 'Cancel',
              variant: AppButtonVariant.outlined,
              onPressed: () => Navigator.of(context).pop(),
            ),
            AppButton(
              label: 'Reject',
              icon: AppIcons.reject,
              variant: AppButtonVariant.danger,
              onPressed: () => Navigator.of(context).pop(_reason.text.trim()),
            ),
          ],
        ),
      ],
    );
  }
}
