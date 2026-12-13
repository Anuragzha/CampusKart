import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:campus_kart/src/core/constants/app_colors.dart';
import 'package:campus_kart/src/core/services/firebase_runtime.dart';
import 'package:campus_kart/src/core/utils/responsive.dart';
import 'package:campus_kart/src/core/widgets/widgets.dart';
import 'package:campus_kart/src/features/listings/presentation/providers/listing_providers.dart';
import 'package:campus_kart/src/features/listings/presentation/widgets/category_filter_bar.dart';
import 'package:campus_kart/src/features/listings/presentation/widgets/listing_card.dart';
import 'package:campus_kart/src/features/notifications/presentation/providers/notification_providers.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showSortSheet() {
    final currentSort = ref.read(sortOrderProvider);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Sort Listings',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 10),
                ...ListingSortOrder.values.map((order) {
                  final selected = order == currentSort;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      selected
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      color: selected
                          ? AppColors.primary
                          : const Color(0xFF94A3B8),
                    ),
                    title: Text(
                      order.label,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    onTap: () {
                      ref.read(sortOrderProvider.notifier).state = order;
                      Navigator.pop(ctx);
                    },
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final listings = ref.watch(visibleListingsProvider);
    final selectedCategory = ref.watch(selectedCategoryProvider);
    final searchQuery = ref.watch(searchQueryProvider);
    final sortOrder = ref.watch(sortOrderProvider);
    final watchlistCount = ref.watch(watchlistProvider).length;
    final unreadAlerts = ref.watch(unreadNotificationsCountProvider);
    final pushEnabled = ref.watch(pushEnabledProvider);
    final pushBannerDismissed = ref.watch(pushBannerDismissedProvider);
    final isDemo = ref.watch(demoModeProvider);
    final isDesktop = Responsive.isDesktop(context);
    final horizontalPadding = Responsive.getScreenPadding(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ResponsiveContainer(
          maxWidth: Responsive.maxContentWidth,
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              // ── Mobile App Bar ───────────────────────────────────────
              if (!isDesktop)
                SliverAppBar(
                  pinned: true,
                  backgroundColor: Colors.white,
                  elevation: 0,
                  scrolledUnderElevation: 0,
                  automaticallyImplyLeading: false,
                  shape: const Border(
                    bottom: BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  title: const CampusBrandLogo(
                    size: 32,
                    subtitle: 'BUEST Campus • INR',
                    wordmarkSize: 17,
                  ),
                  actions: [
                    IconButton(
                      tooltip: 'Alerts ($unreadAlerts unread)',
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
                      onPressed: () => context.push('/notifications'),
                    ),
                    IconButton(
                      tooltip: 'Saved Watchlist ($watchlistCount)',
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
                      onPressed: () => context.push('/watchlist'),
                    ),
                  ],
                ),

              // ── Search & Category Directory Bar ──────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: horizontalPadding.copyWith(top: 16, bottom: 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: const Color(0xFFE2E8F0),
                            ),
                          ),
                          child: TextField(
                            controller: _searchController,
                            style: const TextStyle(
                              color: Color(0xFF0F172A),
                              fontSize: 13.5,
                            ),
                            onChanged: (val) =>
                                ref.read(searchQueryProvider.notifier).state =
                                    val,
                            decoration: InputDecoration(
                              hintText:
                                  'Search calculators, textbooks, cycles, laptops...',
                              hintStyle: const TextStyle(
                                color: Color(0xFF64748B),
                                fontSize: 13,
                              ),
                              prefixIcon: const Icon(
                                Icons.search_rounded,
                                color: Color(0xFF64748B),
                                size: 20,
                              ),
                              suffixIcon: searchQuery.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(
                                        Icons.close_rounded,
                                        size: 18,
                                        color: Color(0xFF64748B),
                                      ),
                                      onPressed: () {
                                        _searchController.clear();
                                        ref
                                            .read(searchQueryProvider.notifier)
                                            .state = '';
                                      },
                                    )
                                  : null,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 13,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Tooltip(
                        message: 'Browse all categories',
                        child: InkWell(
                          onTap: () => context.push('/categories'),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            height: 48,
                            width: 48,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFE2E8F0),
                              ),
                            ),
                            child: const Icon(
                              Icons.tune_rounded,
                              color: Color(0xFF0F172A),
                              size: 20,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ── Editorial BUEST Campus Banner ────────────────────────
              if (searchQuery.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: horizontalPadding.copyWith(top: 2, bottom: 12),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFF0B1F3A),
                            Color(0xFF1E3A8A),
                            Color(0xFF2563EB),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.16),
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x1F1E3A8A),
                            blurRadius: 16,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                VerifiedPill(
                                  label: 'BUEST Campus Verified',
                                  compact: true,
                                  onDark: true,
                                ),
                                SizedBox(height: 10),
                                Text(
                                  'Trade textbooks, lab kits & hostel gear safely on campus.',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16,
                                    height: 1.3,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Meet at Library or Cafeteria. Pay via UPI or cash after inspection.',
                                  style: TextStyle(
                                    color: Color(0xFFDBEAFE),
                                    fontSize: 12,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 14),
                          FilledButton.icon(
                            onPressed: () => context.push('/create-listing'),
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: const Color(0xFF0B1F3A),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(11),
                              ),
                            ),
                            icon: const Icon(Icons.add_rounded, size: 17),
                            label: const Text(
                              'Sell Item',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              // ── Optional Push Alerts Opt-In Card ──────────────────────
              if (isFirebaseReady &&
                  !isDemo &&
                  !pushEnabled &&
                  !pushBannerDismissed &&
                  searchQuery.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: horizontalPadding.copyWith(top: 0, bottom: 12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFBFDBFE)),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.notifications_active_outlined,
                            color: AppColors.primary,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'Enable push alerts for buyer messages & approvals.',
                              style: TextStyle(
                                color: Color(0xFF0F172A),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => ref
                                .read(pushBannerDismissedProvider.notifier)
                                .state = true,
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text(
                              'Later',
                              style: TextStyle(
                                color: Color(0xFF64748B),
                                fontSize: 12,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          FilledButton(
                            onPressed: () async {
                              final ok = await ref
                                  .read(pushNotificationServiceProvider)
                                  .enableAndSync();
                              ref.read(pushEnabledProvider.notifier).state = ok;
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    ok
                                        ? 'Push alerts enabled on this device.'
                                        : 'Allow notifications in browser/app settings.',
                                  ),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            },
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: const Text(
                              'Enable',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              // ── Category Selector Chips ──────────────────────────────
              SliverToBoxAdapter(
                child: CategoryFilterBar(
                  selectedCategory: selectedCategory,
                  padding: horizontalPadding,
                  onCategorySelected: (cat) =>
                      ref.read(selectedCategoryProvider.notifier).state = cat,
                ),
              ),

              // ── Results Summary Header + Interactive Sort ────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: horizontalPadding.copyWith(top: 18, bottom: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          searchQuery.isNotEmpty
                              ? '${listings.length} results for "$searchQuery"'
                              : (selectedCategory != 'All'
                                    ? '$selectedCategory (${listings.length})'
                                    : 'Campus Listings (${listings.length})'),
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF0F172A),
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: _showSortSheet,
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: const Color(0xFFE2E8F0),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.swap_vert_rounded,
                                size: 15,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                sortOrder.label,
                                style: const TextStyle(
                                  color: Color(0xFF334155),
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ── Responsive Product Grid ──────────────────────────────
              if (listings.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 48,
                      horizontal: 24,
                    ),
                    child: Center(
                      child: Column(
                        children: [
                          const Icon(
                            Icons.search_off_rounded,
                            size: 44,
                            color: Color(0xFF94A3B8),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            searchQuery.isNotEmpty
                                ? 'No items matching "$searchQuery"'
                                : 'No listings in $selectedCategory right now',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton(
                            onPressed: () {
                              _searchController.clear();
                              ref.read(searchQueryProvider.notifier).state = '';
                              ref
                                  .read(selectedCategoryProvider.notifier)
                                  .state = 'All';
                            },
                            child: const Text('Reset filters'),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: horizontalPadding.copyWith(bottom: 84),
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: Responsive.getGridColumnCount(context),
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: isDesktop ? 0.76 : 0.70,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => ListingCard(listing: listings[index]),
                      childCount: listings.length,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
