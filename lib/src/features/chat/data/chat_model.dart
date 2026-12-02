import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a chat thread between a buyer and seller about a listing.
class ChatModel {
  const ChatModel({
    required this.chatId,
    required this.buyerId,
    required this.sellerId,
    required this.listingId,
    required this.lastMessage,
    required this.lastTimestamp,
    required this.unreadCounts,
    this.listingTitle = '',
    this.listingPrice = 0.0,
    this.listingPhotoUrl = '',
    this.buyerName = 'Campus Buyer',
    this.sellerName = 'Campus Seller',
    this.meetupSpot = '',
  });

  final String chatId;
  final String buyerId;
  final String sellerId;
  final String listingId;
  final String lastMessage;
  final DateTime lastTimestamp;

  /// Map of uid -> unread count. e.g. {'uid_buyer': 2, 'uid_seller': 0}
  final Map<String, int> unreadCounts;

  /// Optional contextual metadata for rich Inbox & Chat headers.
  final String listingTitle;
  final double listingPrice;
  final String listingPhotoUrl;
  final String buyerName;
  final String sellerName;
  final String meetupSpot;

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

  factory ChatModel.fromMap(Map<String, dynamic> map, String docId) {
    final rawUnread = map['unreadCounts'];
    final parsedUnread = <String, int>{};
    if (rawUnread is Map) {
      rawUnread.forEach((k, v) {
        if (k != null) {
          parsedUnread[k.toString()] = (v as num?)?.toInt() ?? 0;
        }
      });
    }

    return ChatModel(
      chatId: docId,
      buyerId: map['buyerId'] as String? ?? '',
      sellerId: map['sellerId'] as String? ?? '',
      listingId: map['listingId'] as String? ?? '',
      lastMessage: map['lastMessage'] as String? ?? '',
      lastTimestamp: _parseDateTime(map['lastTimestamp']),
      unreadCounts: parsedUnread,
      listingTitle: map['listingTitle'] as String? ?? '',
      listingPrice: (map['listingPrice'] as num?)?.toDouble() ?? 0.0,
      listingPhotoUrl: map['listingPhotoUrl'] as String? ?? '',
      buyerName: map['buyerName'] as String? ?? 'Campus Buyer',
      sellerName: map['sellerName'] as String? ?? 'Campus Seller',
      meetupSpot: map['meetupSpot'] as String? ?? '',
    );
  }

  factory ChatModel.fromDocumentSnapshot(DocumentSnapshot doc) {
    return ChatModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
  }

  // ── Firestore serialization ───────────────────────────────────────────────

  Map<String, dynamic> toMap() {
    return {
      'participants': [buyerId, sellerId],
      'buyerId': buyerId,
      'sellerId': sellerId,
      'listingId': listingId,
      'lastMessage': lastMessage,
      'lastTimestamp': Timestamp.fromDate(lastTimestamp),
      'unreadCounts': unreadCounts,
      'listingTitle': listingTitle,
      'listingPrice': listingPrice,
      'listingPhotoUrl': listingPhotoUrl,
      'buyerName': buyerName,
      'sellerName': sellerName,
      'meetupSpot': meetupSpot,
    };
  }

  // ── CopyWith ──────────────────────────────────────────────────────────────

  ChatModel copyWith({
    String? chatId,
    String? buyerId,
    String? sellerId,
    String? listingId,
    String? lastMessage,
    DateTime? lastTimestamp,
    Map<String, int>? unreadCounts,
    String? listingTitle,
    double? listingPrice,
    String? listingPhotoUrl,
    String? buyerName,
    String? sellerName,
    String? meetupSpot,
  }) {
    return ChatModel(
      chatId: chatId ?? this.chatId,
      buyerId: buyerId ?? this.buyerId,
      sellerId: sellerId ?? this.sellerId,
      listingId: listingId ?? this.listingId,
      lastMessage: lastMessage ?? this.lastMessage,
      lastTimestamp: lastTimestamp ?? this.lastTimestamp,
      unreadCounts: unreadCounts ?? this.unreadCounts,
      listingTitle: listingTitle ?? this.listingTitle,
      listingPrice: listingPrice ?? this.listingPrice,
      listingPhotoUrl: listingPhotoUrl ?? this.listingPhotoUrl,
      buyerName: buyerName ?? this.buyerName,
      sellerName: sellerName ?? this.sellerName,
      meetupSpot: meetupSpot ?? this.meetupSpot,
    );
  }

  /// Returns the unread count for a specific [uid].
  int unreadCountFor(String uid) => unreadCounts[uid] ?? 0;

  /// Returns the other participant's UID given the current user's [uid].
  String otherUid(String uid) => uid == buyerId ? sellerId : buyerId;

  /// Returns the other participant's display name given the current user's [uid].
  String otherName(String uid) => uid == buyerId ? sellerName : buyerName;

  @override
  String toString() =>
      'ChatModel(chatId: $chatId, listingId: $listingId, lastMessage: $lastMessage)';
}
