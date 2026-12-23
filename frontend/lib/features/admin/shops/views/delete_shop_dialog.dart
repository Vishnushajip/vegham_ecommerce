import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_fonts.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/dialogs/app_dialogs.dart';
import '../../../../core/widgets/icons/app_icon.dart';
import '../../../../core/widgets/inputs/app_check_tile.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../../shared/models/domain_models.dart';

typedef DeleteShopRequest = ({String confirmName, bool deleteOwnerAccount});

class DeleteShopDialog extends StatefulWidget {
  const DeleteShopDialog({super.key, required this.shop});

  final ShopModel shop;

  static Future<DeleteShopRequest?> show(
    BuildContext context, {
    required ShopModel shop,
  }) {
    return AppDialog.show<DeleteShopRequest>(
      context: context,
      title: 'Delete shop',
      subtitle: 'This permanently removes ${shop.shopName}.',
      icon: AppIcons.delete,
      tone: AppTone.rose,
      maxWidth: 500,
      child: DeleteShopDialog(shop: shop),
    );
  }

  @override
  State<DeleteShopDialog> createState() => _DeleteShopDialogState();
}

class _DeleteShopDialogState extends State<DeleteShopDialog> {
  final _confirm = TextEditingController();
  bool _deleteOwnerAccount = true;

  @override
  void dispose() {
    _confirm.dispose();
    super.dispose();
  }

  bool get _matches =>
      _confirm.text.trim().toLowerCase() ==
      widget.shop.shopName.trim().toLowerCase();

  @override
  Widget build(BuildContext context) {
    const removed = [
      'Every product and its photos',
      'All customers and their loyalty points',
      'All purchases and sales history',
      'Staff accounts and custom roles',
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            gradient: AppColors.dangerSoftGradient,
            borderRadius: AppRadius.mdAll,
            border: Border.all(color: AppColors.roseBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'This cannot be undone. Deleting the shop also removes:',
                style: AppFonts.label.copyWith(color: AppColors.error),
              ),
              const SizedBox(height: AppSpacing.xs),
              for (final line in removed)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AppIcon(
                        AppIcons.close,
                        size: 14,
                        color: AppColors.error,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(child: Text(line, style: AppFonts.note)),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AppCheckTile(
          title: "Also delete the owner's sign-in account",
          description: _deleteOwnerAccount
              ? '${widget.shop.ownerName} will no longer be able to sign in.'
              : '${widget.shop.ownerName} can still sign in and register a new shop.',
          value: _deleteOwnerAccount,
          onChanged: (value) => setState(() => _deleteOwnerAccount = value),
        ),
        const SizedBox(height: AppSpacing.md),
        Text.rich(
          TextSpan(
            style: AppFonts.note,
            children: [
              const TextSpan(text: 'Type '),
              TextSpan(text: widget.shop.shopName, style: AppFonts.label),
              const TextSpan(text: ' to confirm.'),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        AppTextField(
          controller: _confirm,
          hint: widget.shop.shopName,
          prefixIcon: AppIcons.shop,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: AppSpacing.lg),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: [
            AppButton(
              label: 'Keep shop',
              variant: AppButtonVariant.outlined,
              onPressed: () => Navigator.of(context).pop(),
            ),
            AppButton(
              label: 'Delete permanently',
              icon: AppIcons.delete,
              variant: AppButtonVariant.danger,
              onPressed: _matches
                  ? () => Navigator.of(context).pop((
                      confirmName: _confirm.text.trim(),
                      deleteOwnerAccount: _deleteOwnerAccount,
                    ))
                  : null,
            ),
          ],
        ),
      ],
    );
  }
}
