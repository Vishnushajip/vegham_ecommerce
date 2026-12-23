import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';
import '../../theme/app_motion.dart';
import '../../theme/app_tokens.dart';

class AppSegment<T> {
  const AppSegment(this.value, this.label);

  final T value;
  final String label;
}

class AppSegmentedControl<T> extends StatelessWidget {
  const AppSegmentedControl({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.expand = false,
  });

  final List<AppSegment<T>> segments;
  final T selected;
  final ValueChanged<T> onChanged;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.reduced(context)
        ? Duration.zero
        : const Duration(milliseconds: 160);
    return Container(
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        children: [
          for (final segment in segments)
            _wrap(
              Semantics(
                button: true,
                selected: segment.value == selected,
                child: InkWell(
                  borderRadius: AppRadius.smAll,
                  onTap: () => onChanged(segment.value),
                  child: AnimatedContainer(
                    duration: duration,
                    curve: Curves.easeOut,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: segment.value == selected
                          ? AppColors.surface
                          : AppColors.surfaceMuted,
                      borderRadius: AppRadius.smAll,
                      boxShadow: segment.value == selected
                          ? AppColors.softShadow
                          : null,
                    ),
                    child: Text(
                      segment.label,
                      style: AppFonts.label.copyWith(
                        fontSize: 13,
                        color: segment.value == selected
                            ? AppColors.textPrimary
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _wrap(Widget child) => expand ? Expanded(child: child) : child;
}
