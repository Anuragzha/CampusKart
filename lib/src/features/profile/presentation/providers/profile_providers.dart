import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:campus_kart/src/core/services/firebase_runtime.dart';
import 'package:campus_kart/src/features/auth/presentation/providers/auth_providers.dart';
import 'package:campus_kart/src/features/profile/data/user_model.dart';
import 'package:campus_kart/src/features/profile/data/user_repository.dart';

// ── Repository provider ───────────────────────────────────────────────────

final _sharedMockUserRepo = MockUserRepository();

/// Provides the active [UserRepository] singleton.
final userRepositoryProvider = Provider<UserRepository>((ref) {
  final isDemo = ref.watch(demoModeProvider);
  if (isFirebaseReady && !isDemo) {
    return FirestoreUserRepository();
  }
  return _sharedMockUserRepo;
});

// ── Profile stream providers ──────────────────────────────────────────────

/// Streams the profile of a user by [uid].
final userProfileStreamProvider = StreamProvider.autoDispose
    .family<UserModel?, String>((ref, uid) {
      final repo = ref.watch(userRepositoryProvider);
      return repo.streamUser(uid);
    });

/// Streams the current active user's own profile.
final currentUserProfileProvider = StreamProvider.autoDispose<UserModel?>((
  ref,
) {
  final uid = ref.watch(activeUserIdProvider);
  final repo = ref.watch(userRepositoryProvider);
  return repo.streamUser(uid);
});
