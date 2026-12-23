import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_platform_interface/firebase_auth_platform_interface.dart'
    show FirebaseAuthPlatform;
import 'package:firebase_core/firebase_core.dart';

import 'app_config.dart';
import 'firebase_options.dart';

class FirebaseBootstrap {
  FirebaseBootstrap._();

  static Future<void>? _ready;

  static Future<void> ensureInitialized() =>
      _ready ??= _initialize()..catchError((Object _) => _ready = null);

  static Future<FirebaseAuth> auth() async {
    await ensureInitialized();
    return FirebaseAuth.instance;
  }

  static Future<void> _initialize() async {
    if (AppConfig.useEmulators) {
      FirebaseAuthPlatform.persistWebEmulatorOrigin = true;
    }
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
  }
}
