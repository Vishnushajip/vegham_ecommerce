import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_phoenix/flutter_phoenix.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'app.dart';
import 'core/config/app_config.dart';
import 'core/config/firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } on FirebaseException catch (error) {
    if (error.code != 'duplicate-app') rethrow;
  }
  if (AppConfig.useEmulators) {
    await FirebaseAuth.instance.useAuthEmulator(
      AppConfig.authEmulatorHost,
      AppConfig.authEmulatorPort,
    );
  }
  runApp(
    Phoenix(
      child: const ProviderScope(
        child: VeghamApp(),
      ),
    ),
  );
}
