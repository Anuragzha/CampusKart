import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:campus_kart/src/features/auth/presentation/providers/auth_providers.dart';
import 'package:campus_kart/src/features/orders/data/order_model.dart';
import 'package:campus_kart/src/features/orders/data/review_model.dart';
import 'package:campus_kart/src/features/orders/presentation/providers/order_providers.dart';

/// Opens a clean 1-5 star peer rating dialog for a completed [order].
Future<void> showRatePeerDialog({
  required BuildContext context,
  required WidgetRef ref,
  required OrderModel order,
  required String currentUid,
}) async {
  final raterIsBuyer = order.buyerId == currentUid;
  final peerUid = raterIsBuyer ? order.sellerId : order.buyerId;
  final peerName = raterIsBuyer ? order.sellerName : order.buyerName;
  final peerRole = raterIsBuyer ? 'Seller' : 'Buyer';

  int selectedStars = 5;
  final commentController = TextEditingController();
  var isSubmitting = false;

  await showDialog<void>(
    context: context,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Text(
              'Rate $peerRole',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
              ),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Share your meetup experience with $peerName for "${order.listingTitle}".',
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF475569),
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (idx) {
                      final starNum = idx + 1;
                      final active = starNum <= selectedStars;
                      return IconButton(
                        onPressed: isSubmitting
                            ? null
                            : () => setDialogState(
                                () => selectedStars = starNum,
                              ),
                        icon: Icon(
                          active
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          color: active
                              ? const Color(0xFFD97706)
                              : const Color(0xFFCBD5E1),
                          size: 32,
                        ),
                      );
                    }),
                  ),
                  Center(
                    child: Text(
                      '$selectedStars out of 5 stars',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: commentController,
                    maxLines: 3,
                    maxLength: 200,
                    style: const TextStyle(
                      color: Color(0xFF0F172A),
                      fontSize: 13.5,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Optional feedback (e.g. punctual meetup)',
                      hintStyle: const TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 12.5,
                      ),
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFF2563EB)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: isSubmitting
                    ? null
                    : () async {
                        setDialogState(() => isSubmitting = true);
                        try {
                          final raterName =
                              ref.read(currentUserDisplayNameProvider) ??
                              (raterIsBuyer
                                  ? order.buyerName
                                  : order.sellerName);
                          await ref
                              .read(ratingRepositoryProvider)
                              .submitReview(
                                review: ReviewModel(
                                  id: ReviewModel.docIdFor(
                                    order.id,
                                    currentUid,
                                  ),
                                  orderId: order.id,
                                  listingId: order.listingId,
                                  listingTitle: order.listingTitle,
                                  raterUid: currentUid,
                                  raterName: raterName,
                                  targetUid: peerUid,
                                  rating: selectedStars,
                                  comment: commentController.text.trim(),
                                  createdAt: DateTime.now(),
                                ),
                                raterIsBuyer: raterIsBuyer,
                              );
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Submitted $selectedStars-star rating for $peerName.',
                                ),
                                backgroundColor: const Color(0xFF059669),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        } catch (e) {
                          setDialogState(() => isSubmitting = false);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Could not submit rating: $e'),
                                backgroundColor: const Color(0xFFDC2626),
                              ),
                            );
                          }
                        }
                      },
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF0F172A),
                ),
                child: isSubmitting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Submit Rating'),
              ),
            ],
          );
        },
      );
    },
  );
  commentController.dispose();
}
