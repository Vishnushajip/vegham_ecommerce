import 'dart:js_interop';

extension type _Storage._(JSObject _) implements JSObject {
  external JSString? getItem(JSString key);
  external void setItem(JSString key, JSString value);
  external void removeItem(JSString key);
}

@JS('sessionStorage')
external _Storage? get _sessionStorage;

String? readSessionValue(String key) {
  try {
    return _sessionStorage?.getItem(key.toJS)?.toDart;
  } catch (_) {
    return null;
  }
}

void writeSessionValue(String key, String value) {
  try {
    _sessionStorage?.setItem(key.toJS, value.toJS);
  } catch (_) {}
}

void removeSessionValue(String key) {
  try {
    _sessionStorage?.removeItem(key.toJS);
  } catch (_) {}
}
