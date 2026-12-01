import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:campus_kart/src/core/router/admin_router.dart';
import 'package:campus_kart/src/core/theme/app_theme.dart';
import 'package:campus_kart/src/features/admin/presentation/widgets/admin_ui_components.dart';

/// Root application widget for the dedicated CampusKart Admin Console.
class CampusKartAdminApp extends ConsumerWidget {
  const CampusKartAdminApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(adminRouterProvider);
    final baseTheme = AppTheme.light;

    return MaterialApp.router(
      title: 'CampusKart Admin Console • BUEST',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.light,
      theme: baseTheme.copyWith(
        scaffoldBackgroundColor: AdminPalette.canvas,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AdminPalette.accent,
          brightness: Brightness.light,
          surface: AdminPalette.surface,
        ),
      ),
      routerConfig: router,
    );
  }
}
