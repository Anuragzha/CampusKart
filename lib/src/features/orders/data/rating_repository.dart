import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:campus_kart/src/features/orders/data/review_model.dart';

/// Contract for submitting and reading peer ratings after completed deals.
abstract class RatingRepository {
  Stream<List<ReviewModel>> watchReviewsForUser(String targetUid);
  Future<void> submitReview({
    required ReviewModel review,
    required bool raterIsBuyer,
  });
  void dispose();
}

/// In-memory review store for tests.
class MockRatingRepository implements RatingRepository {
  final Map<String, ReviewModel> _reviews = {};
  final StreamController<List<ReviewModel>> _controller =
      StreamController<List<ReviewModel>>.broadcast();

  void _emit() {
    if (!_controller.isClosed) {
      final list = _reviews.values.toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      _controller.add(list);
    }
  }

  @override
  Stream<List<ReviewModel>> watchReviewsForUser(String targetUid) async* {
    List<ReviewModel> filter(List<ReviewModel> all) =>
        all.where((r) => r.targetUid == targetUid).toList();

    yield filter(
      _reviews.values.toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
    );
    yield* _controller.stream.map(filter);
  }

  @override
  Future<void> submitReview({
    required ReviewModel review,
    required bool raterIsBuyer,
  }) async {
    final docId = ReviewModel.docIdFor(review.orderId, review.raterUid);
    _reviews[docId] = review;
    _emit();
  }

  @override
  void dispose() {
    unawaited(_controller.close());
  }
}

/// Live Firestore peer rating service backed by `reviews/{orderId}_{raterUid}`.
class FirestoreRatingRepository implements RatingRepository {
  FirestoreRatingRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _reviewsRef =>
      _firestore.collection('reviews');

  @override
  Stream<List<ReviewModel>> watchReviewsForUser(String targetUid) {
    if (targetUid.isEmpty) return Stream.value(const []);
    return _reviewsRef
        .where('targetUid', isEqualTo: targetUid)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => ReviewModel.fromMap(doc.data(), doc.id))
              .toList(),
        );
  }

  @override
  Future<void> submitReview({
    required ReviewModel review,
    required bool raterIsBuyer,
  }) async {
    final docId = ReviewModel.docIdFor(review.orderId, review.raterUid);
    final batch = _firestore.batch();
    batch.set(_reviewsRef.doc(docId), <String, dynamic>{
      ...review.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.update(_firestore.collection('orders').doc(review.orderId), {
      raterIsBuyer ? 'buyerRatedSeller' : 'sellerRatedBuyer': true,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();

    try {
      await _firestore.collection('notifications').add(<String, dynamic>{
        'recipientUid': review.targetUid,
        'senderUid': review.raterUid,
        'title': 'New ${review.rating}-Star Rating Received',
        'body':
            '${review.raterName} rated you ${review.rating}/5 for "${review.listingTitle}".',
        'type': 'account',
        'route': '/history',
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }

  @override
  void dispose() {}
}
