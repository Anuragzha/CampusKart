import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:campus_kart/src/core/router/app_router.dart';
import 'package:campus_kart/src/core/services/firebase_runtime.dart';
import 'package:campus_kart/src/core/theme/app_theme.dart';
import 'package:campus_kart/src/core/widgets/widgets.dart';
import 'package:campus_kart/src/features/auth/presentation/providers/auth_providers.dart';
import 'package:campus_kart/src/features/profile/presentation/providers/profile_providers.dart';

/// Root application widget for CampusKart.
/// Wires together [AppTheme], [appRouterProvider], live suspension enforcement,
/// and [PhoneWebFrame] on desktop Web.
class CampusKartApp extends ConsumerWidget {
  const CampusKartApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);

    ref.listen(currentUserProfileProvider, (_, next) {
      final isDemo = ref.read(demoModeProvider);
      final profile = next.valueOrNull;
      if (isFirebaseReady && !isDemo && profile != null && profile.isSuspended) {
        unawaited(ref.read(authRepositoryProvider).signOut());
      }
    });

    return MaterialApp.router(
      title: 'CampusKart',
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.light,
      routerConfig: router,
      builder: (context, child) =>
          PhoneWebFrame(child: child ?? const SizedBox.shrink()),
      debugShowCheckedModeBanner: false,
    );
  }
}
