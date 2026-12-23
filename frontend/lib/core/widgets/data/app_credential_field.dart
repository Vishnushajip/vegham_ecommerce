import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';
import '../../theme/app_tokens.dart';
import '../dialogs/app_dialogs.dart';
import '../icons/app_icon.dart';

class AppCredentialField extends StatelessWidget {
  const AppCredentialField({
    super.key,
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(
        left: AppSpacing.md,
        right: AppSpacing.xxs,
        top: AppSpacing.xs,
        bottom: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceSunken,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppFonts.hint),
                const SizedBox(height: 2),
                SelectableText(value, style: AppFonts.label),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Copy $label',
            onPressed: () {
              Clipboard.setData(ClipboardData(text: value));
              AppSnackbar.show(context, '$label copied.', isSuccess: true);
            },
            icon: const AppIcon(AppIcons.copy, size: 18),
          ),
        ],
      ),
    );
  }
}
