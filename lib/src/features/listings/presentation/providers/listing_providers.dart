import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:campus_kart/src/features/listings/data/listing_model.dart';
import 'package:campus_kart/src/features/listings/data/listing_repository.dart';

// ── Repository provider ───────────────────────────────────────────────────

final _sharedMockRepo = MockListingRepository();

/// Provides the active [ListingRepository] implementation.
final listingRepositoryProvider = Provider<ListingRepository>((ref) {
  return _sharedMockRepo;
});

// ── Sort & Filter state providers ─────────────────────────────────────────

enum ListingSortOrder {
  newest('Newest first'),
  priceLowToHigh('Price: Low to High'),
  priceHighToLow('Price: High to Low');

  const ListingSortOrder(this.label);
  final String label;
}

/// Currently selected category filter. 'All' means no filter.
final selectedCategoryProvider = StateProvider<String>((ref) => 'All');

/// Current search query string entered by the user.
final searchQueryProvider = StateProvider<String>((ref) => '');

/// Current sort order selected on the marketplace home feed.
final sortOrderProvider = StateProvider<ListingSortOrder>(
  (ref) => ListingSortOrder.newest,
);

// ── Watchlist (FR-05) ─────────────────────────────────────────────────────

class WatchlistNotifier extends StateNotifier<Set<String>> {
  WatchlistNotifier() : super({'calc-fx991ex', 'hero-cycle'});

  void toggle(String listingId) {
    if (state.contains(listingId)) {
      state = {...state}..remove(listingId);
    } else {
      state = {...state, listingId};
    }
  }

  bool isSaved(String listingId) => state.contains(listingId);
}

final watchlistProvider =
    StateNotifierProvider<WatchlistNotifier, Set<String>>(
      (ref) => WatchlistNotifier(),
    );

// ── Stream providers ──────────────────────────────────────────────────────

/// Streams all active/reserved listings filtered by selected category.
final listingsStreamProvider = StreamProvider.autoDispose<List<ListingModel>>((
  ref,
) {
  final repo = ref.watch(listingRepositoryProvider);
  final category = ref.watch(selectedCategoryProvider);
  return repo.getListings(category: category);
});

/// Streams every listing regardless of status (for detail lookup & watchlist).
final allListingsStreamProvider =
    StreamProvider.autoDispose<List<ListingModel>>((ref) {
      final repo = ref.watch(listingRepositoryProvider);
      return repo.getAllListings();
    });

/// Streams listings for a specific seller [uid].
final sellerListingsStreamProvider = StreamProvider.autoDispose
    .family<List<ListingModel>, String>((ref, uid) {
      final repo = ref.watch(listingRepositoryProvider);
      return repo.getListingsBySeller(uid);
    });

/// Resolves a single listing by [id] across all statuses.
final listingByIdProvider = Provider.autoDispose.family<ListingModel?, String>((
  ref,
  id,
) {
  final all = ref.watch(allListingsStreamProvider).valueOrNull ?? [];
  for (final item in all) {
    if (item.id == id) return item;
  }
  return null;
});

// ── Derived / computed providers ──────────────────────────────────────────

/// Filters [listingsStreamProvider] by [searchQueryProvider] and sorts by [sortOrderProvider].
final visibleListingsProvider = Provider.autoDispose<List<ListingModel>>((ref) {
  final listingsAsync = ref.watch(listingsStreamProvider);
  final query = ref.watch(searchQueryProvider).toLowerCase().trim();
  final sortOrder = ref.watch(sortOrderProvider);

  return listingsAsync.when(
    data: (listings) {
      final filtered = query.isEmpty
          ? List<ListingModel>.from(listings)
          : listings.where((l) {
              return l.title.toLowerCase().contains(query) ||
                  l.description.toLowerCase().contains(query) ||
                  l.category.toLowerCase().contains(query) ||
                  l.location.toLowerCase().contains(query) ||
                  l.specs.values.any((val) => val.toLowerCase().contains(query));
            }).toList();

      switch (sortOrder) {
        case ListingSortOrder.newest:
          filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        case ListingSortOrder.priceLowToHigh:
          filtered.sort((a, b) => a.price.compareTo(b.price));
        case ListingSortOrder.priceHighToLow:
          filtered.sort((a, b) => b.price.compareTo(a.price));
      }
      return filtered;
    },
    loading: () => [],
    error: (e, st) => [],
  );
});

/// Returns the full [ListingModel] list of items currently in the user's watchlist.
final watchlistedListingsProvider = Provider.autoDispose<List<ListingModel>>((
  ref,
) {
  final savedIds = ref.watch(watchlistProvider);
  final all = ref.watch(allListingsStreamProvider).valueOrNull ?? [];
  return all.where((l) => savedIds.contains(l.id)).toList();
});
