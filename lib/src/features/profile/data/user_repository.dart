import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:campus_kart/src/features/profile/data/user_model.dart';

// ── Abstract contract ─────────────────────────────────────────────────────

/// Repository interface for user profile operations.
abstract class UserRepository {
  /// Fetch a user profile by [uid].
  Future<UserModel?> getUserById(String uid);

  /// Stream a user profile for real-time updates.
  Stream<UserModel?> streamUser(String uid);

  /// Create or overwrite a user profile document.
  Future<void> setUser(UserModel user);

  /// Update specific fields on a user profile.
  Future<void> updateUser(String uid, Map<String, dynamic> fields);

  /// Increment the [listingsCount] for a user.
  Future<void> incrementListingsCount(String uid);

  /// Toggle a listing ID inside the user's [favorites] watchlist.
  Future<void> toggleFavorite(String uid, String listingId, bool add);

  /// Ensures a profile document exists for an authenticated user.
  Future<void> ensureUserProfile({
    required String uid,
    required String email,
    required String displayName,
    String? rollNumber,
    String? campusLocation,
  });
}

// ── In-memory Mock implementation ─────────────────────────────────────────

class MockUserRepository implements UserRepository {
  MockUserRepository() {
    _seedUsers();
  }

  final Map<String, UserModel> _users = {};
  final StreamController<Map<String, UserModel>> _controller =
      StreamController<Map<String, UserModel>>.broadcast();

  void _notify() {
    if (!_controller.isClosed) {
      _controller.add(Map.unmodifiable(_users));
    }
  }

  void _seedUsers() {
    final now = DateTime.now();
    final seeded = [
      UserModel(
        uid: 'current-user',
        displayName: 'Anurag Jha',
        email: '23ucs102@buest.edu.in',
        photoUrl: '',
        campusLocation: 'Block B Hostel',
        listingsCount: 4,
        joinedAt: now.subtract(const Duration(days: 220)),
        rollNumber: '23UCS102',
        department: 'BTech CSE',
        semester: '6th Semester',
        isVerified: true,
        dealsCompleted: 12,
        rating: 4.9,
      ),
      UserModel(
        uid: 'seller-1',
        displayName: 'Aarav Sharma',
        email: '22uec041@buest.edu.in',
        photoUrl: '',
        campusLocation: 'Central Library',
        listingsCount: 3,
        joinedAt: now.subtract(const Duration(days: 340)),
        rollNumber: '22UEC041',
        department: 'BTech ECE',
        semester: '8th Semester',
        isVerified: true,
        dealsCompleted: 19,
        rating: 4.8,
      ),
      UserModel(
        uid: 'seller-2',
        displayName: 'Priya Verma',
        email: '23ucs088@buest.edu.in',
        photoUrl: '',
        campusLocation: 'Girls Hostel 1',
        listingsCount: 2,
        joinedAt: now.subtract(const Duration(days: 190)),
        rollNumber: '23UCS088',
        department: 'BTech CSE',
        semester: '6th Semester',
        isVerified: true,
        dealsCompleted: 9,
        rating: 5.0,
      ),
      UserModel(
        uid: 'seller-3',
        displayName: 'Rohan Thakur',
        email: '23ume019@buest.edu.in',
        photoUrl: '',
        campusLocation: 'Block A Hostel Gate',
        listingsCount: 2,
        joinedAt: now.subtract(const Duration(days: 150)),
        rollNumber: '23UME019',
        department: 'BTech ME',
        semester: '6th Semester',
        isVerified: true,
        dealsCompleted: 6,
        rating: 4.7,
      ),
      UserModel(
        uid: 'seller-4',
        displayName: 'Neha Gupta',
        email: '24bph015@buest.edu.in',
        photoUrl: '',
        campusLocation: 'CSE Block Atrium',
        listingsCount: 1,
        joinedAt: now.subtract(const Duration(days: 90)),
        rollNumber: '24BPH015',
        department: 'B.Pharmacy',
        semester: '4th Semester',
        isVerified: true,
        dealsCompleted: 4,
        rating: 4.9,
      ),
      UserModel(
        uid: 'seller-5',
        displayName: 'Kabir Mehta',
        email: '23uit054@buest.edu.in',
        photoUrl: '',
        campusLocation: 'Block B Hostel Gate',
        listingsCount: 1,
        joinedAt: now.subtract(const Duration(days: 120)),
        rollNumber: '23UIT054',
        department: 'BTech IT',
        semester: '6th Semester',
        isVerified: true,
        dealsCompleted: 5,
        rating: 4.8,
      ),
      UserModel(
        uid: 'seller-6',
        displayName: 'Simran Kaur',
        email: '24bph062@buest.edu.in',
        photoUrl: '',
        campusLocation: 'Girls Hostel 2 Gate',
        listingsCount: 1,
        joinedAt: now.subtract(const Duration(days: 75)),
        rollNumber: '24BPH062',
        department: 'B.Pharmacy',
        semester: '4th Semester',
        isVerified: true,
        dealsCompleted: 3,
        rating: 4.8,
      ),
    ];

    for (final user in seeded) {
      _users[user.uid] = user;
    }
  }

  @override
  Future<UserModel?> getUserById(String uid) async => _users[uid];

  @override
  Stream<UserModel?> streamUser(String uid) async* {
    yield _users[uid];
    yield* _controller.stream.map((map) => map[uid]);
  }

  @override
  Future<void> setUser(UserModel user) async {
    _users[user.uid] = user;
    _notify();
  }

  @override
  Future<void> updateUser(String uid, Map<String, dynamic> fields) async {
    final existing = _users[uid];
    if (existing == null) return;
    _users[uid] = existing.copyWith(
      displayName: fields['displayName'] as String?,
      email: fields['email'] as String?,
      campusLocation: fields['campusLocation'] as String?,
      department: fields['department'] as String?,
      rollNumber: fields['rollNumber'] as String?,
    );
    _notify();
  }

  @override
  Future<void> incrementListingsCount(String uid) async {
    final existing = _users[uid];
    if (existing == null) return;
    _users[uid] = existing.copyWith(listingsCount: existing.listingsCount + 1);
    _notify();
  }

  @override
  Future<void> toggleFavorite(String uid, String listingId, bool add) async {
    final existing = _users[uid];
    if (existing == null) return;
    final next = Set<String>.from(existing.favorites);
    if (add) {
      next.add(listingId);
    } else {
      next.remove(listingId);
    }
    _users[uid] = existing.copyWith(favorites: next.toList());
    _notify();
  }

  @override
  Future<void> ensureUserProfile({
    required String uid,
    required String email,
    required String displayName,
    String? rollNumber,
    String? campusLocation,
  }) async {
    if (_users.containsKey(uid)) return;
    _users[uid] = UserModel(
      uid: uid,
      displayName: displayName,
      email: email,
      photoUrl: '',
      campusLocation: campusLocation ?? 'BUEST Campus',
      listingsCount: 0,
      joinedAt: DateTime.now(),
      rollNumber: rollNumber ?? email.split('@').first.toUpperCase(),
      department: 'BUEST Student',
      semester: 'Active Member',
      isVerified: true,
    );
    _notify();
  }
}

// ── Firestore implementation ──────────────────────────────────────────────

class FirestoreUserRepository implements UserRepository {
  FirestoreUserRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _usersRef =>
      _firestore.collection('users');

  @override
  Future<UserModel?> getUserById(String uid) async {
    final doc = await _usersRef.doc(uid).get();
    if (!doc.exists) return null;
    return UserModel.fromDocumentSnapshot(doc);
  }

  @override
  Stream<UserModel?> streamUser(String uid) {
    return _usersRef
        .doc(uid)
        .snapshots()
        .map((doc) => doc.exists ? UserModel.fromDocumentSnapshot(doc) : null);
  }

  @override
  Future<void> setUser(UserModel user) async {
    await _usersRef.doc(user.uid).set(user.toMap(), SetOptions(merge: true));
  }

  @override
  Future<void> updateUser(String uid, Map<String, dynamic> fields) async {
    await _usersRef.doc(uid).update(fields);
  }

  @override
  Future<void> incrementListingsCount(String uid) async {
    await _usersRef.doc(uid).set(
      {'listingsCount': FieldValue.increment(1)},
      SetOptions(merge: true),
    );
  }

  @override
  Future<void> toggleFavorite(String uid, String listingId, bool add) async {
    await _usersRef.doc(uid).set(
      {
        'favorites': add
            ? FieldValue.arrayUnion([listingId])
            : FieldValue.arrayRemove([listingId]),
      },
      SetOptions(merge: true),
    );
  }

  @override
  Future<void> ensureUserProfile({
    required String uid,
    required String email,
    required String displayName,
    String? rollNumber,
    String? campusLocation,
  }) async {
    final docRef = _usersRef.doc(uid);
    final existing = await docRef.get();
    if (existing.exists) return;

    final derivedRoll = (rollNumber != null && rollNumber.trim().isNotEmpty)
        ? rollNumber.trim().toUpperCase()
        : email.split('@').first.toUpperCase();

    await docRef.set(
      UserModel(
        uid: uid,
        displayName: displayName.trim().isEmpty ? 'BUEST Student' : displayName.trim(),
        email: email.trim().toLowerCase(),
        photoUrl: '',
        campusLocation: campusLocation ?? 'BUEST Campus',
        listingsCount: 0,
        joinedAt: DateTime.now(),
        rollNumber: derivedRoll.isEmpty ? 'BUEST-ID' : derivedRoll,
        department: 'BUEST Student',
        semester: 'Active Member',
        isVerified: true,
      ).toMap(),
    );
  }
}
