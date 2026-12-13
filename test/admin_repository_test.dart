import 'package:flutter_test/flutter_test.dart';
import 'package:campus_kart/src/features/admin/data/admin_repository.dart';
import 'package:campus_kart/src/features/chat/data/chat_model.dart';
import 'package:campus_kart/src/features/chat/data/chat_repository.dart';
import 'package:campus_kart/src/features/chat/data/message_model.dart';
import 'package:campus_kart/src/features/listings/data/listing_model.dart';
import 'package:campus_kart/src/features/notifications/data/notification_model.dart';
import 'package:campus_kart/src/features/notifications/data/notification_repository.dart';
import 'package:campus_kart/src/features/orders/data/order_model.dart';
import 'package:campus_kart/src/features/orders/data/order_repository.dart';
import 'package:campus_kart/src/features/orders/data/rating_repository.dart';
import 'package:campus_kart/src/features/orders/data/review_model.dart';
import 'package:campus_kart/src/features/profile/data/user_model.dart';

void main() {
  test('AdminRepository starts empty until loadDemoData or Firestore sync', () {
    final repo = AdminRepository();
    expect(repo.isDemoMode, isFalse);
    expect(repo.moderationItems, isEmpty);
    expect(repo.students, isEmpty);
    expect(repo.reports, isEmpty);
    expect(repo.meetupSpots, isEmpty);

    repo.loadDemoData();
    expect(repo.isDemoMode, isTrue);
    expect(repo.moderationItems, isNotEmpty);
    expect(repo.students, isNotEmpty);
    expect(repo.reports, isNotEmpty);
    expect(repo.meetupSpots, isNotEmpty);

    repo.clearAll();
    expect(repo.isDemoMode, isFalse);
    expect(repo.moderationItems, isEmpty);
    expect(repo.students, isEmpty);
  });

  test('UserModel, ListingModel, and ChatModel handle defensive Firestore values', () {
    final user = UserModel.fromMap({
      'displayName': 'Admin Moderator',
      'email': 'admin@campuskart.com',
      'role': 'admin',
      'isVerified': 'true',
      'isSuspended': 'false',
    }, 'admin-uid');

    expect(user.role, 'admin');
    expect(user.isVerified, isTrue);
    expect(user.isSuspended, isFalse);

    final listing = ListingModel.fromMap({
      'title': 'Casio fx-991EX',
      'price': 950,
      'isFeatured': 'true',
      'isNegotiable': 0,
      'createdAt': '2026-12-01T10:00:00Z',
      'specs': {'Year': 2025, 'Working': true},
    }, 'lst-1');

    expect(listing.isFeatured, isTrue);
    expect(listing.isNegotiable, isFalse);
    expect(listing.specs['Year'], '2025');
    expect(listing.specs['Working'], 'true');

    final chat = ChatModel.fromMap({
      'buyerId': 'u1',
      'sellerId': 'u2',
      'listingId': 'lst-1',
      'unreadCounts': {'u1': 2.0, 'u2': 0},
    }, 'chat-1');

    expect(chat.unreadCounts['u1'], 2);
  });

  test('AppNotificationModel and MockNotificationRepository manage unread alerts', () async {
    final parsed = AppNotificationModel.fromMap({
      'recipientUid': 'u1',
      'title': 'Message from Kabir',
      'body': 'Is the calculator available?',
      'type': 'message',
      'isRead': 'false',
      'createdAt': '2026-12-13T10:00:00Z',
    }, 'notif-1');
    expect(parsed.type, CampusNotificationType.message);
    expect(parsed.isRead, isFalse);

    final repo = MockNotificationRepository();
    addTearDown(repo.dispose);

    await repo.sendNotification(
      AppNotificationModel(
        id: 'notif-test',
        recipientUid: 'current-user',
        title: 'Test Alert',
        body: 'Listing approved',
        type: CampusNotificationType.moderation,
        createdAt: DateTime.now(),
      ),
    );
    final items = await repo.watchNotifications('current-user').first;
    expect(items.any((e) => e.id == 'notif-test'), isTrue);

    await repo.markAllAsRead('current-user');
    final afterRead = await repo.watchNotifications('current-user').first;
    expect(afterRead.every((e) => e.isRead), isTrue);
  });

  test('Orders, Peer Ratings, and Chat Seen receipts work end-to-end', () async {
    final emptyUser = UserModel.fromMap({'displayName': 'Buyer'}, 'b1');
    expect(emptyUser.rating, 0.0);

    final listing = ListingModel(
      id: 'lst-book',
      sellerId: 's1',
      title: 'DSA Handbook',
      description: 'Clean copy',
      price: 350,
      condition: ListingCondition.good,
      category: 'Books',
      photoUrls: const [],
      status: ListingStatus.active,
      location: 'Central Library',
      createdAt: DateTime.now(),
      sellerName: 'Seller One',
    );

    final chatRepo = MockChatRepository();
    addTearDown(chatRepo.dispose);

    final chatId = await chatRepo.createOrGetChat(
      listing: listing,
      buyerId: 'b1',
      buyerName: 'Buyer One',
    );
    final initialMsgs = await chatRepo.getMessages(chatId).first;
    expect(initialMsgs, isEmpty);

    await chatRepo.sendMessage(
      chatId: chatId,
      message: MessageModel(
        messageId: '',
        senderId: 'b1',
        text: 'Can we meet at 4 PM?',
        timestamp: DateTime.now(),
        isAiSuggested: false,
      ),
    );
    final transitioned = await chatRepo.markMessagesAsSeen(
      chatId: chatId,
      viewerUid: 's1',
      viewerName: 'Seller One',
    );
    expect(transitioned, isTrue);
    final msgsAfterSeen = await chatRepo.getMessages(chatId).first;
    expect(msgsAfterSeen.first.isSeen, isTrue);

    final orderRepo = MockOrderRepository();
    addTearDown(orderRepo.dispose);
    final order = await orderRepo.reserveListingForBuyer(
      listing: listing,
      buyerId: 'b1',
      buyerName: 'Buyer One',
      chatId: chatId,
    );
    expect(order.status, DealOrderStatus.reserved);
    await orderRepo.markHandedOverBySeller(order, chatId: chatId);
    await orderRepo.confirmReceivedByBuyer(order, chatId: chatId);

    final buyerOrders = await orderRepo.watchOrdersForUser('b1').first;
    final unrelatedOrders = await orderRepo.watchOrdersForUser('other').first;
    expect(buyerOrders.single.status, DealOrderStatus.completed);
    expect(unrelatedOrders, isEmpty);

    final ratingRepo = MockRatingRepository();
    addTearDown(ratingRepo.dispose);
    await ratingRepo.submitReview(
      review: ReviewModel(
        id: ReviewModel.docIdFor(order.id, 'b1'),
        orderId: order.id,
        listingId: listing.id,
        listingTitle: listing.title,
        raterUid: 'b1',
        raterName: 'Buyer One',
        targetUid: 's1',
        rating: 5,
        comment: 'Smooth meetup',
        createdAt: DateTime.now(),
      ),
      raterIsBuyer: true,
    );
    final sellerReviews = await ratingRepo.watchReviewsForUser('s1').first;
    expect(sellerReviews.single.rating, 5);
  });
}

