import 'package:flutter/material.dart';

import '../../../core/widgets/icons/app_icon.dart';
import '../../../core/widgets/states/app_states.dart';

class NoAccessView extends StatelessWidget {
  const NoAccessView({super.key, required this.isAdmin});

  final bool isAdmin;

  @override
  Widget build(BuildContext context) {
    return AppEmpty(
      icon: AppIcons.lock,
      title: 'No pages assigned yet',
      message: isAdmin
          ? 'Your account is active, but your role does not include any admin pages. Ask a Super Admin to assign a role with the access you need.'
          : 'Your account is active, but your role does not include any shop pages. Ask the shop owner to update your role.',
    );
  }
}
