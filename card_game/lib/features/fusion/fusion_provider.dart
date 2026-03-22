import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/models/card_model.dart';
import '../../shared/services/functions_service.dart';

class FusionResult {
  final String cardId;
  final String cardTemplateId;
  final String name;
  final String imageUrl;
  final String rarity;
  final double power;

  const FusionResult({
    required this.cardId,
    required this.cardTemplateId,
    required this.name,
    required this.imageUrl,
    required this.rarity,
    required this.power,
  });

  factory FusionResult.fromMap(Map<String, dynamic> data) {
    return FusionResult(
      cardId: data['cardId'] as String? ?? '',
      cardTemplateId: data['cardTemplateId'] as String? ?? '',
      name: data['name'] as String? ?? 'Unknown',
      imageUrl: data['imageUrl'] as String? ?? '',
      rarity: data['rarity'] as String? ?? '',
      power: (data['power'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class FusionState {
  final List<CardModel> selectedCards;
  final bool isFusing;
  final FusionResult? result;
  final String? error;

  const FusionState({
    this.selectedCards = const [],
    this.isFusing = false,
    this.result,
    this.error,
  });

  bool get isReady => selectedCards.length == 3;

  String? get selectedRarity =>
      selectedCards.isNotEmpty ? selectedCards.first.rarity : null;

  static const nextRarityMap = {
    'common': 'vip',
    'vip': 'diamond',
    'diamond': 'legendary',
  };

  static const fusionCosts = {
    'common': 100,
    'vip': 300,
    'diamond': 1000,
  };

  String? get resultRarity =>
      selectedRarity != null ? nextRarityMap[selectedRarity] : null;

  int get cost =>
      selectedRarity != null ? (fusionCosts[selectedRarity] ?? 0) : 0;

  FusionState copyWith({
    List<CardModel>? selectedCards,
    bool? isFusing,
    FusionResult? result,
    String? error,
    bool clearResult = false,
    bool clearError = false,
  }) {
    return FusionState(
      selectedCards: selectedCards ?? this.selectedCards,
      isFusing: isFusing ?? this.isFusing,
      result: clearResult ? null : (result ?? this.result),
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class FusionNotifier extends StateNotifier<FusionState> {
  final FunctionsService _functionsService;

  FusionNotifier(this._functionsService) : super(const FusionState());

  void toggleCard(CardModel card) {
    final current = List<CardModel>.from(state.selectedCards);
    final index = current.indexWhere((c) => c.id == card.id);

    if (index >= 0) {
      current.removeAt(index);
    } else if (current.length < 3) {
      // Only allow same rarity
      if (current.isNotEmpty && current.first.rarity != card.rarity) return;
      // Don't allow legendary
      if (card.rarity == 'legendary') return;
      // Don't allow locked
      if (card.isLocked) return;
      current.add(card);
    }

    state = state.copyWith(selectedCards: current, clearError: true, clearResult: true);
  }

  bool isSelected(String cardId) {
    return state.selectedCards.any((c) => c.id == cardId);
  }

  bool canSelect(CardModel card) {
    if (card.isLocked || card.rarity == 'legendary') return false;
    if (state.selectedCards.isEmpty) return true;
    return card.rarity == state.selectedCards.first.rarity &&
        state.selectedCards.length < 3 &&
        !isSelected(card.id);
  }

  void clearSelection() {
    state = state.copyWith(
      selectedCards: [],
      clearResult: true,
      clearError: true,
    );
  }

  Future<void> fuseCards() async {
    if (!state.isReady) return;

    state = state.copyWith(isFusing: true, clearError: true);

    try {
      final cardIds = state.selectedCards.map((c) => c.id).toList();
      final data = await _functionsService.callFunction(
        'fuseCards',
        {'cardIds': cardIds},
      );
      final result = FusionResult.fromMap(data);
      state = state.copyWith(
        isFusing: false,
        result: result,
        selectedCards: [],
      );
    } on FunctionsException catch (e) {
      state = state.copyWith(isFusing: false, error: e.message);
    } catch (e) {
      state = state.copyWith(isFusing: false, error: 'Fusion failed');
    }
  }
}

final fusionProvider =
    StateNotifierProvider<FusionNotifier, FusionState>((ref) {
  final functionsService = ref.watch(functionsServiceProvider);
  return FusionNotifier(functionsService);
});
