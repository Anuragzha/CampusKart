import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:campus_kart/src/core/services/firebase_runtime.dart';
import 'package:campus_kart/src/features/auth/presentation/providers/auth_providers.dart';
import 'package:campus_kart/src/features/orders/data/order_model.dart';
import 'package:campus_kart/src/features/orders/data/order_repository.dart';
import 'package:campus_kart/src/features/orders/data/rating_repository.dart';
import 'package:campus_kart/src/features/orders/data/review_model.dart';

final _sharedMockOrderRepo = MockOrderRepository();
final _sharedMockRatingRepo = MockRatingRepository();

final orderRepositoryProvider = Provider<OrderRepository>((ref) {
  final isDemo = ref.watch(demoModeProvider);
  if (isFirebaseReady && !isDemo) {
    return FirestoreOrderRepository();
  }
  return _sharedMockOrderRepo;
});

final ratingRepositoryProvider = Provider<RatingRepository>((ref) {
  final isDemo = ref.watch(demoModeProvider);
  if (isFirebaseReady && !isDemo) {
    return FirestoreRatingRepository();
  }
  return _sharedMockRatingRepo;
});

/// Live orders/handoffs where the active user is either buyer or seller.
final userOrdersStreamProvider = StreamProvider.autoDispose<List<OrderModel>>((
  ref,
) {
  final isDemo = ref.watch(demoModeProvider);
  final uid = isDemo
      ? ref.watch(activeUserIdProvider)
      : ref.watch(currentUserIdProvider);
  if (uid == null) return Stream.value(const []);

  final repo = ref.watch(orderRepositoryProvider);
  return repo.watchOrdersForUser(uid);
});

/// Watches reservation/handoff state strictly for one (listingId, buyerId) chat.
final chatOrderStreamProvider = StreamProvider.autoDispose
    .family<OrderModel?, ({String listingId, String buyerId})>((ref, args) {
      final repo = ref.watch(orderRepositoryProvider);
      return repo.watchOrderForChat(
        listingId: args.listingId,
        buyerId: args.buyerId,
      );
    });

/// Live verified peer reviews for any [targetUid].
final userReviewsStreamProvider = StreamProvider.autoDispose
    .family<List<ReviewModel>, String>((ref, targetUid) {
      if (targetUid.isEmpty) return Stream.value(const []);
      final repo = ref.watch(ratingRepositoryProvider);
      return repo.watchReviewsForUser(targetUid);
    });

/// Computed real average rating and count for [targetUid].
final userRatingSummaryProvider =
    Provider.autoDispose.family<({double average, int count}), String>((
      ref,
      targetUid,
    ) {
      final reviews =
          ref.watch(userReviewsStreamProvider(targetUid)).valueOrNull ??
          const [];
      if (reviews.isEmpty) {
        return (average: 0.0, count: 0);
      }
      final sum = reviews.fold<int>(0, (acc, r) => acc + r.rating);
      return (average: sum / reviews.length, count: reviews.length);
    });
