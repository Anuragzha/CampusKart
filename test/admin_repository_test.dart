import 'package:flutter_test/flutter_test.dart';
import 'package:campus_kart/src/features/admin/data/admin_repository.dart';
import 'package:campus_kart/src/features/chat/data/chat_model.dart';
import 'package:campus_kart/src/features/listings/data/listing_model.dart';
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
}

