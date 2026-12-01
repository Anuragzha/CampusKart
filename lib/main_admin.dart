import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'firebase_options.dart';
import 'src/admin_app.dart';

export 'src/admin_app.dart';

/// Dedicated entry point for the CampusKart Admin & Moderation Console.
/// Run with: `flutter run -t lib/main_admin.dart`
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Gracefully initialize Firebase if configured; continues with resilient mock/API mode otherwise.
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Admin Firebase initialization deferred: $e');
  }

  runApp(const ProviderScope(child: CampusKartAdminApp()));
}
