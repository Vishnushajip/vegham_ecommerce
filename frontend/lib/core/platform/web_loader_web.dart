import 'dart:js_interop';

@JS('veghamHideLoader')
external JSFunction? get _veghamHideLoader;

void hideWebLoader() {
  _veghamHideLoader?.callAsFunction();
}
