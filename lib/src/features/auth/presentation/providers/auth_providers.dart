import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:campus_kart/src/core/services/firebase_runtime.dart';
import 'package:campus_kart/src/features/auth/data/auth_repository.dart';

// ── Repository provider ───────────────────────────────────────────────────

final _sharedMockAuthRepo = MockAuthRepository();
final _sharedFirebaseAuthRepo = FirebaseAuthRepository();

/// Provides the active [AuthRepository] singleton:
/// uses [FirebaseAuthRepository] when Firebase is configured and not in demo mode,
/// or [MockAuthRepository] in offline demo / widget test mode.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final isDemo = ref.watch(demoModeProvider);
  if (isFirebaseReady && !isDemo) {
    return _sharedFirebaseAuthRepo;
  }
  return _sharedMockAuthRepo;
});

// ── Auth state stream ─────────────────────────────────────────────────────

/// Emits the current [AuthUser] (or null) whenever auth state changes.
final authStateProvider = StreamProvider<AuthUser?>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges;
});

// ── Convenience derived providers ─────────────────────────────────────────

/// True when a user is signed in.
final isSignedInProvider = Provider<bool>((ref) {
  return ref.watch(authStateProvider).valueOrNull != null;
});

/// The current user's UID, or null when signed out.
final currentUserIdProvider = Provider<String?>((ref) {
  return ref.watch(authStateProvider).valueOrNull?.uid;
});

/// Active user UID used across user-scoped streams.
final activeUserIdProvider = Provider<String>((ref) {
  return ref.watch(currentUserIdProvider) ?? MockAuthRepository.demoStudent.uid;
});

/// The current user's display name, or null.
final currentUserDisplayNameProvider = Provider<String?>((ref) {
  return ref.watch(authStateProvider).valueOrNull?.displayName;
});

/// The current user's email, or null.
final currentUserEmailProvider = Provider<String?>((ref) {
  return ref.watch(authStateProvider).valueOrNull?.email;
});
