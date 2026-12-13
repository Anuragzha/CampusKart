import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/services.dart';

const MethodChannel _androidNotifChannel = MethodChannel(
  'com.example.campus_kart/notifications',
);

bool _androidPermissionGranted = false;

Future<bool> requestPlatformNotificationPermission() async {
  if (!Platform.isAndroid) return false;
  try {
    final granted = await _androidNotifChannel.invokeMethod<bool>(
      'requestPermission',
    );
    _androidPermissionGranted = granted ?? false;
    return _androidPermissionGranted;
  } catch (_) {
    return false;
  }
}

bool get isPlatformNotificationGranted => _androidPermissionGranted;

void showPlatformLocalNotification({
  required String title,
  required String body,
  String? tag,
  String? route,
}) {
  if (!Platform.isAndroid) return;
  unawaited(
    _androidNotifChannel
        .invokeMethod<void>('showNotification', <String, dynamic>{
          'title': title,
          'body': body,
          'tag': tag ?? 'campuskart',
          'route': route ?? '/notifications',
        })
        .catchError((Object _) {}),
  );
}
