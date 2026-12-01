import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:campus_kart/src/features/admin/presentation/providers/admin_providers.dart';
import 'package:campus_kart/src/features/admin/presentation/screens/admin_login_screen.dart';
import 'package:campus_kart/src/features/admin/presentation/screens/admin_meetup_spots_screen.dart';
import 'package:campus_kart/src/features/admin/presentation/screens/admin_moderation_screen.dart';
import 'package:campus_kart/src/features/admin/presentation/screens/admin_overview_screen.dart';
import 'package:campus_kart/src/features/admin/presentation/screens/admin_reports_screen.dart';
import 'package:campus_kart/src/features/admin/presentation/screens/admin_users_screen.dart';
import 'package:campus_kart/src/features/admin/presentation/widgets/admin_shell.dart';

final GlobalKey<NavigatorState> _adminRootNavigatorKey =
    GlobalKey<NavigatorState>();
final GlobalKey<NavigatorState> _adminShellNavigatorKey =
    GlobalKey<NavigatorState>();

/// Dedicated GoRouter for the CampusKart Admin Console.
abstract final class AdminRouter {
  static GoRouter createRouter(Ref ref) {
    final authRefresh = ValueNotifier<int>(0);
    ref.listen(adminAuthProvider, (_, _) {
      authRefresh.value++;
    });
    ref.onDispose(authRefresh.dispose);

    return GoRouter(
      navigatorKey: _adminRootNavigatorKey,
      initialLocation: '/admin/login',
      refreshListenable: authRefresh,
      redirect: (context, state) {
        final session = ref.read(adminAuthProvider);
        final location = state.matchedLocation;
        final isLoggingIn = location == '/admin/login';

        if (session == null && !isLoggingIn) {
          return '/admin/login';
        }
        if (session != null && isLoggingIn) {
          return '/admin/overview';
        }
        return null;
      },
      routes: [
        GoRoute(path: '/', redirect: (_, _) => '/admin/login'),
        GoRoute(path: '/admin', redirect: (_, _) => '/admin/overview'),
        GoRoute(
          path: '/admin/login',
          name: 'admin-login',
          parentNavigatorKey: _adminRootNavigatorKey,
          builder: (context, state) => const AdminLoginScreen(),
        ),
        ShellRoute(
          navigatorKey: _adminShellNavigatorKey,
          builder: (context, state, child) {
            return AdminShell(
              currentLocation: state.matchedLocation,
              child: child,
            );
          },
          routes: [
            GoRoute(
              path: '/admin/overview',
              name: 'admin-overview',
              builder: (context, state) => const AdminOverviewScreen(),
            ),
            GoRoute(
              path: '/admin/moderation',
              name: 'admin-moderation',
              builder: (context, state) => const AdminModerationScreen(),
            ),
            GoRoute(
              path: '/admin/users',
              name: 'admin-users',
              builder: (context, state) => const AdminUsersScreen(),
            ),
            GoRoute(
              path: '/admin/chats-reports',
              name: 'admin-chats-reports',
              builder: (context, state) => const AdminReportsScreen(),
            ),
            GoRoute(
              path: '/admin/reports',
              name: 'admin-reports',
              builder: (context, state) => const AdminReportsScreen(),
            ),
            GoRoute(
              path: '/admin/meetup-spots',
              name: 'admin-meetup-spots',
              builder: (context, state) => const AdminMeetupSpotsScreen(),
            ),
          ],
        ),
      ],
      errorBuilder: (context, state) => Scaffold(
        body: Center(child: Text('Admin route not found: ${state.error}')),
      ),
    );
  }
}

final adminRouterProvider = Provider<GoRouter>((ref) {
  return AdminRouter.createRouter(ref);
});
