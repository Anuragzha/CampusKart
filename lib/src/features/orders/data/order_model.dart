import 'package:cloud_firestore/cloud_firestore.dart';

enum DealOrderStatus {
  reserved('Reserved'),
  handedOver('Handed Over'),
  completed('Received'),
  cancelled('Cancelled');

  const DealOrderStatus(this.label);
  final String label;

  static DealOrderStatus fromString(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    return switch (normalized) {
      'reserved' => DealOrderStatus.reserved,
      'handedover' || 'handed_over' => DealOrderStatus.handedOver,
      'completed' || 'received' => DealOrderStatus.completed,
      'cancelled' || 'canceled' => DealOrderStatus.cancelled,
      _ => DealOrderStatus.reserved,
    };
  }
}

/// Tracks reservation, handoff, item receipt, and peer rating eligibility
/// strictly between the related [buyerId] and [sellerId].
class OrderModel {
  const OrderModel({
    required this.id,
    required this.listingId,
    required this.listingTitle,
    required this.listingPrice,
    required this.buyerId,
    required this.buyerName,
    required this.sellerId,
    required this.sellerName,
    required this.meetupSpot,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.listingPhotoUrl = '',
    this.sellerHandedOver = false,
    this.buyerReceived = false,
    this.buyerRatedSeller = false,
    this.sellerRatedBuyer = false,
    this.completedAt,
  });

  final String id;
  final String listingId;
  final String listingTitle;
  final double listingPrice;
  final String listingPhotoUrl;
  final String buyerId;
  final String buyerName;
  final String sellerId;
  final String sellerName;
  final String meetupSpot;
  final DealOrderStatus status;
  final bool sellerHandedOver;
  final bool buyerReceived;
  final bool buyerRatedSeller;
  final bool sellerRatedBuyer;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? completedAt;

  static String docIdFor(String listingId, String buyerId) =>
      '${listingId}_$buyerId';

  List<String> get participants => [buyerId, sellerId];

  bool isParticipant(String uid) => uid == buyerId || uid == sellerId;

  static bool _parseBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final lower = value.trim().toLowerCase();
      return lower == 'true' || lower == '1';
    }
    return false;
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

  factory OrderModel.fromMap(Map<String, dynamic> map, String docId) {
    return OrderModel(
      id: docId,
      listingId: map['listingId'] as String? ?? '',
      listingTitle: map['listingTitle'] as String? ?? 'Campus Item',
      listingPrice: (map['listingPrice'] as num?)?.toDouble() ?? 0.0,
      listingPhotoUrl: map['listingPhotoUrl'] as String? ?? '',
      buyerId: map['buyerId'] as String? ?? '',
      buyerName: map['buyerName'] as String? ?? 'Campus Buyer',
      sellerId: map['sellerId'] as String? ?? '',
      sellerName: map['sellerName'] as String? ?? 'Campus Seller',
      meetupSpot: map['meetupSpot'] as String? ?? 'BUEST Campus',
      status: DealOrderStatus.fromString(map['status'] as String?),
      sellerHandedOver: _parseBool(map['sellerHandedOver']),
      buyerReceived: _parseBool(map['buyerReceived']),
      buyerRatedSeller: _parseBool(map['buyerRatedSeller']),
      sellerRatedBuyer: _parseBool(map['sellerRatedBuyer']),
      createdAt: _parseDateTime(map['createdAt']),
      updatedAt: _parseDateTime(map['updatedAt']),
      completedAt: _parseOptionalDateTime(map['completedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'listingId': listingId,
      'listingTitle': listingTitle,
      'listingPrice': listingPrice,
      'listingPhotoUrl': listingPhotoUrl,
      'buyerId': buyerId,
      'buyerName': buyerName,
      'sellerId': sellerId,
      'sellerName': sellerName,
      'participants': [buyerId, sellerId],
      'meetupSpot': meetupSpot,
      'status': status.name,
      'sellerHandedOver': sellerHandedOver,
      'buyerReceived': buyerReceived,
      'buyerRatedSeller': buyerRatedSeller,
      'sellerRatedBuyer': sellerRatedBuyer,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      if (completedAt != null) 'completedAt': Timestamp.fromDate(completedAt!),
    };
  }

  OrderModel copyWith({
    DealOrderStatus? status,
    bool? sellerHandedOver,
    bool? buyerReceived,
    bool? buyerRatedSeller,
    bool? sellerRatedBuyer,
    DateTime? updatedAt,
    DateTime? completedAt,
  }) {
    return OrderModel(
      id: id,
      listingId: listingId,
      listingTitle: listingTitle,
      listingPrice: listingPrice,
      listingPhotoUrl: listingPhotoUrl,
      buyerId: buyerId,
      buyerName: buyerName,
      sellerId: sellerId,
      sellerName: sellerName,
      meetupSpot: meetupSpot,
      status: status ?? this.status,
      sellerHandedOver: sellerHandedOver ?? this.sellerHandedOver,
      buyerReceived: buyerReceived ?? this.buyerReceived,
      buyerRatedSeller: buyerRatedSeller ?? this.buyerRatedSeller,
      sellerRatedBuyer: sellerRatedBuyer ?? this.sellerRatedBuyer,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      completedAt: completedAt ?? this.completedAt,
    );
  }
}
