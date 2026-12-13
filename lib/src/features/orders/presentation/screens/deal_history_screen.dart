import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:campus_kart/src/core/constants/app_colors.dart';
import 'package:campus_kart/src/core/utils/formatters.dart';
import 'package:campus_kart/src/core/utils/responsive.dart';
import 'package:campus_kart/src/core/widgets/widgets.dart';
import 'package:campus_kart/src/features/auth/presentation/providers/auth_providers.dart';
import 'package:campus_kart/src/features/listings/data/listing_model.dart';
import 'package:campus_kart/src/features/listings/presentation/providers/listing_providers.dart';
import 'package:campus_kart/src/features/orders/data/order_model.dart';
import 'package:campus_kart/src/features/orders/presentation/providers/order_providers.dart';
import 'package:campus_kart/src/features/orders/presentation/widgets/rate_peer_dialog.dart';

/// Role-aware transaction history screen (/history):
/// Shows Seller History for sellers, Buyer History for buyers, and both tabs
/// when the user operates as both buyer and seller.
class DealHistoryScreen extends ConsumerStatefulWidget {
  const DealHistoryScreen({super.key});

  @override
  ConsumerState<DealHistoryScreen> createState() => _DealHistoryScreenState();
}

class _DealHistoryScreenState extends ConsumerState<DealHistoryScreen> {
  String _selectedTab = 'All';

  @override
  Widget build(BuildContext context) {
    final activeUid = ref.watch(activeUserIdProvider);
    final orders = ref.watch(userOrdersStreamProvider).valueOrNull ?? const [];
    final sellerListings =
        ref.watch(sellerListingsStreamProvider(activeUid)).valueOrNull ??
        const <ListingModel>[];

    final sellingOrders = orders
        .where((o) => o.sellerId == activeUid)
        .toList();
    final buyingOrders = orders
        .where((o) => o.buyerId == activeUid)
        .toList();

    final hasSelling = sellingOrders.isNotEmpty || sellerListings.isNotEmpty;
    final hasBuying = buyingOrders.isNotEmpty;

    final String headerTitle = (hasSelling && hasBuying)
        ? 'Buyer & Seller History'
        : (hasSelling ? 'Seller History' : 'Buyer History');

    final visibleOrders = switch (_selectedTab) {
      'Selling' => sellingOrders,
      'Buying' => buyingOrders,
      _ => orders,
    };

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        shape: const Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF0F172A)),
          onPressed: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else {
              context.go('/profile');
            }
          },
        ),
        title: Text(
          headerTitle,
          style: const TextStyle(
            color: Color(0xFF0F172A),
            fontSize: 17,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
      ),
      body: ResponsiveContainer(
        maxWidth: 820,
        child: Column(
          children: [
            if (hasSelling && hasBuying)
              Container(
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                child: Row(
                  children: [
                    _HistoryFilterChip(
                      label: 'All (${orders.length})',
                      selected: _selectedTab == 'All',
                      onTap: () => setState(() => _selectedTab = 'All'),
                    ),
                    const SizedBox(width: 8),
                    _HistoryFilterChip(
                      label: 'Selling (${sellingOrders.length})',
                      selected: _selectedTab == 'Selling',
                      onTap: () => setState(() => _selectedTab = 'Selling'),
                    ),
                    const SizedBox(width: 8),
                    _HistoryFilterChip(
                      label: 'Buying (${buyingOrders.length})',
                      selected: _selectedTab == 'Buying',
                      onTap: () => setState(() => _selectedTab = 'Buying'),
                    ),
                  ],
                ),
              ),
            const Divider(height: 1, color: Color(0xFFE2E8F0)),
            Expanded(
              child: visibleOrders.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.receipt_long_outlined,
                              size: 46,
                              color: Color(0xFF94A3B8),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'No deal history recorded yet',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'When you reserve, hand over, or receive a campus item, the live status and rating actions appear here.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Color(0xFF64748B),
                                height: 1.45,
                              ),
                            ),
                            const SizedBox(height: 16),
                            OutlinedButton(
                              onPressed: () => context.go('/home'),
                              child: const Text('Browse Campus Feed'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: visibleOrders.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final order = visibleOrders[index];
                        return _OrderHistoryTile(
                          order: order,
                          currentUid: activeUid,
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryFilterChip extends StatelessWidget {
  const _HistoryFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : const Color(0xFF475569),
          ),
        ),
      ),
    );
  }
}

class _OrderHistoryTile extends ConsumerWidget {
  const _OrderHistoryTile({required this.order, required this.currentUid});

  final OrderModel order;
  final String currentUid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isBuyer = order.buyerId == currentUid;
    final peerName = isBuyer ? order.sellerName : order.buyerName;
    final canRate =
        order.status == DealOrderStatus.completed &&
        (isBuyer ? !order.buyerRatedSeller : !order.sellerRatedBuyer);
    final alreadyRated =
        order.status == DealOrderStatus.completed &&
        (isBuyer ? order.buyerRatedSeller : order.sellerRatedBuyer);

    final (Color bg, Color fg) = switch (order.status) {
      DealOrderStatus.reserved => (
        const Color(0xFFFEF3C7),
        const Color(0xFF92400E),
      ),
      DealOrderStatus.handedOver => (
        const Color(0xFFEFF6FF),
        AppColors.primaryDark,
      ),
      DealOrderStatus.completed => (
        const Color(0xFFECFDF5),
        const Color(0xFF047857),
      ),
      DealOrderStatus.cancelled => (
        const Color(0xFFF1F5F9),
        const Color(0xFF64748B),
      ),
    };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isBuyer
                      ? AppColors.buyingBadgeBg
                      : AppColors.sellingBadgeBg,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  isBuyer ? 'Bought' : 'Sold',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: isBuyer
                        ? AppColors.buyingBadgeText
                        : AppColors.sellingBadgeText,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  order.status.label,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                AppFormatters.relativeTime(order.updatedAt),
                style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(10),
                ),
                clipBehavior: Clip.antiAlias,
                child: order.listingPhotoUrl.isNotEmpty
                    ? SmartListingImage(
                        source: order.listingPhotoUrl,
                        fit: BoxFit.cover,
                      )
                    : const Icon(
                        Icons.inventory_2_outlined,
                        color: Color(0xFF94A3B8),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.listingTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${isBuyer ? 'Seller' : 'Buyer'}: $peerName • ${order.meetupSpot}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              PriceText(
                amount: order.listingPrice,
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
              ),
            ],
          ),
          if ((order.status == DealOrderStatus.reserved ||
                  order.status == DealOrderStatus.handedOver) &&
              isBuyer) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => ref
                    .read(orderRepositoryProvider)
                    .confirmReceivedByBuyer(order),
                icon: const Icon(Icons.check_circle_outline_rounded, size: 17),
                label: const Text('Confirm Item Received'),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF059669),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(9),
                  ),
                ),
              ),
            ),
          ],
          if (!isBuyer && order.status == DealOrderStatus.reserved) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => ref
                        .read(orderRepositoryProvider)
                        .markHandedOverBySeller(order),
                    icon: const Icon(Icons.local_shipping_outlined, size: 17),
                    label: const Text('Mark Handed Over'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(9),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: () => ref
                      .read(orderRepositoryProvider)
                      .cancelReservation(order),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFDC2626),
                    side: const BorderSide(color: Color(0xFFFECACA)),
                  ),
                  child: const Text('Release'),
                ),
              ],
            ),
          ],
          if (canRate) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => showRatePeerDialog(
                  context: context,
                  ref: ref,
                  order: order,
                  currentUid: currentUid,
                ),
                icon: const Icon(
                  Icons.star_outline_rounded,
                  size: 17,
                  color: Color(0xFFD97706),
                ),
                label: Text(
                  'Rate ${isBuyer ? 'Seller' : 'Buyer'} ($peerName)',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFFFDE68A)),
                  backgroundColor: const Color(0xFFFFFBEB),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(9),
                  ),
                ),
              ),
            ),
          ] else if (alreadyRated) ...[
            const SizedBox(height: 8),
            const Row(
              children: [
                Icon(
                  Icons.verified_rounded,
                  size: 14,
                  color: Color(0xFF059669),
                ),
                SizedBox(width: 5),
                Text(
                  'Peer feedback submitted',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF059669),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
