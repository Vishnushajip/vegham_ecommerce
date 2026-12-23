import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class NetworkState {
  const NetworkState({this.isOffline = false, this.isSlow = false});

  final bool isOffline;
  final bool isSlow;

  NetworkState copyWith({bool? isOffline, bool? isSlow}) {
    return NetworkState(
      isOffline: isOffline ?? this.isOffline,
      isSlow: isSlow ?? this.isSlow,
    );
  }
}

class ConnectivityNotifier extends Notifier<NetworkState> {
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  int _consecutiveSlow = 0;

  static const int _slowSamplesRequired = 2;

  @override
  NetworkState build() {
    _init();
    ref.onDispose(() {
      _subscription?.cancel();
    });
    return const NetworkState();
  }

  Future<void> _init() async {
    final connectivity = Connectivity();
    try {
      final initial = await connectivity.checkConnectivity();
      _applyResults(initial);
    } catch (_) {}

    _subscription = connectivity.onConnectivityChanged.listen(_applyResults);
  }

  void _applyResults(List<ConnectivityResult> results) {
    final offline =
        results.isEmpty || results.every((r) => r == ConnectivityResult.none);
    if (offline) {
      _consecutiveSlow = 0;
    }
    state = state.copyWith(
      isOffline: offline,
      isSlow: offline ? false : state.isSlow,
    );
  }

  void reportSlowNetwork(bool isSlow) {
    if (isSlow) {
      _consecutiveSlow++;
      if (_consecutiveSlow >= _slowSamplesRequired && !state.isSlow) {
        state = state.copyWith(isSlow: true);
      }
    } else {
      _consecutiveSlow = 0;
      if (state.isSlow) {
        state = state.copyWith(isSlow: false);
      }
    }
  }

  Future<bool> checkNow() async {
    try {
      final results = await Connectivity().checkConnectivity();
      _applyResults(results);
      return !state.isOffline;
    } catch (_) {
      return true;
    }
  }
}

final connectivityProvider =
    NotifierProvider<ConnectivityNotifier, NetworkState>(
      ConnectivityNotifier.new,
    );
