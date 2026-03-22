import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/models/pack_model.dart';
import '../../shared/providers/firebase_providers.dart';

/// Stream of active packs, sorted: event packs first, then by type.
final packsStreamProvider = StreamProvider<List<PackModel>>((ref) {
  final firestore = ref.watch(firestoreProvider);
  return firestore
      .collection('packs')
      .where('isActive', isEqualTo: true)
      .snapshots()
      .map((snapshot) {
    final packs =
        snapshot.docs.map((doc) => PackModel.fromFirestore(doc)).toList();
    packs.sort((a, b) {
      const order = {'event': 0, 'premium': 1, 'standard': 2};
      return (order[a.type] ?? 3).compareTo(order[b.type] ?? 3);
    });
    return packs;
  });
});

/// Data class for cards returned from the openPack cloud function.
class OpenedCard {
  final String cardId;
  final String cardTemplateId;
  final String name;
  final String imageUrl;
  final String rarity;
  final double power;

  const OpenedCard({
    required this.cardId,
    required this.cardTemplateId,
    required this.name,
    required this.imageUrl,
    required this.rarity,
    required this.power,
  });

  factory OpenedCard.fromMap(Map<String, dynamic> data) {
    return OpenedCard(
      cardId: data['cardId'] as String? ?? '',
      cardTemplateId: data['cardTemplateId'] as String? ?? '',
      name: data['name'] as String? ?? '',
      imageUrl: data['imageUrl'] as String? ?? '',
      rarity: data['rarity'] as String? ?? 'common',
      power: (data['power'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

/// State for the pack opening flow.
class PackOpeningState {
  final bool isOpening;
  final List<OpenedCard> openedCards;
  final String? error;

  const PackOpeningState({
    this.isOpening = false,
    this.openedCards = const [],
    this.error,
  });

  PackOpeningState copyWith({
    bool? isOpening,
    List<OpenedCard>? openedCards,
    String? error,
  }) {
    return PackOpeningState(
      isOpening: isOpening ?? this.isOpening,
      openedCards: openedCards ?? this.openedCards,
      error: error,
    );
  }
}

/// Notifier that handles pack opening via cloud function.
class PackOpeningNotifier extends StateNotifier<PackOpeningState> {
  final FirebaseFunctions _functions;
  final FirebaseAuth _auth;

  PackOpeningNotifier(this._functions, this._auth)
      : super(const PackOpeningState());

  Future<void> openPack(String packId) async {
    if (state.isOpening) return;
    state = const PackOpeningState(isOpening: true);

    try {
      final result = await _functions.httpsCallable('openPack').call({
        'packId': packId,
      });

      final data = result.data as Map<String, dynamic>;
      final cards = (data['cards'] as List)
          .map((c) => OpenedCard.fromMap(Map<String, dynamic>.from(c)))
          .toList();

      state = PackOpeningState(openedCards: cards);
    } on FirebaseFunctionsException catch (e) {
      state = PackOpeningState(error: e.message ?? e.code);
    } catch (e) {
      state = PackOpeningState(error: e.toString());
    }
  }

  void reset() {
    state = const PackOpeningState();
  }
}

final packOpeningProvider =
    StateNotifierProvider<PackOpeningNotifier, PackOpeningState>((ref) {
  return PackOpeningNotifier(
    ref.watch(firebaseFunctionsProvider),
    ref.watch(firebaseAuthProvider),
  );
});

/// Quick sell prices by rarity.
const Map<String, int> quickSellPrices = {
  'common': 50,
  'vip': 200,
  'diamond': 800,
  'legendary': 3000,
};
