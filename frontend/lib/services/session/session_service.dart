import 'dart:async';

import '../../core/config/firebase_bootstrap.dart';

import 'package:flutter/widgets.dart';
import 'package:flutter_phoenix/flutter_phoenix.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../cache/app_cache_service.dart';
import 'view_session_service.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>();

String? _pendingAuthNoticeGlobal;

class SessionService {
  SessionService(this._ref);

  final Ref _ref;
  bool _isResetting = false;

  Future<String?> consumePendingNotice() async {
    final msg = _pendingAuthNoticeGlobal;
    _pendingAuthNoticeGlobal = null;
    return msg;
  }

  Future<void> handleUnauthorized({
    String reason =
        'Your session has expired or is unauthorized. Please sign in again.',
  }) async {
    if (_isResetting) return;
    _isResetting = true;
    try {
      _pendingAuthNoticeGlobal = reason;
      forgetStoredViewSession();
      _ref.read(appCacheServiceProvider).clearAll();
      try {
        await (await FirebaseBootstrap.auth()).signOut();
      } catch (_) {}
      final context = rootNavigatorKey.currentContext;
      if (context != null && context.mounted) {
        Phoenix.rebirth(context);
      }
    } finally {
      Future<void>.delayed(const Duration(seconds: 2), () {
        _isResetting = false;
      });
    }
  }

  Future<void> logout() async {
    if (_isResetting) return;
    _isResetting = true;
    try {
      _pendingAuthNoticeGlobal = null;
      forgetStoredViewSession();
      _ref.read(appCacheServiceProvider).clearAll();
      try {
        await (await FirebaseBootstrap.auth()).signOut();
      } catch (_) {}
      final context = rootNavigatorKey.currentContext;
      if (context != null && context.mounted) {
        Phoenix.rebirth(context);
      }
    } finally {
      Future<void>.delayed(const Duration(seconds: 2), () {
        _isResetting = false;
      });
    }
  }
}

final sessionServiceProvider = Provider<SessionService>(
  (ref) => SessionService(ref),
);
