import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/models/card_model.dart';
import '../../shared/models/card_template_model.dart';
import '../../shared/providers/firebase_providers.dart';
import '../../shared/services/firestore_service.dart';
import '../../shared/services/paginated_query.dart';

// Rarity filter options
enum RarityFilter { all, common, vip, diamond, legendary }

// Sort options
enum CardSortBy { power, rarity, recent }

// Filter state
final selectedRarityProvider = StateProvider<RarityFilter>((ref) {
  return RarityFilter.all;
});

// Sort state
final sortByProvider = StateProvider<CardSortBy>((ref) {
  return CardSortBy.recent;
});

// Card templates cache
final cardTemplatesProvider =
    FutureProvider<Map<String, CardTemplateModel>>((ref) async {
  final templates =
      await ref.watch(firestoreServiceProvider).getCardTemplates();
  return {for (final t in templates) t.id: t};
});

// Total unique template count (for "X/Y" display)
final totalTemplateCountProvider = Provider<int>((ref) {
  final templates = ref.watch(cardTemplatesProvider).valueOrNull;
  return templates?.length ?? 0;
});

// Unique owned template count
final ownedTemplateCountProvider = Provider<int>((ref) {
  final cards = ref.watch(paginatedCollectionProvider).cards;
  final uniqueIds = cards.map((c) => c.cardTemplateId).toSet();
  return uniqueIds.length;
});

// Paginated collection state
class PaginatedCollectionState {
  final List<CardModel> cards;
  final bool hasMoreCards;
  final bool isLoading;
  final bool isLoadingMore;
  final DocumentSnapshot? lastDocument;

  const PaginatedCollectionState({
    this.cards = const [],
    this.hasMoreCards = true,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.lastDocument,
  });

  PaginatedCollectionState copyWith({
    List<CardModel>? cards,
    bool? hasMoreCards,
    bool? isLoading,
    bool? isLoadingMore,
    DocumentSnapshot? lastDocument,
  }) {
    return PaginatedCollectionState(
      cards: cards ?? this.cards,
      hasMoreCards: hasMoreCards ?? this.hasMoreCards,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      lastDocument: lastDocument ?? this.lastDocument,
    );
  }
}

final paginatedCollectionProvider = StateNotifierProvider<
    PaginatedCollectionNotifier, PaginatedCollectionState>((ref) {
  final firestore = ref.watch(firestoreProvider);
  final user = ref.watch(authStateProvider).valueOrNull;
  return PaginatedCollectionNotifier(firestore, user?.uid);
});

class PaginatedCollectionNotifier
    extends StateNotifier<PaginatedCollectionState> {
  final FirebaseFirestore _firestore;
  final String? _userId;
  static const _pageSize = 20;

  PaginatedCollectionNotifier(this._firestore, this._userId)
      : super(const PaginatedCollectionState()) {
    if (_userId != null) {
      loadInitial();
    }
  }

  Query<Map<String, dynamic>> _baseQuery() {
    return _firestore
        .collection('users')
        .doc(_userId)
        .collection('cards')
        .orderBy('obtainedAt', descending: true);
  }

  Future<void> loadInitial() async {
    if (_userId == null) return;
    state = state.copyWith(isLoading: true);

    final result = await PaginatedQuery.loadPage<CardModel>(
      query: _baseQuery(),
      pageSize: _pageSize,
      fromDoc: (doc) => CardModel.fromFirestore(doc),
    );

    state = PaginatedCollectionState(
      cards: result.items,
      hasMoreCards: result.hasMore,
      isLoading: false,
      lastDocument: result.lastDocument,
    );
  }

  Future<void> loadMore() async {
    if (!state.hasMoreCards || state.isLoadingMore || _userId == null) return;
    state = state.copyWith(isLoadingMore: true);

    final result = await PaginatedQuery.loadPage<CardModel>(
      query: _baseQuery(),
      pageSize: _pageSize,
      fromDoc: (doc) => CardModel.fromFirestore(doc),
      lastDocument: state.lastDocument,
    );

    state = state.copyWith(
      cards: [...state.cards, ...result.items],
      hasMoreCards: result.hasMore,
      isLoadingMore: false,
      lastDocument: result.lastDocument,
    );
  }

  Future<void> refresh() async {
    await loadInitial();
  }
}

// Filtered and sorted cards (operates on loaded paginated cards)
final filteredAndSortedCardsProvider = Provider<List<CardModel>>((ref) {
  final paginatedState = ref.watch(paginatedCollectionProvider);
  final cards = paginatedState.cards;
  final rarityFilter = ref.watch(selectedRarityProvider);
  final sortBy = ref.watch(sortByProvider);

  // Filter
  var filtered = cards;
  if (rarityFilter != RarityFilter.all) {
    final rarityName = rarityFilter.name;
    filtered = cards.where((c) => c.rarity == rarityName).toList();
  }

  // Sort
  final sorted = List<CardModel>.from(filtered);
  switch (sortBy) {
    case CardSortBy.power:
      sorted.sort((a, b) => b.power.compareTo(a.power));
    case CardSortBy.rarity:
      sorted.sort((a, b) => _rarityOrder(b.rarity) - _rarityOrder(a.rarity));
    case CardSortBy.recent:
      sorted.sort((a, b) => b.obtainedAt.compareTo(a.obtainedAt));
  }

  return sorted;
});

int _rarityOrder(String rarity) {
  switch (rarity) {
    case 'common':
      return 0;
    case 'vip':
      return 1;
    case 'diamond':
      return 2;
    case 'legendary':
      return 3;
    default:
      return 0;
  }
}
