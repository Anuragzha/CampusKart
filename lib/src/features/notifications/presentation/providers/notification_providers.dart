import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:campus_kart/src/core/notifications/platform_notifier.dart';
import 'package:campus_kart/src/core/notifications/push_notification_service.dart';
import 'package:campus_kart/src/core/services/firebase_runtime.dart';
import 'package:campus_kart/src/features/auth/presentation/providers/auth_providers.dart';
import 'package:campus_kart/src/features/notifications/data/notification_model.dart';
import 'package:campus_kart/src/features/notifications/data/notification_repository.dart';

final _sharedMockNotificationRepo = MockNotificationRepository();

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  final isDemo = ref.watch(demoModeProvider);
  if (isFirebaseReady && !isDemo) {
    final repo = FirestoreNotificationRepository();
    ref.onDispose(repo.dispose);
    return repo;
  }
  return _sharedMockNotificationRepo;
});

final pushNotificationServiceProvider = Provider<PushNotificationService>((
  ref,
) {
  final service = PushNotificationService();
  ref.onDispose(service.dispose);
  return service;
});

/// Tracks whether system/browser push notifications are enabled in this session.
final pushEnabledProvider = StateProvider<bool>(
  (ref) => !isFirebaseReady || isPlatformNotificationGranted,
);

/// Allows dismissing the Home prompt banner if the user skips enabling alerts.
final pushBannerDismissedProvider = StateProvider<bool>((ref) => false);

/// Streams live notifications for the signed-in user (or demo student).
final notificationsStreamProvider =
    StreamProvider.autoDispose<List<AppNotificationModel>>((ref) {
      final isDemo = ref.watch(demoModeProvider);
      final uid = isDemo
          ? ref.watch(activeUserIdProvider)
          : ref.watch(currentUserIdProvider);
      if (uid == null) return Stream.value(const []);

      final repo = ref.watch(notificationRepositoryProvider);
      return repo.watchNotifications(uid);
    });

/// Live unread notifications count for bell badges.
final unreadNotificationsCountProvider = Provider.autoDispose<int>((ref) {
  final asyncList = ref.watch(notificationsStreamProvider);
  return asyncList.when(
    data: (items) => items.where((n) => !n.isRead).length,
    loading: () => 0,
    error: (_, _) => 0,
  );
});
