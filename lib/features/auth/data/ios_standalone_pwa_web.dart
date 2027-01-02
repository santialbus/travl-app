import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/foundation.dart';

@JS('window')
external JSObject get _window;

/// Home-screen PWAs on iPhone/iPad often cannot open the Google popup.
bool isIosStandalonePwa() {
  if (!kIsWeb) return false;

  final navigator = _window.getProperty<JSObject>('navigator'.toJS);
  final ua =
      navigator.getProperty<JSString>('userAgent'.toJS).toDart.toLowerCase();
  final maxTouchPoints =
      navigator.getProperty<JSNumber>('maxTouchPoints'.toJS).toDartInt;
  final isIos = ua.contains('iphone') ||
      ua.contains('ipad') ||
      ua.contains('ipod') ||
      (ua.contains('macintosh') && maxTouchPoints > 1);
  if (!isIos) return false;

  var standaloneDisplay = false;
  try {
    final media = _window.callMethod<JSObject>(
      'matchMedia'.toJS,
      '(display-mode: standalone)'.toJS,
    );
    standaloneDisplay = media.getProperty<JSBoolean>('matches'.toJS).toDart;
  } catch (_) {
    standaloneDisplay = false;
  }

  var navigatorStandalone = false;
  try {
    navigatorStandalone =
        navigator.getProperty<JSBoolean?>('standalone'.toJS)?.toDart ?? false;
  } catch (_) {
    navigatorStandalone = false;
  }
  return standaloneDisplay || navigatorStandalone;
}
