import 'package:cloud_firestore/cloud_firestore.dart';

/// Verified peer review tied strictly to a completed [orderId].
class ReviewModel {
  const ReviewModel({
    required this.id,
    required this.orderId,
    required this.listingId,
    required this.listingTitle,
    required this.raterUid,
    required this.raterName,
    required this.targetUid,
    required this.rating,
    required this.createdAt,
    this.comment = '',
  });

  final String id;
  final String orderId;
  final String listingId;
  final String listingTitle;
  final String raterUid;
  final String raterName;
  final String targetUid;
  final int rating; // 1..5 stars
  final String comment;
  final DateTime createdAt;

  static String docIdFor(String orderId, String raterUid) =>
      '${orderId}_$raterUid';

  static DateTime _parseDateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    if (value is String && value.trim().isNotEmpty) {
      return DateTime.tryParse(value.trim()) ?? DateTime.now();
    }
    return DateTime.now();
  }

  factory ReviewModel.fromMap(Map<String, dynamic> map, String docId) {
    final rawRating = (map['rating'] as num?)?.round() ?? 5;
    final clampedRating = rawRating < 1 ? 1 : (rawRating > 5 ? 5 : rawRating);
    return ReviewModel(
      id: docId,
      orderId: map['orderId'] as String? ?? '',
      listingId: map['listingId'] as String? ?? '',
      listingTitle: map['listingTitle'] as String? ?? 'Campus Deal',
      raterUid: map['raterUid'] as String? ?? '',
      raterName: map['raterName'] as String? ?? 'BUEST Peer',
      targetUid: map['targetUid'] as String? ?? '',
      rating: clampedRating,
      comment: map['comment'] as String? ?? '',
      createdAt: _parseDateTime(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'orderId': orderId,
      'listingId': listingId,
      'listingTitle': listingTitle,
      'raterUid': raterUid,
      'raterName': raterName,
      'targetUid': targetUid,
      'rating': rating,
      'comment': comment,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
