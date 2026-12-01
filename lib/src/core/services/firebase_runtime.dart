import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Returns true once [Firebase.initializeApp] has succeeded for this runtime.
/// In widget tests where Firebase is not initialized, this returns false so
/// repositories automatically fall back to in-memory mock implementations.
bool get isFirebaseReady => Firebase.apps.isNotEmpty;

/// Controls whether the client runs against local in-memory mock data instead
/// of live Firebase (`campuskart-backend`).
///
/// Defaults to `false` when Firebase is initialized, and `true` when running
/// in widget tests or offline environments without Firebase.
final demoModeProvider = StateProvider<bool>((ref) => !isFirebaseReady);
