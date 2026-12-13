import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:campus_kart/firebase_options.dart';
import 'package:campus_kart/src/core/notifications/platform_notifier.dart';
import 'package:campus_kart/src/core/services/firebase_runtime.dart';

const String _webVapidKey = String.fromEnvironment('FIREBASE_VAPID_KEY');

/// Top-level background handler for FCM messages on Android.
@pragma('vm:entry-point')
Future<void> campusKartMessagingBackgroundHandler(RemoteMessage message) async {
  if (Firebase.apps.isEmpty) {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } catch (_) {}
  }
}

/// Manages cross-platform push permissions, device token registration,
/// and foreground/system-tray surfacing for CampusKart (Spark-plan friendly).
class PushNotificationService {
  PushNotificationService();

  StreamSubscription<RemoteMessage>? _onMessageSub;
  StreamSubscription<RemoteMessage>? _onOpenedSub;
  StreamSubscription<String>? _tokenRefreshSub;
  bool _initialized = false;

  bool get isPlatformGranted => isPlatformNotificationGranted;

  Future<bool> enableAndSync({
    void Function(String title, String body, String? route)?
    onForegroundMessage,
    void Function(String? route)? onNotificationTap,
  }) async {
    if (!isFirebaseReady) {
      return true;
    }

    var granted = false;
    try {
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      granted =
          settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional;

      if (!granted || kIsWeb) {
        final platformGranted = await requestPlatformNotificationPermission();
        granted = granted || platformGranted;
      }

      if (!granted) {
        return false;
      }

      await _attachListeners(
        onForegroundMessage: onForegroundMessage,
        onNotificationTap: onNotificationTap,
      );
      await _syncDeviceToken(messaging);
      return true;
    } catch (e) {
      debugPrint('Push permission check fallback: $e');
      return requestPlatformNotificationPermission();
    }
  }

  Future<void> _attachListeners({
    void Function(String title, String body, String? route)?
    onForegroundMessage,
    void Function(String? route)? onNotificationTap,
  }) async {
    if (_initialized) return;
    _initialized = true;

    _onMessageSub = FirebaseMessaging.onMessage.listen((message) {
      final title = message.notification?.title ?? 'CampusKart Update';
      final body =
          message.notification?.body ?? 'You have a new marketplace alert.';
      final route = message.data['route'] as String?;

      showPlatformLocalNotification(
        title: title,
        body: body,
        tag: message.messageId ?? route ?? 'campuskart-msg',
        route: route,
      );
      onForegroundMessage?.call(title, body, route);
    });

    _onOpenedSub = FirebaseMessaging.onMessageOpenedApp.listen((message) {
      onNotificationTap?.call(message.data['route'] as String?);
    });

    _tokenRefreshSub = FirebaseMessaging.instance.onTokenRefresh.listen((
      token,
    ) {
      unawaited(_persistToken(token));
    });
  }

  Future<void> _syncDeviceToken(FirebaseMessaging messaging) async {
    try {
      final token = await messaging.getToken(
        vapidKey: kIsWeb && _webVapidKey.isNotEmpty ? _webVapidKey : null,
      );
      if (token != null && token.trim().isNotEmpty) {
        await _persistToken(token.trim());
      }
    } catch (e) {
      // Optional VAPID key on Web; Firestore stream + ServiceWorker alerts remain active.
      debugPrint('FCM token sync skipped: $e');
    }
  }

  Future<void> _persistToken(String token) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.isEmpty) return;

    final deviceId = '${kIsWeb ? 'web' : 'android'}_${token.hashCode.abs()}';
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('devices')
          .doc(deviceId)
          .set(<String, dynamic>{
            'token': token,
            'platform': kIsWeb ? 'web' : 'android',
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Device token write skipped: $e');
    }
  }

  void showLocalAlert({
    required String title,
    required String body,
    String? tag,
    String? route,
  }) {
    showPlatformLocalNotification(
      title: title,
      body: body,
      tag: tag,
      route: route,
    );
  }

  void dispose() {
    unawaited(_onMessageSub?.cancel());
    unawaited(_onOpenedSub?.cancel());
    unawaited(_tokenRefreshSub?.cancel());
  }
}
