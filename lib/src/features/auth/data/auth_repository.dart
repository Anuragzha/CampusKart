import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart' as fb;

/// Lightweight authenticated user identity decoupled from Firebase SDK types.
class AuthUser {
  const AuthUser({
    required this.uid,
    required this.email,
    required this.displayName,
  });

  final String uid;
  final String email;
  final String displayName;
}

// ── Abstract contract ─────────────────────────────────────────────────────

/// Repository interface for all authentication operations.
abstract class AuthRepository {
  /// Stream that emits the current [AuthUser] or null when signed out.
  Stream<AuthUser?> get authStateChanges;

  /// Sign in with [email] and [password].
  Future<AuthUser?> signInWithEmailAndPassword({
    required String email,
    required String password,
  });

  /// Register a new user with [email], [password] and [displayName].
  Future<AuthUser?> createUserWithEmailAndPassword({
    required String email,
    required String password,
    required String displayName,
  });

  /// Instant demo sign-in for BUEST CampusKart preview mode.
  Future<AuthUser?> signInAsDemoStudent();

  /// Send a password-reset email.
  Future<void> sendPasswordResetEmail({required String email});

  /// Sign out the current user.
  Future<void> signOut();

  /// Currently signed-in user, or null.
  AuthUser? get currentUser;
}

// ── In-Memory Mock Implementation ─────────────────────────────────────────

class MockAuthRepository implements AuthRepository {
  AuthUser? _currentUser;
  final StreamController<AuthUser?> _controller =
      StreamController<AuthUser?>.broadcast();

  static const AuthUser demoStudent = AuthUser(
    uid: 'current-user',
    email: '23ucs102@buest.edu.in',
    displayName: 'Anurag Jha',
  );

  void _emit(AuthUser? user) {
    _currentUser = user;
    if (!_controller.isClosed) {
      _controller.add(user);
    }
  }

  @override
  Stream<AuthUser?> get authStateChanges async* {
    yield _currentUser;
    yield* _controller.stream;
  }

  @override
  AuthUser? get currentUser => _currentUser;

  @override
  Future<AuthUser?> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final trimmed = email.trim().toLowerCase();
    if (trimmed.isEmpty || !trimmed.contains('@') || !trimmed.contains('.')) {
      throw const FormatException('Enter a valid campus email address.');
    }
    if (password.length < 6) {
      throw const FormatException('Password must be at least 6 characters.');
    }
    final localPart = trimmed.split('@').first;
    final formattedName = localPart == '23ucs102'
        ? 'Anurag Jha'
        : localPart
            .split(RegExp(r'[._-]'))
            .where((p) => p.isNotEmpty)
            .map((p) => '${p[0].toUpperCase()}${p.substring(1)}')
            .join(' ');
    final user = AuthUser(
      uid: 'current-user',
      email: trimmed,
      displayName: formattedName.isEmpty ? 'BUEST Student' : formattedName,
    );
    _emit(user);
    return user;
  }

  @override
  Future<AuthUser?> createUserWithEmailAndPassword({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final trimmedEmail = email.trim().toLowerCase();
    final trimmedName = displayName.trim();
    if (trimmedName.isEmpty) {
      throw const FormatException('Please enter your full name.');
    }
    if (trimmedEmail.isEmpty ||
        !trimmedEmail.contains('@') ||
        !trimmedEmail.contains('.')) {
      throw const FormatException('Enter a valid BUEST email address.');
    }
    if (password.length < 6) {
      throw const FormatException('Password must be at least 6 characters.');
    }
    final user = AuthUser(
      uid: 'current-user',
      email: trimmedEmail,
      displayName: trimmedName,
    );
    _emit(user);
    return user;
  }

  @override
  Future<AuthUser?> signInAsDemoStudent() async {
    _emit(demoStudent);
    return demoStudent;
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {
    if (!email.contains('@')) {
      throw const FormatException('Enter a valid email address.');
    }
  }

  @override
  Future<void> signOut() async {
    _emit(null);
  }
}

// ── Firebase implementation ───────────────────────────────────────────────

/// Concrete implementation backed by [fb.FirebaseAuth].
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({fb.FirebaseAuth? auth})
    : _auth = auth ?? fb.FirebaseAuth.instance;

  final fb.FirebaseAuth _auth;

  AuthUser? _mapUser(fb.User? user) {
    if (user == null) return null;
    final fallbackName = (user.email ?? '').split('@').first;
    return AuthUser(
      uid: user.uid,
      email: user.email ?? '',
      displayName: (user.displayName != null && user.displayName!.trim().isNotEmpty)
          ? user.displayName!.trim()
          : (fallbackName.isNotEmpty ? fallbackName : 'BUEST Student'),
    );
  }

  Never _rethrowReadable(fb.FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
      case 'invalid-credential':
        throw const FormatException(
          'Invalid email or password. Please check your credentials.',
        );
      case 'wrong-password':
        throw const FormatException('Incorrect password. Please try again.');
      case 'invalid-email':
        throw const FormatException('Enter a valid email address.');
      case 'email-already-in-use':
        throw const FormatException(
          'An account with this email already exists. Try signing in.',
        );
      case 'weak-password':
        throw const FormatException('Password should be at least 6 characters.');
      case 'operation-not-allowed':
        throw const FormatException(
          'Email/Password sign-in is not enabled in Firebase Console yet.',
        );
      case 'network-request-failed':
        throw const FormatException(
          'Network error while reaching Firebase Auth. Check your connection.',
        );
      case 'too-many-requests':
        throw const FormatException(
          'Too many attempts. Please wait a moment and try again.',
        );
      default:
        throw FormatException(
          e.message ?? 'Authentication failed (${e.code}).',
        );
    }
  }

  @override
  Stream<AuthUser?> get authStateChanges =>
      _auth.authStateChanges().map(_mapUser);

  @override
  AuthUser? get currentUser => _mapUser(_auth.currentUser);

  @override
  Future<AuthUser?> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return _mapUser(credential.user);
    } on fb.FirebaseAuthException catch (e) {
      _rethrowReadable(e);
    }
  }

  @override
  Future<AuthUser?> createUserWithEmailAndPassword({
    required String email,
    required String password,
    required String displayName,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user != null) {
        await user.updateDisplayName(displayName.trim());
        await user.reload();
        try {
          await user.sendEmailVerification();
        } catch (_) {}
      }
      return _mapUser(_auth.currentUser ?? user);
    } on fb.FirebaseAuthException catch (e) {
      _rethrowReadable(e);
    }
  }

  @override
  Future<AuthUser?> signInAsDemoStudent() async => null;

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on fb.FirebaseAuthException catch (e) {
      _rethrowReadable(e);
    }
  }

  @override
  Future<void> signOut() async {
    await _auth.signOut();
  }
}
