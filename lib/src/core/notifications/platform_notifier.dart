export 'platform_notifier_stub.dart'
    if (dart.library.js_interop) 'platform_notifier_web.dart'
    if (dart.library.io) 'platform_notifier_io.dart';
