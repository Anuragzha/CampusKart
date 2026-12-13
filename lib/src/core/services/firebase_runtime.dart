import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Returns true once [Firebase.initializeApp] has succeeded for this runtime.
/// In widget tests where Firebase is not initialized, this returns false so
/// tests can exercise in-memory implementations.
bool get isFirebaseReady => Firebase.apps.isNotEmpty;

/// Controls whether widget tests run against local in-memory repositories.
///
/// Always `false` in release builds and whenever Firebase is initialized.
final demoModeProvider = StateProvider<bool>(
  (ref) => !kReleaseMode && !isFirebaseReady,
);
