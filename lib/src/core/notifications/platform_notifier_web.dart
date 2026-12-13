import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

Future<web.ServiceWorkerRegistration?> _ensureMessagingSw() async {
  try {
    final swContainer = web.window.navigator.serviceWorker;
    final existing = await swContainer
        .getRegistration('/firebase-cloud-messaging-push-scope')
        .toDart;
    if (existing != null) {
      return existing;
    }
    return await swContainer
        .register(
          '/firebase-messaging-sw.js'.toJS,
          web.RegistrationOptions(
            scope: '/firebase-cloud-messaging-push-scope',
          ),
        )
        .toDart;
  } catch (_) {
    try {
      return await web.window.navigator.serviceWorker.ready.toDart;
    } catch (_) {
      return null;
    }
  }
}

Future<bool> requestPlatformNotificationPermission() async {
  try {
    unawaited(_ensureMessagingSw());
    final permission = await web.Notification.requestPermission().toDart;
    return permission.toDart == 'granted';
  } catch (_) {
    return false;
  }
}

bool get isPlatformNotificationGranted {
  try {
    return web.Notification.permission == 'granted';
  } catch (_) {
    return false;
  }
}

void showPlatformLocalNotification({
  required String title,
  required String body,
  String? tag,
  String? route,
}) {
  unawaited(_dispatchWebNotification(title: title, body: body, tag: tag));
}

Future<void> _dispatchWebNotification({
  required String title,
  required String body,
  String? tag,
}) async {
  try {
    if (web.Notification.permission != 'granted') return;

    final options = web.NotificationOptions(
      body: body,
      icon: '/icons/Icon-192.png',
      badge: '/icons/Icon-192.png',
      tag: tag ?? 'campuskart-alert',
    );

    final reg = await _ensureMessagingSw();
    if (reg != null) {
      await reg.showNotification(title, options).toDart;
      return;
    }

    web.Notification(title, options);
  } catch (_) {
    try {
      if (web.Notification.permission == 'granted') {
        web.Notification(
          title,
          web.NotificationOptions(body: body, icon: '/icons/Icon-192.png'),
        );
      }
    } catch (_) {}
  }
}
