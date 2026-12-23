import 'dart:async';

import 'package:vegham_ecommerce/core/widgets/icons/app_icon.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  AppIcon.networkEnabled = false;
  await testMain();
}
