import 'package:cloud_firestore/cloud_firestore.dart';

enum CampusNotificationType {
  message,
  moderation,
  listing,
  account,
  system;

  static CampusNotificationType fromString(String? raw) {
    final lower = (raw ?? '').trim().toLowerCase();
    return CampusNotificationType.values.firstWhere(
      (e) => e.name == lower,
      orElse: () => CampusNotificationType.system,
    );
  }
}

/// Persistent notification entry delivered via Firestore + Push / In-App toast.
class AppNotificationModel {
  const AppNotificationModel({
    required this.id,
    required this.recipientUid,
    required this.title,
    required this.body,
    required this.type,
    required this.createdAt,
    this.senderUid,
    this.route,
    this.isRead = false,
  });

  final String id;
  final String recipientUid;
  final String? senderUid;
  final String title;
  final String body;
  final CampusNotificationType type;
  final DateTime createdAt;
  final String? route;
  final bool isRead;

  static bool _parseBool(dynamic value, {required bool fallback}) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final lower = value.trim().toLowerCase();
      if (lower == 'true' || lower == '1') return true;
      if (lower == 'false' || lower == '0') return false;
    }
    return fallback;
  }

  static DateTime _parseDateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    if (value is String && value.trim().isNotEmpty) {
      return DateTime.tryParse(value.trim()) ?? DateTime.now();
    }
    return DateTime.now();
  }

  factory AppNotificationModel.fromMap(
    Map<String, dynamic> map,
    String docId,
  ) {
    return AppNotificationModel(
      id: docId,
      recipientUid: map['recipientUid'] as String? ?? '',
      senderUid: map['senderUid'] as String?,
      title: map['title'] as String? ?? 'CampusKart Alert',
      body: map['body'] as String? ?? '',
      type: CampusNotificationType.fromString(map['type'] as String?),
      createdAt: _parseDateTime(map['createdAt']),
      route: map['route'] as String?,
      isRead: _parseBool(map['isRead'], fallback: false),
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'recipientUid': recipientUid,
      if (senderUid != null && senderUid!.isNotEmpty) 'senderUid': senderUid,
      'title': title,
      'body': body,
      'type': type.name,
      if (route != null && route!.isNotEmpty) 'route': route,
      'isRead': isRead,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  AppNotificationModel copyWith({bool? isRead}) {
    return AppNotificationModel(
      id: id,
      recipientUid: recipientUid,
      title: title,
      body: body,
      type: type,
      createdAt: createdAt,
      route: route,
      isRead: isRead ?? this.isRead,
    );
  }
}
