import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a CampusKart user profile stored in Firestore or local mock store.
class UserModel {
  const UserModel({
    required this.uid,
    required this.displayName,
    required this.email,
    required this.photoUrl,
    required this.campusLocation,
    required this.listingsCount,
    required this.joinedAt,
    this.rollNumber = '23UCS102',
    this.department = 'BTech CSE',
    this.semester = '6th Semester',
    this.isVerified = true,
    this.isSuspended = false,
    this.dealsCompleted = 0,
    this.rating = 4.9,
    this.favorites = const [],
    this.role = 'student',
  });

  final String uid;
  final String displayName;
  final String email;
  final String photoUrl;
  final String campusLocation;
  final int listingsCount;
  final DateTime joinedAt;
  final String rollNumber;
  final String department;
  final String semester;
  final bool isVerified;
  final bool isSuspended;
  final int dealsCompleted;
  final double rating;
  final List<String> favorites;
  final String role;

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

  factory UserModel.fromMap(Map<String, dynamic> map, String docId) {
    return UserModel(
      uid: docId,
      displayName: map['displayName'] as String? ?? '',
      email: map['email'] as String? ?? '',
      photoUrl: map['photoUrl'] as String? ?? '',
      campusLocation: map['campusLocation'] as String? ?? '',
      listingsCount: (map['listingsCount'] as num?)?.toInt() ?? 0,
      joinedAt: map['joinedAt'] is Timestamp
          ? (map['joinedAt'] as Timestamp).toDate()
          : (map['joinedAt'] is DateTime
                ? map['joinedAt'] as DateTime
                : DateTime.now()),
      rollNumber: map['rollNumber'] as String? ?? 'BUEST-ID',
      department: map['department'] as String? ?? 'BUEST Student',
      semester: map['semester'] as String? ?? 'Campus Member',
      isVerified: _parseBool(map['isVerified'], fallback: true),
      isSuspended: _parseBool(map['isSuspended'], fallback: false),
      dealsCompleted: (map['dealsCompleted'] as num?)?.toInt() ?? 0,
      rating: (map['rating'] as num?)?.toDouble() ?? 4.9,
      favorites: List<String>.from(map['favorites'] as List? ?? const []),
      role: (map['role'] as String? ?? 'student').trim(),
    );
  }

  factory UserModel.fromDocumentSnapshot(DocumentSnapshot doc) {
    return UserModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
  }

  // ── Firestore serialization ───────────────────────────────────────────────

  Map<String, dynamic> toMap() {
    return {
      'displayName': displayName,
      'email': email,
      'photoUrl': photoUrl,
      'campusLocation': campusLocation,
      'listingsCount': listingsCount,
      'joinedAt': Timestamp.fromDate(joinedAt),
      'rollNumber': rollNumber,
      'department': department,
      'semester': semester,
      'isVerified': isVerified,
      'isSuspended': isSuspended,
      'dealsCompleted': dealsCompleted,
      'rating': rating,
      'favorites': favorites,
      'role': role,
    };
  }

  // ── CopyWith ──────────────────────────────────────────────────────────────

  UserModel copyWith({
    String? uid,
    String? displayName,
    String? email,
    String? photoUrl,
    String? campusLocation,
    int? listingsCount,
    DateTime? joinedAt,
    String? rollNumber,
    String? department,
    String? semester,
    bool? isVerified,
    bool? isSuspended,
    int? dealsCompleted,
    double? rating,
    List<String>? favorites,
    String? role,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      photoUrl: photoUrl ?? this.photoUrl,
      campusLocation: campusLocation ?? this.campusLocation,
      listingsCount: listingsCount ?? this.listingsCount,
      joinedAt: joinedAt ?? this.joinedAt,
      rollNumber: rollNumber ?? this.rollNumber,
      department: department ?? this.department,
      semester: semester ?? this.semester,
      isVerified: isVerified ?? this.isVerified,
      isSuspended: isSuspended ?? this.isSuspended,
      dealsCompleted: dealsCompleted ?? this.dealsCompleted,
      rating: rating ?? this.rating,
      favorites: favorites ?? this.favorites,
      role: role ?? this.role,
    );
  }

  @override
  String toString() =>
      'UserModel(uid: $uid, displayName: $displayName, email: $email)';
}
