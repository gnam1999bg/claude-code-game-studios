import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/models/card_model.dart';
import '../../shared/models/card_template_model.dart';
import '../../shared/providers/firebase_providers.dart';
import '../../shared/services/firestore_service.dart';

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

// Stream of user's cards
final userCardsStreamProvider = StreamProvider<List<CardModel>>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return Stream.value([]);
  return ref.watch(firestoreServiceProvider).getCardsStream(user.uid);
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
  final cards = ref.watch(userCardsStreamProvider).valueOrNull ?? [];
  final uniqueIds = cards.map((c) => c.cardTemplateId).toSet();
  return uniqueIds.length;
});

// Filtered and sorted cards
final filteredAndSortedCardsProvider = Provider<List<CardModel>>((ref) {
  final cards = ref.watch(userCardsStreamProvider).valueOrNull ?? [];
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
