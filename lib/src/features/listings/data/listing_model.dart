import 'package:cloud_firestore/cloud_firestore.dart';

// ── Enums ─────────────────────────────────────────────────────────────────

enum ListingCondition {
  newItem,
  likeNew,
  good,
  fair;

  String get label {
    switch (this) {
      case ListingCondition.newItem:
        return 'New';
      case ListingCondition.likeNew:
        return 'Like New';
      case ListingCondition.good:
        return 'Good';
      case ListingCondition.fair:
        return 'Fair';
    }
  }

  static ListingCondition fromString(String value) {
    final normalized = value.trim().toLowerCase();
    return ListingCondition.values.firstWhere(
      (e) =>
          e.name.toLowerCase() == normalized ||
          e.label.toLowerCase() == normalized ||
          (normalized == 'used' && e == ListingCondition.good),
      orElse: () => ListingCondition.good,
    );
  }
}

enum ListingStatus {
  active,
  reserved,
  sold;

  String get label {
    switch (this) {
      case ListingStatus.active:
        return 'Active';
      case ListingStatus.reserved:
        return 'Reserved';
      case ListingStatus.sold:
        return 'Sold';
    }
  }

  static ListingStatus fromString(String value) {
    final normalized = value.trim().toLowerCase();
    return ListingStatus.values.firstWhere(
      (e) => e.name.toLowerCase() == normalized || e.label.toLowerCase() == normalized,
      orElse: () => ListingStatus.active,
    );
  }
}

// ── Model ─────────────────────────────────────────────────────────────────

/// Represents a marketplace listing.
class ListingModel {
  const ListingModel({
    required this.id,
    required this.sellerId,
    required this.title,
    required this.description,
    required this.price,
    required this.condition,
    required this.category,
    required this.photoUrls,
    required this.status,
    required this.location,
    required this.createdAt,
    this.isFeatured = false,
    this.isNegotiable = true,
    this.sellerName = 'Student Seller',
    this.sellerHandle = '@campus_user',
    this.specs = const {},
    this.reservedBuyerId = '',
  });

  final String id;
  final String sellerId;
  final String title;
  final String description;
  final double price;
  final ListingCondition condition;
  final String category;
  final List<String> photoUrls;
  final ListingStatus status;
  final String location;
  final DateTime createdAt;
  final bool isFeatured;
  final bool isNegotiable;
  final String sellerName;
  final String sellerHandle;
  final Map<String, String> specs;
  final String reservedBuyerId;

  // ── Firestore deserialization ─────────────────────────────────────────────

  static bool _parseBool(dynamic value, {required bool fallback}) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final lower = value.trim().toLowerCase();
      if (lower == 'true' || lower == '1' || lower == 'yes') return true;
      if (lower == 'false' || lower == '0' || lower == 'no') return false;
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

  factory ListingModel.fromMap(Map<String, dynamic> map, String docId) {
    final rawSpecs = map['specs'];
    final parsedSpecs = <String, String>{};
    if (rawSpecs is Map) {
      rawSpecs.forEach((k, v) {
        if (k != null) {
          parsedSpecs[k.toString()] = v?.toString() ?? '';
        }
      });
    }

    return ListingModel(
      id: docId,
      sellerId: map['sellerId'] as String? ?? '',
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      condition: ListingCondition.fromString(
        map['condition'] as String? ?? 'good',
      ),
      category: map['category'] as String? ?? '',
      photoUrls: (map['photoUrls'] as List? ?? const [])
          .whereType<String>()
          .toList(),
      status: ListingStatus.fromString(map['status'] as String? ?? 'active'),
      location: map['location'] as String? ?? '',
      createdAt: _parseDateTime(map['createdAt']),
      isFeatured: _parseBool(map['isFeatured'], fallback: false),
      isNegotiable: _parseBool(map['isNegotiable'], fallback: true),
      sellerName: map['sellerName'] as String? ?? 'Student Seller',
      sellerHandle: map['sellerHandle'] as String? ?? '@campus_user',
      specs: parsedSpecs,
      reservedBuyerId: map['reservedBuyerId'] as String? ?? '',
    );
  }

  factory ListingModel.fromDocumentSnapshot(DocumentSnapshot doc) {
    return ListingModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
  }

  // ── Firestore serialization ───────────────────────────────────────────────

  Map<String, dynamic> toMap() {
    return {
      'sellerId': sellerId,
      'title': title,
      'description': description,
      'price': price,
      'condition': condition.name,
      'category': category,
      'photoUrls': photoUrls,
      'status': status.name,
      'location': location,
      'createdAt': Timestamp.fromDate(createdAt),
      'isFeatured': isFeatured,
      'isNegotiable': isNegotiable,
      'sellerName': sellerName,
      'sellerHandle': sellerHandle,
      'specs': specs,
      if (reservedBuyerId.isNotEmpty) 'reservedBuyerId': reservedBuyerId,
    };
  }

  // ── CopyWith ──────────────────────────────────────────────────────────────

  ListingModel copyWith({
    String? id,
    String? sellerId,
    String? title,
    String? description,
    double? price,
    ListingCondition? condition,
    String? category,
    List<String>? photoUrls,
    ListingStatus? status,
    String? location,
    DateTime? createdAt,
    bool? isFeatured,
    bool? isNegotiable,
    String? sellerName,
    String? sellerHandle,
    Map<String, String>? specs,
    String? reservedBuyerId,
  }) {
    return ListingModel(
      id: id ?? this.id,
      sellerId: sellerId ?? this.sellerId,
      title: title ?? this.title,
      description: description ?? this.description,
      price: price ?? this.price,
      condition: condition ?? this.condition,
      category: category ?? this.category,
      photoUrls: photoUrls ?? this.photoUrls,
      status: status ?? this.status,
      location: location ?? this.location,
      createdAt: createdAt ?? this.createdAt,
      isFeatured: isFeatured ?? this.isFeatured,
      isNegotiable: isNegotiable ?? this.isNegotiable,
      sellerName: sellerName ?? this.sellerName,
      sellerHandle: sellerHandle ?? this.sellerHandle,
      specs: specs ?? this.specs,
      reservedBuyerId: reservedBuyerId ?? this.reservedBuyerId,
    );
  }

  @override
  String toString() =>
      'ListingModel(id: $id, title: $title, price: $price, status: ${status.name})';
}
