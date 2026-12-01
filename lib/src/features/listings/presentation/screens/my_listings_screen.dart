import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:campus_kart/src/core/constants/app_colors.dart';
import 'package:campus_kart/src/core/utils/responsive.dart';
import 'package:campus_kart/src/core/widgets/widgets.dart';
import 'package:campus_kart/src/features/auth/presentation/providers/auth_providers.dart';
import 'package:campus_kart/src/features/listings/data/listing_model.dart';
import 'package:campus_kart/src/features/listings/presentation/providers/listing_providers.dart';

class MyListingsScreen extends ConsumerStatefulWidget {
  const MyListingsScreen({super.key});

  @override
  ConsumerState<MyListingsScreen> createState() => _MyListingsScreenState();
}

class _MyListingsScreenState extends ConsumerState<MyListingsScreen> {
  ListingStatus _selectedStatus = ListingStatus.active;

  @override
  Widget build(BuildContext context) {
    final activeUid = ref.watch(activeUserIdProvider);
    final listingsAsync = ref.watch(sellerListingsStreamProvider(activeUid));
    final repo = ref.read(listingRepositoryProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: false,
        shape: const Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
        title: const Text(
          'My Listings',
          style: TextStyle(
            color: Color(0xFF0F172A),
            fontWeight: FontWeight.w800,
            fontSize: 19,
            letterSpacing: -0.3,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              onPressed: () => context.push('/create-listing'),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text(
                'New Listing',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
            ),
          ),
        ],
      ),
      body: ResponsiveContainer(
        maxWidth: 840,
        child: listingsAsync.when(
          data: (allListings) {
            final activeItems = allListings
                .where((item) => item.status == ListingStatus.active)
                .toList();
            final reservedItems = allListings
                .where((item) => item.status == ListingStatus.reserved)
                .toList();
            final soldItems = allListings
                .where((item) => item.status == ListingStatus.sold)
                .toList();

            final currentList = switch (_selectedStatus) {
              ListingStatus.active => activeItems,
              ListingStatus.reserved => reservedItems,
              ListingStatus.sold => soldItems,
            };

            return Column(
              children: [
                // ── Status Filter Tabs (Active / Reserved / Sold) ────────
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _StatusTabChip(
                          label: 'Active',
                          selected: _selectedStatus == ListingStatus.active,
                          count: activeItems.length,
                          onTap: () => setState(
                            () => _selectedStatus = ListingStatus.active,
                          ),
                        ),
                        const SizedBox(width: 8),
                        _StatusTabChip(
                          label: 'Reserved',
                          selected: _selectedStatus == ListingStatus.reserved,
                          count: reservedItems.length,
                          onTap: () => setState(
                            () => _selectedStatus = ListingStatus.reserved,
                          ),
                        ),
                        const SizedBox(width: 8),
                        _StatusTabChip(
                          label: 'Sold',
                          selected: _selectedStatus == ListingStatus.sold,
                          count: soldItems.length,
                          onTap: () => setState(
                            () => _selectedStatus = ListingStatus.sold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const Divider(height: 1, color: Color(0xFFE2E8F0)),

                // ── Listings Body ────────────────────────────────────────
                Expanded(
                  child: currentList.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  _selectedStatus == ListingStatus.sold
                                      ? Icons.check_circle_outline_rounded
                                      : Icons.inventory_2_outlined,
                                  size: 46,
                                  color: const Color(0xFF94A3B8),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'No ${_selectedStatus.label.toLowerCase()} listings yet',
                                  style: const TextStyle(
                                    color: Color(0xFF475569),
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (_selectedStatus == ListingStatus.active) ...[
                                  const SizedBox(height: 14),
                                  FilledButton.icon(
                                    onPressed: () =>
                                        context.push('/create-listing'),
                                    icon: const Icon(Icons.add_rounded),
                                    label: const Text('Post Your First Listing'),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: const Color(0xFF0F172A),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: currentList.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final item = currentList[index];
                            return _MyListingRow(
                              item: item,
                              onOpen: () => context.push('/listing/${item.id}'),
                              onMarkReserved:
                                  item.status == ListingStatus.active
                                  ? () async {
                                      await repo.markAsReserved(item.id);
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Listing marked as Reserved.',
                                            ),
                                          ),
                                        );
                                      }
                                    }
                                  : null,
                              onMarkActive: item.status != ListingStatus.active
                                  ? () async {
                                      await repo.markAsActive(item.id);
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Listing restored to Active.',
                                            ),
                                          ),
                                        );
                                      }
                                    }
                                  : null,
                              onMarkSold: item.status != ListingStatus.sold
                                  ? () async {
                                      await repo.markAsSold(item.id);
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Listing marked as Sold.',
                                            ),
                                          ),
                                        );
                                      }
                                    }
                                  : null,
                              onDelete: () async {
                                await repo.deleteListing(item.id);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Listing deleted.'),
                                    ),
                                  );
                                }
                              },
                            );
                          },
                        ),
                ),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(child: Text('Error: $err')),
        ),
      ),
    );
  }
}

class _MyListingRow extends StatelessWidget {
  const _MyListingRow({
    required this.item,
    required this.onOpen,
    required this.onDelete,
    this.onMarkReserved,
    this.onMarkActive,
    this.onMarkSold,
  });

  final ListingModel item;
  final VoidCallback onOpen;
  final VoidCallback? onMarkReserved;
  final VoidCallback? onMarkActive;
  final VoidCallback? onMarkSold;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onOpen,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 82,
                height: 82,
                child: item.photoUrls.isNotEmpty
                    ? Image.network(
                        item.photoUrls.first,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            Container(
                              color: const Color(0xFFF1F5F9),
                              child: const Icon(
                                Icons.image_outlined,
                                color: Color(0xFF94A3B8),
                              ),
                            ),
                      )
                    : Container(
                        color: const Color(0xFFF1F5F9),
                        child: const Icon(
                          Icons.image_outlined,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: Color(0xFF0F172A),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      StatusBadge(status: item.status.label, compact: true),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      PriceText(
                        amount: item.price,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${item.condition.label} • ${item.location}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (onMarkReserved != null)
                        _ActionPillButton(
                          label: 'Mark Reserved',
                          bg: const Color(0xFFFEF3C7),
                          fg: const Color(0xFFB45309),
                          onTap: onMarkReserved!,
                        ),
                      if (onMarkActive != null)
                        _ActionPillButton(
                          label: 'Mark Active',
                          bg: const Color(0xFFEFF6FF),
                          fg: const Color(0xFF1D4ED8),
                          onTap: onMarkActive!,
                        ),
                      if (onMarkSold != null)
                        _ActionPillButton(
                          label: 'Mark Sold',
                          bg: const Color(0xFFECFDF5),
                          fg: const Color(0xFF047857),
                          onTap: onMarkSold!,
                        ),
                      InkWell(
                        onTap: onDelete,
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.delete_outline_rounded,
                                size: 14,
                                color: Color(0xFFDC2626),
                              ),
                              SizedBox(width: 3),
                              Text(
                                'Delete',
                                style: TextStyle(
                                  color: Color(0xFFDC2626),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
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
      ),
    );
  }
}

class _ActionPillButton extends StatelessWidget {
  const _ActionPillButton({
    required this.label,
    required this.bg,
    required this.fg,
    required this.onTap,
  });

  final String label;
  final Color bg;
  final Color fg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: fg,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _StatusTabChip extends StatelessWidget {
  const _StatusTabChip({
    required this.label,
    required this.selected,
    required this.count,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? const Color(0xFF0F172A)
                : const Color(0xFFE2E8F0),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : const Color(0xFF475569),
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                fontSize: 12.5,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: selected
                    ? Colors.white.withValues(alpha: 0.2)
                    : const Color(0xFFE2E8F0),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  color: selected ? Colors.white : const Color(0xFF334155),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
