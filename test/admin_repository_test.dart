import 'package:flutter_test/flutter_test.dart';
import 'package:campus_kart/src/features/admin/data/admin_repository.dart';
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

  test('UserModel.fromMap safely parses boolean and string flags', () {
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
  });
}
