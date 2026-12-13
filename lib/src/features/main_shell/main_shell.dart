import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:campus_kart/src/core/constants/app_colors.dart';
import 'package:campus_kart/src/core/utils/responsive.dart';
import 'package:campus_kart/src/core/widgets/widgets.dart';
import 'package:campus_kart/src/features/chat/presentation/providers/chat_providers.dart';
import 'package:campus_kart/src/features/listings/presentation/providers/listing_providers.dart';
import 'package:campus_kart/src/features/notifications/presentation/providers/notification_providers.dart';

/// Root shell providing responsive navigation:
/// - Top Navigation Header on Desktop (width >= 900)
/// - Bottom Navigation Dock with Sell CTA on Mobile/Tablet (< 900)
class MainShell extends ConsumerWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDesktop = Responsive.isDesktop(context);
    final unreadCount = ref.watch(totalUnreadCountProvider);
    final unreadAlerts = ref.watch(unreadNotificationsCountProvider);
    final watchlistCount = ref.watch(watchlistProvider).length;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: isDesktop
          ? _DesktopTopNavBar(
              navigationShell: navigationShell,
              unreadCount: unreadCount,
              unreadAlerts: unreadAlerts,
              watchlistCount: watchlistCount,
            )
          : null,
      body: navigationShell,
      bottomNavigationBar: isDesktop
          ? null
          : _MobileBottomNavBar(
              navigationShell: navigationShell,
              unreadCount: unreadCount,
            ),
    );
  }
}

// ── Mobile / Tablet Bottom Nav Dock ─────────────────────────────────────────

class _MobileBottomNavBar extends StatelessWidget {
  const _MobileBottomNavBar({
    required this.navigationShell,
    required this.unreadCount,
  });

  final StatefulNavigationShell navigationShell;
  final int unreadCount;

  void _onTap(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = navigationShell.currentIndex;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Color(0xFFE2E8F0), width: 1),
        ),
      ),
      child: SafeArea(
        child: SizedBox(
          height: 66,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _MobileNavItem(
                icon: Icons.home_outlined,
                selectedIcon: Icons.home_rounded,
                label: 'Home',
                selected: currentIndex == 0,
                onTap: () => _onTap(0),
              ),
              _MobileNavItem(
                icon: Icons.chat_bubble_outline_rounded,
                selectedIcon: Icons.chat_bubble_rounded,
                label: 'Chats',
                selected: currentIndex == 1,
                badgeCount: unreadCount,
                onTap: () => _onTap(1),
              ),
              GestureDetector(
                onTap: () => context.push('/create-listing'),
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: const BoxDecoration(
                          color: Color(0xFF0F172A),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.add_rounded,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Sell',
                        style: TextStyle(
                          fontSize: 10,
                          color: Color(0xFF0F172A),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              _MobileNavItem(
                icon: Icons.inventory_2_outlined,
                selectedIcon: Icons.inventory_2_rounded,
                label: 'My List',
                selected: currentIndex == 2,
                onTap: () => _onTap(2),
              ),
              _MobileNavItem(
                icon: Icons.person_outline_rounded,
                selectedIcon: Icons.person_rounded,
                label: 'Account',
                selected: currentIndex == 3,
                onTap: () => _onTap(3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MobileNavItem extends StatelessWidget {
  const _MobileNavItem({
    required this.icon,
    this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badgeCount = 0,
  });

  final IconData icon;
  final IconData? selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    const activeColor = AppColors.primary;
    const inactiveColor = Color(0xFF64748B);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 64,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  selected ? (selectedIcon ?? icon) : icon,
                  color: selected ? activeColor : inactiveColor,
                  size: 23,
                ),
                if (badgeCount > 0)
                  Positioned(
                    top: -5,
                    right: -9,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2563EB),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        badgeCount > 9 ? '9+' : '$badgeCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                color: selected ? activeColor : inactiveColor,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Desktop Top Navigation Header ───────────────────────────────────────────

class _DesktopTopNavBar extends StatelessWidget implements PreferredSizeWidget {
  const _DesktopTopNavBar({
    required this.navigationShell,
    required this.unreadCount,
    required this.unreadAlerts,
    required this.watchlistCount,
  });

  final StatefulNavigationShell navigationShell;
  final int unreadCount;
  final int unreadAlerts;
  final int watchlistCount;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  void _onTap(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = navigationShell.currentIndex;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: Color(0xFFE2E8F0), width: 1),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: ResponsiveContainer(
          maxWidth: Responsive.maxContentWidth,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: SizedBox(
            height: 64,
            child: Row(
              children: [
                InkWell(
                  onTap: () => _onTap(0),
                  borderRadius: BorderRadius.circular(10),
                  child: const CampusBrandLogo(
                    size: 34,
                    subtitle: 'BUEST Marketplace',
                    wordmarkSize: 17,
                  ),
                ),

                const Spacer(),

                _DesktopNavLink(
                  label: 'Home',
                  icon: Icons.home_outlined,
                  selected: currentIndex == 0,
                  onTap: () => _onTap(0),
                ),
                const SizedBox(width: 4),
                _DesktopNavLink(
                  label: 'Chats',
                  icon: Icons.chat_bubble_outline_rounded,
                  selected: currentIndex == 1,
                  badgeCount: unreadCount,
                  onTap: () => _onTap(1),
                ),
                const SizedBox(width: 4),
                _DesktopNavLink(
                  label: 'My List',
                  icon: Icons.inventory_2_outlined,
                  selected: currentIndex == 2,
                  onTap: () => _onTap(2),
                ),
                const SizedBox(width: 4),
                _DesktopNavLink(
                  label: 'Account',
                  icon: Icons.person_outline_rounded,
                  selected: currentIndex == 3,
                  onTap: () => _onTap(3),
                ),

                const SizedBox(width: 12),

                IconButton(
                  tooltip: 'Saved Watchlist ($watchlistCount)',
                  onPressed: () => context.push('/watchlist'),
                  icon: Badge(
                    isLabelVisible: watchlistCount > 0,
                    label: Text('$watchlistCount'),
                    backgroundColor: AppColors.primary,
                    child: const Icon(
                      Icons.favorite_border_rounded,
                      color: Color(0xFF0F172A),
                      size: 21,
                    ),
                  ),
                ),

                const SizedBox(width: 4),

                IconButton(
                  tooltip: 'Alerts & Notifications',
                  onPressed: () => context.push('/notifications'),
                  icon: Badge(
                    isLabelVisible: unreadAlerts > 0,
                    label: Text('$unreadAlerts'),
                    backgroundColor: const Color(0xFFDC2626),
                    child: const Icon(
                      Icons.notifications_none_rounded,
                      color: Color(0xFF0F172A),
                      size: 22,
                    ),
                  ),
                ),

                const SizedBox(width: 8),

                FilledButton.icon(
                  onPressed: () => context.push('/create-listing'),
                  icon: const Icon(
                    Icons.add_rounded,
                    size: 18,
                    color: Colors.white,
                  ),
                  label: const Text(
                    'Sell Item',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: Colors.white,
                    ),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF0F172A),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DesktopNavLink extends StatelessWidget {
  const _DesktopNavLink({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.badgeCount = 0,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primarySurface : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 18,
              color: selected ? AppColors.primary : AppColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? AppColors.primary : const Color(0xFF475569),
              ),
            ),
            if (badgeCount > 0) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$badgeCount',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
