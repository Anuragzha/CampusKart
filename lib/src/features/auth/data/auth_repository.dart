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
    return AuthUser(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName ?? 'BUEST Student',
    );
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
    final credential = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    return _mapUser(credential.user);
  }

  @override
  Future<AuthUser?> createUserWithEmailAndPassword({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    await credential.user?.updateDisplayName(displayName);
    return _mapUser(credential.user);
  }

  @override
  Future<AuthUser?> signInAsDemoStudent() async => null;

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  @override
  Future<void> signOut() async {
    await _auth.signOut();
  }
}
