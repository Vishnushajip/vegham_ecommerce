import 'package:flutter_riverpod/flutter_riverpod.dart';

class _CacheEntry {
  _CacheEntry(this.value, this.expiresAt);
  final Object value;
  final DateTime expiresAt;
}

class AppCacheService {
  final Map<String, _CacheEntry> _entries = {};

  T? get<T>(String key) {
    final entry = _entries[key];
    if (entry == null) return null;
    if (DateTime.now().isAfter(entry.expiresAt)) {
      _entries.remove(key);
      return null;
    }
    return entry.value as T;
  }

  void set<T extends Object>(String key, T value, Duration ttl) {
    if (_entries.length > 200) {
      _entries.remove(_entries.keys.first);
    }
    _entries[key] = _CacheEntry(value, DateTime.now().add(ttl));
  }

  void invalidate(String key) {
    _entries.remove(key);
  }

  void invalidatePrefix(String prefix) {
    _entries.removeWhere((k, _) => k.startsWith(prefix));
  }

  void clearAll() {
    _entries.clear();
  }
}

final appCacheServiceProvider = Provider<AppCacheService>(
  (ref) => AppCacheService(),
);
