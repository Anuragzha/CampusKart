import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:campus_kart/src/core/notifications/platform_notifier.dart';
import 'package:campus_kart/src/core/router/app_router.dart';
import 'package:campus_kart/src/core/services/firebase_runtime.dart';
import 'package:campus_kart/src/core/theme/app_theme.dart';
import 'package:campus_kart/src/core/widgets/widgets.dart';
import 'package:campus_kart/src/features/auth/presentation/providers/auth_providers.dart';
import 'package:campus_kart/src/features/notifications/presentation/providers/notification_providers.dart';
import 'package:campus_kart/src/features/profile/presentation/providers/profile_providers.dart';

final GlobalKey<ScaffoldMessengerState> campusKartMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

/// Root application widget for CampusKart.
/// Wires together [AppTheme], [appRouterProvider], live suspension enforcement,
/// persistent 3-layer notifications, and [PhoneWebFrame] on desktop Web.
class CampusKartApp extends ConsumerStatefulWidget {
  const CampusKartApp({super.key});

  @override
  ConsumerState<CampusKartApp> createState() => _CampusKartAppState();
}

class _CampusKartAppState extends ConsumerState<CampusKartApp> {
  final Set<String> _seenNotificationIds = <String>{};
  late final DateTime _coldStartBoundary;
  String? _boundPushUid;

  @override
  void initState() {
    super.initState();
    _coldStartBoundary = DateTime.now().subtract(const Duration(minutes: 15));
  }

  void _showInAppBanner({
    required String title,
    required String body,
    String? route,
  }) {
    final messenger = campusKartMessengerKey.currentState;
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF0F172A),
          duration: const Duration(seconds: 4),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                body,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFFCBD5E1),
                  fontSize: 12,
                ),
              ),
            ],
          ),
          action: SnackBarAction(
            label: 'View',
            textColor: const Color(0xFF60A5FA),
            onPressed: () {
              ref.read(appRouterProvider).push(route ?? '/notifications');
            },
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);

    ref.listen(authStateProvider, (_, next) {
      final uid = next.valueOrNull?.uid;
      final isDemo = ref.read(demoModeProvider);
      if (!isFirebaseReady || isDemo || uid == null) {
        _boundPushUid = null;
        return;
      }
      if (_boundPushUid != uid && isPlatformNotificationGranted) {
        _boundPushUid = uid;
        unawaited(
          ref
              .read(pushNotificationServiceProvider)
              .enableAndSync(
                onForegroundMessage: (title, body, route) {
                  _showInAppBanner(title: title, body: body, route: route);
                },
                onNotificationTap: (route) {
                  router.push(route ?? '/notifications');
                },
              ),
        );
      }
    });

    ref.listen(currentUserProfileProvider, (_, next) {
      final isDemo = ref.read(demoModeProvider);
      final profile = next.valueOrNull;
      if (isFirebaseReady && !isDemo && profile != null && profile.isSuspended) {
        unawaited(ref.read(authRepositoryProvider).signOut());
      }
    });

    ref.listen(notificationsStreamProvider, (previous, next) {
      final items = next.valueOrNull;
      if (items == null || items.isEmpty) return;

      // On first snapshot load, mark pre-existing items so we don't spam banners.
      if (previous?.valueOrNull == null) {
        for (final item in items) {
          _seenNotificationIds.add(item.id);
        }
        return;
      }

      for (final item in items) {
        if (!_seenNotificationIds.add(item.id)) continue;
        if (item.isRead) continue;
        if (item.createdAt.isBefore(_coldStartBoundary)) continue;

        if (ref.read(pushEnabledProvider)) {
          ref.read(pushNotificationServiceProvider).showLocalAlert(
                title: item.title,
                body: item.body,
                tag: item.id,
                route: item.route,
              );
        }
        _showInAppBanner(
          title: item.title,
          body: item.body,
          route: item.route,
        );
      }
    });

    return MaterialApp.router(
      title: 'CampusKart',
      scaffoldMessengerKey: campusKartMessengerKey,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.light,
      routerConfig: router,
      builder: (context, child) =>
          PhoneWebFrame(child: child ?? const SizedBox.shrink()),
      debugShowCheckedModeBanner: false,
    );
  }
}
