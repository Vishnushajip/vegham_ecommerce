import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';
import '../../theme/app_motion.dart';
import '../../theme/app_tokens.dart';
import '../icons/app_icon.dart';

class AppCheckTile extends StatelessWidget {
  const AppCheckTile({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.description,
    this.icon,
    this.enabled = true,
    this.tristate = false,
    this.dense = false,
  });

  final String title;
  final String? description;
  final AppIconData? icon;
  final bool? value;
  final ValueChanged<bool> onChanged;
  final bool enabled;
  final bool tristate;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final highlighted = enabled && value != false;
    return Semantics(
      checked: value == true,
      enabled: enabled,
      label: title,
      child: Material(
        color: highlighted ? AppColors.primarySurface : AppColors.surface,
        borderRadius: AppRadius.mdAll,
        child: InkWell(
          borderRadius: AppRadius.mdAll,
          onTap: enabled ? () => onChanged(!(value ?? false)) : null,
          child: AnimatedContainer(
            duration: AppMotion.of(context, AppMotion.hover),
            padding: EdgeInsets.fromLTRB(
              4,
              dense ? 2 : 6,
              AppSpacing.sm,
              dense ? 2 : 6,
            ),
            decoration: BoxDecoration(
              borderRadius: AppRadius.mdAll,
              border: Border.all(
                color: highlighted
                    ? AppColors.primary.withValues(alpha: 0.35)
                    : AppColors.border,
              ),
            ),
            child: Row(
              children: [
                Checkbox(
                  value: tristate ? value : (value ?? false),
                  tristate: tristate,
                  onChanged: enabled
                      ? (next) => onChanged(next ?? false)
                      : null,
                ),
                if (icon != null) ...[
                  AppIcon(icon!, size: 20),
                  const SizedBox(width: AppSpacing.xs),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: AppFonts.label.copyWith(
                          color: enabled
                              ? AppColors.textPrimary
                              : AppColors.textMuted,
                        ),
                      ),
                      if (description != null)
                        Text(
                          description!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppFonts.hint,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
