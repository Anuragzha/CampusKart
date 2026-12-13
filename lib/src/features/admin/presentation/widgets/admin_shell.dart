import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:campus_kart/src/features/admin/presentation/providers/admin_providers.dart';
import 'package:campus_kart/src/features/admin/presentation/widgets/admin_ui_components.dart';

class _AdminNavItem {
  const _AdminNavItem({
    required this.route,
    required this.label,
    required this.shortLabel,
    required this.icon,
    required this.activeIcon,
    this.badgeCount = 0,
  });

  final String route;
  final String label;
  final String shortLabel;
  final IconData icon;
  final IconData activeIcon;
  final int badgeCount;
}

/// Responsive Admin Console shell with dark slate sidebar (#0F172A) on desktop/tablet
/// and bottom navigation bar on mobile.
class AdminShell extends ConsumerWidget {
  const AdminShell({
    super.key,
    required this.currentLocation,
    required this.child,
  });

  final String currentLocation;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 960;
    final isTablet = width >= 680 && width < 960;
    final pendingMod = ref.watch(pendingModerationCountProvider);
    final pendingReports = ref.watch(pendingReportsCountProvider);
    final session = ref.watch(adminAuthProvider);
    final healthAsync = ref.watch(backendHealthProvider);

    final navItems = [
      const _AdminNavItem(
        route: '/admin/overview',
        label: 'Overview',
        shortLabel: 'Overview',
        icon: Icons.dashboard_outlined,
        activeIcon: Icons.dashboard_rounded,
      ),
      _AdminNavItem(
        route: '/admin/moderation',
        label: 'Moderation Queue',
        shortLabel: 'Moderation',
        icon: Icons.gavel_outlined,
        activeIcon: Icons.gavel_rounded,
        badgeCount: pendingMod,
      ),
      const _AdminNavItem(
        route: '/admin/users',
        label: 'Students & Sellers',
        shortLabel: 'Students',
        icon: Icons.people_outline_rounded,
        activeIcon: Icons.people_rounded,
      ),
      _AdminNavItem(
        route: '/admin/chats-reports',
        label: 'Disputes & Reports',
        shortLabel: 'Reports',
        icon: Icons.flag_outlined,
        activeIcon: Icons.flag_rounded,
        badgeCount: pendingReports,
      ),
      const _AdminNavItem(
        route: '/admin/meetup-spots',
        label: 'Safe Meetup Spots',
        shortLabel: 'Spots',
        icon: Icons.verified_user_outlined,
        activeIcon: Icons.verified_user_rounded,
      ),
    ];

    int activeIndex = navItems.indexWhere(
      (item) => currentLocation.startsWith(item.route),
    );
    if (activeIndex == -1 && currentLocation.startsWith('/admin/reports')) {
      activeIndex = 3;
    }
    if (activeIndex == -1) activeIndex = 0;

    final currentTitle = navItems[activeIndex].label;

    if (!isWide && !isTablet) {
      // Mobile layout with top app bar + bottom navigation bar
      return Scaffold(
        backgroundColor: AdminPalette.canvas,
        appBar: AppBar(
          backgroundColor: AdminPalette.surface,
          foregroundColor: AdminPalette.ink,
          elevation: 0,
          scrolledUnderElevation: 0,
          shape: const Border(bottom: BorderSide(color: AdminPalette.border)),
          titleSpacing: 16,
          title: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: AdminPalette.accent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.shield_outlined,
                  size: 17,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      currentTitle,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AdminPalette.ink,
                      ),
                    ),
                    const Text(
                      'CampusKart Admin • BUEST',
                      style: TextStyle(
                        fontSize: 11,
                        color: AdminPalette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Refresh analytics & health',
              onPressed: () async {
                await ref.read(adminAuthProvider.notifier).refreshLive();
              },
              icon: const Icon(Icons.refresh_rounded, color: AdminPalette.ink),
            ),
            IconButton(
              tooltip: 'Sign out',
              onPressed: () async {
                await ref.read(adminAuthProvider.notifier).signOut();
                if (context.mounted) context.go('/admin/login');
              },
              icon: const Icon(Icons.logout_rounded, color: AdminPalette.ink),
            ),
          ],
        ),
        body: child,
        bottomNavigationBar: NavigationBar(
          selectedIndex: activeIndex,
          backgroundColor: AdminPalette.surface,
          indicatorColor: AdminPalette.accentSurface,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          onDestinationSelected: (index) => context.go(navItems[index].route),
          destinations: navItems.map((item) {
            return NavigationDestination(
              icon: _NavBadgeIcon(icon: item.icon, count: item.badgeCount),
              selectedIcon: _NavBadgeIcon(
                icon: item.activeIcon,
                count: item.badgeCount,
                selected: true,
              ),
              label: item.shortLabel,
            );
          }).toList(),
        ),
      );
    }

    // Desktop & Tablet layout with crisp enterprise white sidebar
    final sidebarWidth = isWide ? 248.0 : 84.0;
    final modName = (session?.name ?? '').trim().isNotEmpty
        ? session!.name.trim()
        : 'BUEST Moderator';
    final modInitial = modName[0].toUpperCase();

    return Scaffold(
      backgroundColor: AdminPalette.canvas,
      body: Row(
        children: [
          Container(
            width: sidebarWidth,
            decoration: const BoxDecoration(
              color: AdminPalette.sidebarBg,
              border: Border(
                right: BorderSide(color: AdminPalette.border),
              ),
            ),
            child: Column(
              children: [
                // Brand Header
                Container(
                  height: 64,
                  padding: EdgeInsets.symmetric(horizontal: isWide ? 18 : 12),
                  decoration: const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: AdminPalette.border),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: isWide
                        ? MainAxisAlignment.start
                        : MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: AdminPalette.accent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.shield_outlined,
                          size: 19,
                          color: Colors.white,
                        ),
                      ),
                      if (isWide) ...[
                        const SizedBox(width: 11),
                        const Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'CampusKart',
                                style: TextStyle(
                                  color: AdminPalette.ink,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              Text(
                                'BUEST Operations',
                                style: TextStyle(
                                  color: AdminPalette.sidebarMuted,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // Navigation Items
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    itemCount: navItems.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 4),
                    itemBuilder: (context, index) {
                      final item = navItems[index];
                      final isSelected = index == activeIndex;
                      return Tooltip(
                        message: isWide ? '' : item.label,
                        child: InkWell(
                          onTap: () => context.go(item.route),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: isWide ? 12 : 0,
                              vertical: 11,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AdminPalette.sidebarSurface
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                              border: isSelected
                                  ? Border.all(
                                      color: AdminPalette.sidebarBorder,
                                    )
                                  : null,
                            ),
                            child: Row(
                              mainAxisAlignment: isWide
                                  ? MainAxisAlignment.start
                                  : MainAxisAlignment.center,
                              children: [
                                Icon(
                                  isSelected ? item.activeIcon : item.icon,
                                  size: 19,
                                  color: isSelected
                                      ? AdminPalette.accentDark
                                      : AdminPalette.sidebarMuted,
                                ),
                                if (isWide) ...[
                                  const SizedBox(width: 11),
                                  Expanded(
                                    child: Text(
                                      item.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: isSelected
                                            ? AdminPalette.accentDark
                                            : AdminPalette.sidebarText,
                                        fontSize: 13.5,
                                        fontWeight: isSelected
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  if (item.badgeCount > 0)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AdminPalette.accent,
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                      child: Text(
                                        '${item.badgeCount}',
                                        style: tabularMetricStyle.copyWith(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),

                // Moderator Footer
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: const BoxDecoration(
                    border: Border(
                      top: BorderSide(color: AdminPalette.border),
                    ),
                  ),
                  child: isWide
                      ? Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AdminPalette.surfaceSubtle,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AdminPalette.border),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 16,
                                backgroundColor: AdminPalette.accent,
                                child: Text(
                                  modInitial,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      modName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AdminPalette.ink,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      session?.role ?? 'Trust & Safety',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AdminPalette.sidebarMuted,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Sign out',
                                onPressed: () async {
                                  await ref
                                      .read(adminAuthProvider.notifier)
                                      .signOut();
                                  if (context.mounted) {
                                    context.go('/admin/login');
                                  }
                                },
                                icon: const Icon(
                                  Icons.logout_rounded,
                                  size: 18,
                                  color: AdminPalette.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        )
                      : IconButton(
                          tooltip: 'Sign out',
                          onPressed: () async {
                            await ref
                                .read(adminAuthProvider.notifier)
                                .signOut();
                            if (context.mounted) context.go('/admin/login');
                          },
                          icon: const Icon(
                            Icons.logout_rounded,
                            color: AdminPalette.textSecondary,
                          ),
                        ),
                ),
              ],
            ),
          ),

          // Main Content Area
          Expanded(
            child: Column(
              children: [
                // Crisp Top Header
                Container(
                  height: 64,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  decoration: const BoxDecoration(
                    color: AdminPalette.surface,
                    border: Border(
                      bottom: BorderSide(color: AdminPalette.border),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              currentTitle,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.3,
                                color: AdminPalette.ink,
                              ),
                            ),
                            const Text(
                              'Baddi University (BUEST) • CampusKart Operations',
                              style: TextStyle(
                                fontSize: 12,
                                color: AdminPalette.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      healthAsync.when(
                        data: (health) => AdminStatusPill(
                          label: health.isOnline
                              ? 'AI API Online (${health.latencyMs}ms)'
                              : 'AI API Standby',
                          foreground: health.isOnline
                              ? AdminPalette.emerald
                              : AdminPalette.textSecondary,
                          background: health.isOnline
                              ? AdminPalette.emeraldBg
                              : AdminPalette.surfaceSubtle,
                          showDot: health.isOnline,
                          icon: health.isOnline
                              ? null
                              : Icons.cloud_queue_rounded,
                        ),
                        loading: () => AdminStatusPill.neutral(
                          'Checking AI API...',
                          icon: Icons.sync_rounded,
                        ),
                        error: (_, _) => AdminStatusPill.neutral(
                          'AI API Standby',
                          icon: Icons.cloud_queue_rounded,
                        ),
                      ),
                      const SizedBox(width: 12),
                      AdminStatusPill.info('Live Firestore Data'),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: () async {
                          await ref
                              .read(adminAuthProvider.notifier)
                              .refreshLive();
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AdminPalette.ink,
                          side: const BorderSide(color: AdminPalette.border),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        icon: const Icon(Icons.refresh_rounded, size: 17),
                        label: const Text(
                          'Sync',
                          style: TextStyle(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(child: child),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NavBadgeIcon extends StatelessWidget {
  const _NavBadgeIcon({
    required this.icon,
    required this.count,
    this.selected = false,
  });

  final IconData icon;
  final int count;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final iconWidget = Icon(
      icon,
      color: selected ? AdminPalette.accent : AdminPalette.textSecondary,
    );
    if (count <= 0) return iconWidget;
    return Badge(
      label: Text('$count'),
      backgroundColor: AdminPalette.crimson,
      child: iconWidget,
    );
  }
}
