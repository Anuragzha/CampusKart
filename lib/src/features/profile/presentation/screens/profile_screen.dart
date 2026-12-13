import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:campus_kart/src/core/constants/app_colors.dart';
import 'package:campus_kart/src/core/services/firebase_runtime.dart';
import 'package:campus_kart/src/core/utils/responsive.dart';
import 'package:campus_kart/src/core/widgets/widgets.dart';
import 'package:campus_kart/src/features/auth/presentation/providers/auth_providers.dart';
import 'package:campus_kart/src/features/listings/data/ai_service.dart';
import 'package:campus_kart/src/features/listings/data/listing_model.dart';
import 'package:campus_kart/src/features/listings/presentation/providers/listing_providers.dart';
import 'package:campus_kart/src/features/listings/presentation/widgets/listing_card.dart';
import 'package:campus_kart/src/features/orders/data/order_model.dart';
import 'package:campus_kart/src/features/orders/presentation/providers/order_providers.dart';
import 'package:campus_kart/src/features/orders/presentation/widgets/rate_peer_dialog.dart';
import 'package:campus_kart/src/features/profile/presentation/providers/profile_providers.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key, this.uid});

  final String? uid;

  void _showSafetyDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.shield_outlined, color: Color(0xFF059669), size: 22),
            SizedBox(width: 8),
            Text(
              'BUEST Campus Safety Guide',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '1. Meet only at verified public campus zones during daylight hours.\n'
                '2. Inspect electronics, calculators, and cycles in person before UPI/cash payment.\n'
                '3. Never share personal phone numbers publicly in listing descriptions.',
                style: TextStyle(fontSize: 13, height: 1.5, color: Color(0xFF334155)),
              ),
              const SizedBox(height: 12),
              const Text(
                'Verified BUEST Meetup Spots:',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 6),
              ...AiService.defaultMeetupSpots.map(
                (spot) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    '- ${spot.name} (${spot.timing})',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF475569),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF0F172A),
            ),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String fallbackUid = ref.watch(activeUserIdProvider);
    final String activeUid = uid ?? fallbackUid;
    final profileAsync = ref.watch(userProfileStreamProvider(activeUid));
    final sellerListings =
        ref.watch(sellerListingsStreamProvider(activeUid)).valueOrNull ?? [];
    final savedWatchlist = ref.watch(watchlistedListingsProvider);
    final orders =
        ref.watch(userOrdersStreamProvider).valueOrNull ?? const <OrderModel>[];
    final ratingSummary = ref.watch(userRatingSummaryProvider(activeUid));

    final user = profileAsync.valueOrNull;
    final rawName = (user?.displayName ?? '').trim();
    final authName = (ref.watch(currentUserDisplayNameProvider) ?? '').trim();
    final emailPrefix = (user?.email ?? ref.watch(currentUserEmailProvider) ?? '')
        .split('@')
        .first
        .trim();
    final displayName = rawName.isNotEmpty
        ? rawName
        : (authName.isNotEmpty
              ? authName
              : (emailPrefix.isNotEmpty ? emailPrefix : 'BUEST Student'));
    final rawRoll = (user?.rollNumber ?? '').trim();
    final rollNumber = rawRoll.isNotEmpty ? rawRoll : 'BUEST-ID';
    final rawDept = (user?.department ?? '').trim();
    final department = rawDept.isNotEmpty ? rawDept : 'BUEST Student';
    final rawSem = (user?.semester ?? '').trim();
    final semester = rawSem.isNotEmpty ? rawSem : 'Campus Member';
    final rawLocation = (user?.campusLocation ?? '').trim();
    final campusLocation = rawLocation.isNotEmpty ? rawLocation : 'BUEST Campus';

    final activeCount = sellerListings
        .where((l) => l.status == ListingStatus.active)
        .length;
    final soldCount = sellerListings
        .where((l) => l.status == ListingStatus.sold)
        .length;
    final completedOrders = orders
        .where((o) => o.status == DealOrderStatus.completed)
        .length;
    final dealsDone = completedOrders > 0
        ? completedOrders
        : (user?.dealsCompleted ?? 0) + soldCount;

    final hasSellerActivity =
        orders.any((o) => o.sellerId == activeUid) || sellerListings.isNotEmpty;
    final hasBuyerActivity = orders.any((o) => o.buyerId == activeUid);
    final historySectionTitle = (hasSellerActivity && hasBuyerActivity)
        ? 'Buyer & Seller History'
        : (hasSellerActivity
              ? 'Seller History'
              : (hasBuyerActivity ? 'Buyer History' : 'Transaction History'));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: false,
        shape: const Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
        title: const Text(
          'Account',
          style: TextStyle(
            color: Color(0xFF0F172A),
            fontSize: 19,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
      ),
      body: ResponsiveContainer(
        maxWidth: 700,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Verified Student Identity Card ───────────────────────
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 30,
                          backgroundColor: const Color(0xFF0F172A),
                          child: Text(
                            displayName.isNotEmpty
                                ? displayName[0].toUpperCase()
                                : 'A',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                displayName,
                                style: const TextStyle(
                                  color: Color(0xFF0F172A),
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '$rollNumber • $department • $semester',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: [
                                  VerifiedPill(
                                    label: (user?.isVerified ?? true)
                                        ? 'Verified BUEST Student'
                                        : 'Pending ID Review',
                                    compact: true,
                                  ),
                                  if (campusLocation.isNotEmpty)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF8FAFC),
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(
                                          color: const Color(0xFFE2E8F0),
                                        ),
                                      ),
                                      child: Text(
                                        campusLocation,
                                        style: const TextStyle(
                                          color: Color(0xFF475569),
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    const Divider(height: 1, color: Color(0xFFE2E8F0)),
                    const SizedBox(height: 14),
                    IntrinsicHeight(
                      child: Row(
                        children: [
                          _StatCell(
                            value: '$activeCount',
                            label: 'Active Ads',
                          ),
                          const VerticalDivider(
                            color: Color(0xFFE2E8F0),
                            width: 1,
                          ),
                          _StatCell(
                            value: '${savedWatchlist.length}',
                            label: 'Watchlist',
                          ),
                          const VerticalDivider(
                            color: Color(0xFFE2E8F0),
                            width: 1,
                          ),
                          _StatCell(
                            value: '$dealsDone',
                            label: 'Deals Done',
                          ),
                          const VerticalDivider(
                            color: Color(0xFFE2E8F0),
                            width: 1,
                          ),
                          Expanded(
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      ratingSummary.count > 0
                                          ? ratingSummary.average
                                                .toStringAsFixed(1)
                                          : '--',
                                      style: const TextStyle(
                                        color: Color(0xFF0F172A),
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(width: 3),
                                    Icon(
                                      Icons.star_rounded,
                                      size: 16,
                                      color: ratingSummary.count > 0
                                          ? const Color(0xFFD97706)
                                          : const Color(0xFF94A3B8),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  ratingSummary.count > 0
                                      ? 'Rating (${ratingSummary.count})'
                                      : 'No ratings',
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // ── Saved Watchlist Preview ──────────────────────────────
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Saved Watchlist (${savedWatchlist.length})',
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        TextButton(
                          onPressed: () => context.push('/watchlist'),
                          child: const Text('View all'),
                        ),
                      ],
                    ),
                    if (savedWatchlist.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          'Tap the heart icon on any listing to save it here.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      )
                    else
                      ...savedWatchlist.take(2).map(
                            (item) => ListTile(
                              contentPadding: EdgeInsets.zero,
                              dense: true,
                              onTap: () => context.push('/listing/${item.id}'),
                              leading: Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: item.photoUrls.isNotEmpty
                                    ? SmartListingImage(
                                        source: item.photoUrls.first,
                                        fit: BoxFit.cover,
                                      )
                                    : const Icon(Icons.image_outlined),
                              ),
                              title: Text(
                                item.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                              subtitle: Text(
                                '${formatInr(item.price)} • ${item.location}',
                                style: const TextStyle(fontSize: 11.5),
                              ),
                              trailing: const Icon(
                                Icons.chevron_right_rounded,
                                size: 18,
                              ),
                            ),
                          ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // ── Role-Aware Transaction History Preview ───────────────
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '$historySectionTitle (${orders.length})',
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        TextButton(
                          onPressed: () => context.push('/history'),
                          child: const Text('View all'),
                        ),
                      ],
                    ),
                    if (orders.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 6),
                        child: Text(
                          'Reservations, item handoffs, and received deals appear here once confirmed with a peer.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      )
                    else
                      ...orders.take(2).map((order) {
                        final isBuyer = order.buyerId == activeUid;
                        final peer = isBuyer
                            ? order.sellerName
                            : order.buyerName;
                        final canRate =
                            order.status == DealOrderStatus.completed &&
                            (isBuyer
                                ? !order.buyerRatedSeller
                                : !order.sellerRatedBuyer);
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          onTap: () => context.push('/history'),
                          leading: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: isBuyer
                                  ? AppColors.buyingBadgeBg
                                  : AppColors.sellingBadgeBg,
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Icon(
                              isBuyer
                                  ? Icons.shopping_bag_outlined
                                  : Icons.sell_outlined,
                              size: 18,
                              color: isBuyer
                                  ? AppColors.buyingBadgeText
                                  : AppColors.sellingBadgeText,
                            ),
                          ),
                          title: Text(
                            order.listingTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          subtitle: Text(
                            '${isBuyer ? 'Bought from' : 'Sold to'} $peer • ${order.status.label}',
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          trailing: canRate
                              ? TextButton(
                                  onPressed: () => showRatePeerDialog(
                                    context: context,
                                    ref: ref,
                                    order: order,
                                    currentUid: activeUid,
                                  ),
                                  child: const Text(
                                    'Rate',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                )
                              : const Icon(
                                  Icons.chevron_right_rounded,
                                  size: 18,
                                ),
                        );
                      }),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // ── Menu List ────────────────────────────────────────────
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  children: [
                    _MenuItem(
                      icon: Icons.notifications_none_rounded,
                      label: 'Alerts & Push Notifications',
                      onTap: () => context.push('/notifications'),
                    ),
                    const Divider(
                      height: 1,
                      indent: 62,
                      endIndent: 16,
                      color: Color(0xFFF1F5F9),
                    ),
                    _MenuItem(
                      icon: Icons.inventory_2_outlined,
                      label: 'Manage My Listings',
                      onTap: () => context.go('/my-listings'),
                    ),
                    const Divider(
                      height: 1,
                      indent: 62,
                      endIndent: 16,
                      color: Color(0xFFF1F5F9),
                    ),
                    _MenuItem(
                      icon: Icons.favorite_border_rounded,
                      label: 'Saved Watchlist (${savedWatchlist.length})',
                      onTap: () => context.push('/watchlist'),
                    ),
                    const Divider(
                      height: 1,
                      indent: 62,
                      endIndent: 16,
                      color: Color(0xFFF1F5F9),
                    ),
                    _MenuItem(
                      icon: Icons.receipt_long_outlined,
                      label: historySectionTitle,
                      onTap: () => context.push('/history'),
                    ),
                    const Divider(
                      height: 1,
                      indent: 62,
                      endIndent: 16,
                      color: Color(0xFFF1F5F9),
                    ),
                    _MenuItem(
                      icon: Icons.shield_outlined,
                      label: 'Campus Safety & Meetup Guide',
                      onTap: () => _showSafetyDialog(context),
                    ),
                    const Divider(
                      height: 1,
                      indent: 62,
                      endIndent: 16,
                      color: Color(0xFFF1F5F9),
                    ),
                    _MenuItem(
                      icon: Icons.support_agent_outlined,
                      label: 'Campus Helpdesk (campuskart@gmail.com)',
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Campus Helpdesk: campuskart@gmail.com',
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // ── Sign Out Button ──────────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SizedBox(
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await ref.read(authRepositoryProvider).signOut();
                      ref.read(demoModeProvider.notifier).state =
                          !kReleaseMode && !isFirebaseReady;
                      if (context.mounted) context.go('/login');
                    },
                    icon: const Icon(
                      Icons.logout_rounded,
                      color: Color(0xFFDC2626),
                      size: 18,
                    ),
                    label: const Text(
                      'Sign Out',
                      style: TextStyle(
                        color: Color(0xFFDC2626),
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFFFECACA)),
                      backgroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 28),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  const _StatCell({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Color(0xFF0F172A),
              fontSize: 18,
              fontWeight: FontWeight.w800,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  const _MenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Icon(icon, color: const Color(0xFF0F172A), size: 18),
      ),
      title: Text(
        label,
        style: const TextStyle(
          color: Color(0xFF0F172A),
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
        ),
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: Color(0xFF94A3B8),
        size: 19,
      ),
    );
  }
}
