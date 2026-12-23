import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/platform/session_store.dart';

const viewSessionHeader = 'X-View-Session';
const _storageKey = 'vegham.viewSession';

class ViewSessionCredentials extends Equatable {
  const ViewSessionCredentials({
    required this.token,
    required this.shopId,
    required this.expiresAt,
  });

  final String token;
  final String shopId;
  final DateTime expiresAt;

  bool get isExpired => !DateTime.now().isBefore(expiresAt);

  Map<String, String> toJson() => {
    'token': token,
    'shopId': shopId,
    'expiresAt': expiresAt.toUtc().toIso8601String(),
  };

  static ViewSessionCredentials? tryParse(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final expiresAt = DateTime.tryParse(json['expiresAt'] as String? ?? '');
      final token = json['token'] as String? ?? '';
      if (expiresAt == null || token.isEmpty) return null;
      return ViewSessionCredentials(
        token: token,
        shopId: json['shopId'] as String? ?? '',
        expiresAt: expiresAt.toLocal(),
      );
    } catch (_) {
      return null;
    }
  }

  @override
  List<Object?> get props => [token, shopId, expiresAt];
}

class ViewSessionNotifier extends Notifier<ViewSessionCredentials?> {
  @override
  ViewSessionCredentials? build() {
    final stored = ViewSessionCredentials.tryParse(
      readSessionValue(_storageKey),
    );
    if (stored == null || stored.isExpired) {
      removeSessionValue(_storageKey);
      return null;
    }
    return stored;
  }

  void start(ViewSessionCredentials credentials) {
    writeSessionValue(_storageKey, jsonEncode(credentials.toJson()));
    state = credentials;
  }

  void clear() {
    removeSessionValue(_storageKey);
    if (state != null) state = null;
  }
}

void forgetStoredViewSession() => removeSessionValue(_storageKey);

final viewSessionProvider =
    NotifierProvider<ViewSessionNotifier, ViewSessionCredentials?>(
      ViewSessionNotifier.new,
    );
