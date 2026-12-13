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

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D0F172A),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push('/listing/${listing.id}'),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFDCE7F7), width: 1.2),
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
                        color: const Color(0xFFEFF6FF),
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
              Container(
                color: const Color(0xFFFCFDFF),
                padding: const EdgeInsets.fromLTRB(10, 9, 10, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            listing.category,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.primaryDark,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 5),
                        const Icon(
                          Icons.location_on_outlined,
                          size: 11,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(width: 2),
                        Expanded(
                          child: Text(
                            listing.location,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      listing.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: PriceText(
                              amount: listing.price,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                            ),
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
