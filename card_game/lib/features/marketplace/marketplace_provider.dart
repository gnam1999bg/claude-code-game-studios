import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/models/listing_model.dart';
import '../../shared/providers/firebase_providers.dart';
import '../../shared/services/firestore_service.dart';
import '../../shared/services/functions_service.dart';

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

// Marketplace listings stream
final marketplaceListingsProvider = StreamProvider<List<ListingModel>>((ref) {
  final rarityFilter = ref.watch(marketplaceRarityFilterProvider);
  final sortBy = ref.watch(marketplaceSortProvider);

  String? rarity;
  if (rarityFilter != MarketplaceRarityFilter.all) {
    rarity = rarityFilter.name;
  }

  String sortByStr;
  switch (sortBy) {
    case MarketplaceSortBy.priceAsc:
      sortByStr = 'price_asc';
    case MarketplaceSortBy.priceDesc:
      sortByStr = 'price_desc';
    case MarketplaceSortBy.power:
      sortByStr = 'power';
    case MarketplaceSortBy.recent:
      sortByStr = 'recent';
  }

  return ref
      .watch(firestoreServiceProvider)
      .getMarketplaceStream(rarity: rarity, sortBy: sortByStr);
});

// My listings stream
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
