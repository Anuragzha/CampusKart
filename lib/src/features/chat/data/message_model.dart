import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a single message within a chat thread.
class MessageModel {
  const MessageModel({
    required this.messageId,
    required this.senderId,
    required this.text,
    required this.timestamp,
    required this.isAiSuggested,
    this.isSeen = false,
    this.seenAt,
  });

  final String messageId;
  final String senderId;
  final String text;
  final DateTime timestamp;

  /// True when this message was generated/suggested by AI smart-reply.
  final bool isAiSuggested;

  /// True once the recipient has opened/viewed this message.
  final bool isSeen;
  final DateTime? seenAt;

  // ── Firestore deserialization ─────────────────────────────────────────────

  static DateTime _parseDateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    if (value is String && value.trim().isNotEmpty) {
      return DateTime.tryParse(value.trim()) ?? DateTime.now();
    }
    return DateTime.now();
  }

  static bool _parseBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final lower = value.trim().toLowerCase();
      return lower == 'true' || lower == '1';
    }
    return false;
  }

  static DateTime? _parseOptionalDateTime(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    if (value is String && value.trim().isNotEmpty) {
      return DateTime.tryParse(value.trim());
    }
    return null;
  }

  factory MessageModel.fromMap(Map<String, dynamic> map, String docId) {
    return MessageModel(
      messageId: docId,
      senderId: map['senderId'] as String? ?? '',
      text: map['text'] as String? ?? '',
      timestamp: _parseDateTime(map['timestamp']),
      isAiSuggested: _parseBool(map['isAiSuggested']),
      isSeen: _parseBool(map['isSeen']),
      seenAt: _parseOptionalDateTime(map['seenAt']),
    );
  }

  factory MessageModel.fromDocumentSnapshot(DocumentSnapshot doc) {
    return MessageModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
  }

  // ── Firestore serialization ───────────────────────────────────────────────

  Map<String, dynamic> toMap() {
    return {
      'senderId': senderId,
      'text': text,
      'timestamp': Timestamp.fromDate(timestamp),
      'isAiSuggested': isAiSuggested,
      'isSeen': isSeen,
      if (seenAt != null) 'seenAt': Timestamp.fromDate(seenAt!),
    };
  }

  // ── CopyWith ──────────────────────────────────────────────────────────────

  MessageModel copyWith({
    String? messageId,
    String? senderId,
    String? text,
    DateTime? timestamp,
    bool? isAiSuggested,
    bool? isSeen,
    DateTime? seenAt,
  }) {
    return MessageModel(
      messageId: messageId ?? this.messageId,
      senderId: senderId ?? this.senderId,
      text: text ?? this.text,
      timestamp: timestamp ?? this.timestamp,
      isAiSuggested: isAiSuggested ?? this.isAiSuggested,
      isSeen: isSeen ?? this.isSeen,
      seenAt: seenAt ?? this.seenAt,
    );
  }

  @override
  String toString() =>
      'MessageModel(id: $messageId, sender: $senderId, text: $text)';
}
