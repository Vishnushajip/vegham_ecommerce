import 'package:flutter/foundation.dart';

class AppConfig {
  AppConfig._();

  static const String appName = 'Vegham';
  static const String firebaseProjectId = 'vegham-904ee';

  static const String _emulatorHost = String.fromEnvironment('EMULATOR_HOST');

  static bool get useEmulators => _emulatorHost.isNotEmpty;
  static String get authEmulatorHost => _emulatorHost;
  static const int authEmulatorPort = 9099;

  static const String _envApiBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const String _prodApiBaseUrl = 'https://vegham-904ee.web.app/api/v1';

  static String get apiBaseUrl {
    if (_envApiBaseUrl.isNotEmpty) {
      return _envApiBaseUrl;
    }
    if (kIsWeb) {
      if (kDebugMode) {
        final host = _emulatorHost.isNotEmpty ? _emulatorHost : 'localhost';
        return 'http://$host:5000/api/v1';
      }
      return '/api/v1';
    }
    if (kDebugMode) {
      final host = _emulatorHost.isNotEmpty ? _emulatorHost : 'localhost';
      return 'http://$host:5000/api/v1';
    }
    return _prodApiBaseUrl;
  }

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 20);
  static const Duration sendTimeout = Duration(seconds: 30);
  static const Duration slowNetworkThreshold = Duration(seconds: 12);
  static const int defaultPageSize = 20;
  static const double paginationPrefetchThreshold = 0.80;
  static const int maxUploadBytes = 5 * 1024 * 1024;
}
