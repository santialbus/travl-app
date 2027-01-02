export 'ios_standalone_pwa_stub.dart'
    if (dart.library.html) 'ios_standalone_pwa_web.dart'
    if (dart.library.js_interop) 'ios_standalone_pwa_web.dart';
