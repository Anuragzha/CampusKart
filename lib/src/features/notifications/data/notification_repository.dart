import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:campus_kart/src/features/notifications/data/notification_model.dart';

/// Contract for watching, creating, and managing notifications.
abstract class NotificationRepository {
  Stream<List<AppNotificationModel>> watchNotifications(String uid);
  Future<void> sendNotification(AppNotificationModel notification);
  Future<void> markAsRead(String notificationId);
  Future<void> markAllAsRead(String uid);
  Future<void> clearAll(String uid);
  void dispose();
}

/// In-memory notification store for Demo Mode and widget tests.
class MockNotificationRepository implements NotificationRepository {
  MockNotificationRepository() {
    final now = DateTime.now();
    _items.addAll([
      AppNotificationModel(
        id: 'notif-demo-1',
        recipientUid: 'current-user',
        title: 'New message from Aarav Sharma',
        body:
            'Yes, original slide cover is included. Can meet at Central Library at 4 PM.',
        type: CampusNotificationType.message,
        route: '/chat/chat-calc-aarav',
        createdAt: now.subtract(const Duration(minutes: 14)),
        isRead: false,
      ),
      AppNotificationModel(
        id: 'notif-demo-2',
        recipientUid: 'current-user',
        title: 'Listing Approved by Moderator',
        body: 'Your Casio fx-991EX listing passed campus policy checks.',
        type: CampusNotificationType.moderation,
        route: '/my-listings',
        createdAt: now.subtract(const Duration(hours: 3)),
        isRead: true,
      ),
    ]);
  }

  final List<AppNotificationModel> _items = [];
  final StreamController<List<AppNotificationModel>> _controller =
      StreamController<List<AppNotificationModel>>.broadcast();

  void _emit() {
    if (!_controller.isClosed) {
      _controller.add(List.unmodifiable(_items));
    }
  }

  @override
  Stream<List<AppNotificationModel>> watchNotifications(String uid) async* {
    yield _items.where((e) => e.recipientUid == uid).toList();
    yield* _controller.stream.map(
      (list) => list.where((e) => e.recipientUid == uid).toList(),
    );
  }

  @override
  Future<void> sendNotification(AppNotificationModel notification) async {
    _items.insert(0, notification);
    _emit();
  }

  @override
  Future<void> markAsRead(String notificationId) async {
    final idx = _items.indexWhere((e) => e.id == notificationId);
    if (idx != -1) {
      _items[idx] = _items[idx].copyWith(isRead: true);
      _emit();
    }
  }

  @override
  Future<void> markAllAsRead(String uid) async {
    for (var i = 0; i < _items.length; i++) {
      if (_items[i].recipientUid == uid && !_items[i].isRead) {
        _items[i] = _items[i].copyWith(isRead: true);
      }
    }
    _emit();
  }

  @override
  Future<void> clearAll(String uid) async {
    _items.removeWhere((e) => e.recipientUid == uid);
    _emit();
  }

  @override
  void dispose() {
    unawaited(_controller.close());
  }
}

/// Live Cloud Firestore notification repository (`notifications/{id}`).
class FirestoreNotificationRepository implements NotificationRepository {
  FirestoreNotificationRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _ref =>
      _firestore.collection('notifications');

  @override
  Stream<List<AppNotificationModel>> watchNotifications(String uid) {
    return _ref
        .where('recipientUid', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => AppNotificationModel.fromMap(doc.data(), doc.id))
              .toList(),
        );
  }

  @override
  Future<void> sendNotification(AppNotificationModel notification) async {
    final currentUid = FirebaseAuth.instance.currentUser?.uid;
    final payload = notification.toMap();
    if (currentUid != null && currentUid.isNotEmpty) {
      payload['senderUid'] = currentUid;
    }
    await _ref.add({
      ...payload,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> markAsRead(String notificationId) async {
    await _ref.doc(notificationId).update({'isRead': true});
  }

  @override
  Future<void> markAllAsRead(String uid) async {
    final snap = await _ref
        .where('recipientUid', isEqualTo: uid)
        .where('isRead', isEqualTo: false)
        .limit(50)
        .get();
    if (snap.docs.isEmpty) return;

    final batch = _firestore.batch();
    for (final doc in snap.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }

  @override
  Future<void> clearAll(String uid) async {
    final snap = await _ref
        .where('recipientUid', isEqualTo: uid)
        .limit(50)
        .get();
    if (snap.docs.isEmpty) return;

    final batch = _firestore.batch();
    for (final doc in snap.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }

  @override
  void dispose() {}
}
