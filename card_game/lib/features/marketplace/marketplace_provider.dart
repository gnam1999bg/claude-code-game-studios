import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/models/listing_model.dart';
import '../../shared/providers/firebase_providers.dart';
import '../../shared/services/firestore_service.dart';
import '../../shared/services/functions_service.dart';
import '../../shared/services/paginated_query.dart';

// Rarity filter for marketplace
enum MarketplaceRarityFilter { all, common, vip, diamond, legendary }

// Sort options for marketplace
enum MarketplaceSortBy { recent, priceAsc, priceDesc, power }

// Filter state
final marketplaceRarityFilterProvider =
    StateProvider<MarketplaceRarityFilter>((ref) => MarketplaceRarityFilter.all);

// Sort state
final marketplaceSortProvider =
    StateProvider<MarketplaceSortBy>((ref) => MarketplaceSortBy.recent);

// Search query state
final marketplaceSearchQueryProvider = StateProvider<String>((ref) => '');

// Paginated marketplace state
class PaginatedMarketplaceState {
  final List<ListingModel> listings;
  final bool hasMore;
  final bool isLoading;
  final bool isLoadingMore;
  final DocumentSnapshot? lastDocument;

  const PaginatedMarketplaceState({
    this.listings = const [],
    this.hasMore = true,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.lastDocument,
  });

  PaginatedMarketplaceState copyWith({
    List<ListingModel>? listings,
    bool? hasMore,
    bool? isLoading,
    bool? isLoadingMore,
    DocumentSnapshot? lastDocument,
  }) {
    return PaginatedMarketplaceState(
      listings: listings ?? this.listings,
      hasMore: hasMore ?? this.hasMore,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      lastDocument: lastDocument ?? this.lastDocument,
    );
  }
}

final paginatedMarketplaceProvider = StateNotifierProvider<
    PaginatedMarketplaceNotifier, PaginatedMarketplaceState>((ref) {
  final firestore = ref.watch(firestoreProvider);
  final rarityFilter = ref.watch(marketplaceRarityFilterProvider);
  final sortBy = ref.watch(marketplaceSortProvider);
  return PaginatedMarketplaceNotifier(firestore, rarityFilter, sortBy);
});

class PaginatedMarketplaceNotifier
    extends StateNotifier<PaginatedMarketplaceState> {
  final FirebaseFirestore _firestore;
  final MarketplaceRarityFilter _rarityFilter;
  final MarketplaceSortBy _sortBy;
  static const _pageSize = 15;

  PaginatedMarketplaceNotifier(
    this._firestore,
    this._rarityFilter,
    this._sortBy,
  ) : super(const PaginatedMarketplaceState()) {
    loadInitial();
  }

  Query<Map<String, dynamic>> _baseQuery() {
    Query<Map<String, dynamic>> query = _firestore
        .collection('marketplace')
        .where('status', isEqualTo: 'active');

    if (_rarityFilter != MarketplaceRarityFilter.all) {
      query = query.where('cardRarity', isEqualTo: _rarityFilter.name);
    }

    switch (_sortBy) {
      case MarketplaceSortBy.priceAsc:
        query = query.orderBy('price', descending: false);
      case MarketplaceSortBy.priceDesc:
        query = query.orderBy('price', descending: true);
      case MarketplaceSortBy.power:
        query = query.orderBy('cardPower', descending: true);
      case MarketplaceSortBy.recent:
        query = query.orderBy('listedAt', descending: true);
    }

    return query;
  }

  Future<void> loadInitial() async {
    state = state.copyWith(isLoading: true);

    final result = await PaginatedQuery.loadPage<ListingModel>(
      query: _baseQuery(),
      pageSize: _pageSize,
      fromDoc: (doc) => ListingModel.fromFirestore(doc),
    );

    state = PaginatedMarketplaceState(
      listings: result.items,
      hasMore: result.hasMore,
      isLoading: false,
      lastDocument: result.lastDocument,
    );
  }

  Future<void> loadMore() async {
    if (!state.hasMore || state.isLoadingMore) return;
    state = state.copyWith(isLoadingMore: true);

    final result = await PaginatedQuery.loadPage<ListingModel>(
      query: _baseQuery(),
      pageSize: _pageSize,
      fromDoc: (doc) => ListingModel.fromFirestore(doc),
      lastDocument: state.lastDocument,
    );

    state = state.copyWith(
      listings: [...state.listings, ...result.items],
      hasMore: result.hasMore,
      isLoadingMore: false,
      lastDocument: result.lastDocument,
    );
  }

  Future<void> refresh() async {
    await loadInitial();
  }
}

// My listings stream (no pagination needed — typically small)
final myListingsProvider = StreamProvider<List<ListingModel>>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return Stream.value([]);
  return ref.watch(firestoreServiceProvider).getMyListingsStream(user.uid);
});

// Search results
final marketplaceSearchResultsProvider =
    FutureProvider<List<ListingModel>>((ref) async {
  final query = ref.watch(marketplaceSearchQueryProvider);
  if (query.isEmpty) return [];
  return ref.watch(firestoreServiceProvider).searchListings(query);
});

// Actions provider
final marketplaceActionsProvider = Provider<MarketplaceActions>((ref) {
  return MarketplaceActions(ref.watch(functionsServiceProvider));
});

class MarketplaceActions {
  final FunctionsService _functions;

  MarketplaceActions(this._functions);

  Future<String> listCard(String cardId, int price) {
    return _functions.listCardForSale(cardId, price);
  }

  Future<BuyResult> buyCard(String listingId) {
    return _functions.buyCard(listingId);
  }

  Future<void> cancelListing(String listingId) {
    return _functions.cancelListing(listingId);
  }
}
