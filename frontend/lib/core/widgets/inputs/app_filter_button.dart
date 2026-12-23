import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../buttons/app_button.dart';

import '../icons/app_icon.dart';

class AppFilterButton extends StatelessWidget {
  const AppFilterButton({
    super.key,
    required this.activeCount,
    required this.onPressed,
    this.size = 48,
  });

  final int activeCount;
  final VoidCallback onPressed;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Badge(
      isLabelVisible: activeCount > 0,
      label: Text('$activeCount'),
      backgroundColor: AppColors.primary,
      child: AppIconButton(
        icon: AppIcons.filter,
        tooltip: activeCount > 0 ? 'Filters ($activeCount active)' : 'Filters',
        size: size,
        onPressed: onPressed,
      ),
    );
  }
}
