import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:campus_kart/src/core/constants/app_colors.dart';
import 'package:campus_kart/src/core/utils/formatters.dart';
import 'package:campus_kart/src/core/widgets/widgets.dart';
import 'package:campus_kart/src/features/listings/data/listing_model.dart';
import 'package:campus_kart/src/features/listings/presentation/providers/listing_providers.dart';

String formatInr(double amount) => AppFormatters.inr(amount);

class ListingCard extends ConsumerWidget {
  const ListingCard({super.key, required this.listing});

  final ListingModel listing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final savedIds = ref.watch(watchlistProvider);
    final isSaved = savedIds.contains(listing.id);

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/listing/${listing.id}'),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border, width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Image Container with status & watchlist toggle ────────
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Container(
                      color: AppColors.background,
                      child: listing.photoUrls.isNotEmpty
                          ? SmartListingImage(
                              source: listing.photoUrls.first,
                              fit: BoxFit.cover,
                              errorWidget: _ImageFallback(
                                category: listing.category,
                              ),
                            )
                          : _ImageFallback(category: listing.category),
                    ),

                    // Status or Featured Badge (top-left)
                    if (listing.status != ListingStatus.active)
                      Positioned(
                        top: 8,
                        left: 8,
                        child: StatusBadge(
                          status: listing.status.label,
                          compact: true,
                        ),
                      )
                    else if (listing.isFeatured)
                      const Positioned(
                        top: 8,
                        left: 8,
                        child: StatusBadge(
                          status: 'Featured',
                          showDot: false,
                          compact: true,
                        ),
                      ),

                    // Watchlist heart toggle (top-right)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Material(
                        color: Colors.white.withValues(alpha: 0.94),
                        shape: const CircleBorder(
                          side: BorderSide(color: AppColors.border),
                        ),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => ref
                              .read(watchlistProvider.notifier)
                              .toggle(listing.id),
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Icon(
                              isSaved
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              size: 16,
                              color: isSaved
                                  ? AppColors.error
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const Divider(height: 1, thickness: 1, color: AppColors.divider),

              // ── Item Information ──────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 9, 10, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 11.5,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            '${listing.category} • ${listing.location}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      listing.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Flexible(
                          child: PriceText(
                            amount: listing.price,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(width: 6),
                        ConditionBadge(
                          condition: listing.condition.label,
                          compact: true,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ImageFallback extends StatelessWidget {
  const _ImageFallback({required this.category});
  final String category;

  @override
  Widget build(BuildContext context) {
    final icon = switch (category.toLowerCase()) {
      'books' => Icons.menu_book_rounded,
      'electronics' => Icons.devices_rounded,
      'lab gear' => Icons.science_outlined,
      'cycles & sports' => Icons.pedal_bike_rounded,
      'hostel essentials' => Icons.light_outlined,
      'clothing' => Icons.checkroom_rounded,
      'furniture' => Icons.chair_outlined,
      _ => Icons.inventory_2_outlined,
    };
    return Container(
      color: AppColors.surfaceMuted,
      child: Center(
        child: Icon(icon, color: AppColors.textMuted, size: 34),
      ),
    );
  }
}
