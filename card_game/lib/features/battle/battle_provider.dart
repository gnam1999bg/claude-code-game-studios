import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/models/card_model.dart';
import '../../shared/services/functions_service.dart';

class BattleResult {
  final String battleId;
  final String status;
  final List<Map<String, dynamic>> rounds;
  final String? winnerId;
  final Map<String, dynamic> rewards;

  const BattleResult({
    required this.battleId,
    required this.status,
    this.rounds = const [],
    this.winnerId,
    this.rewards = const {},
  });

  factory BattleResult.fromMap(Map<String, dynamic> data) {
    return BattleResult(
      battleId: data['battleId'] as String? ?? '',
      status: data['status'] as String? ?? 'matching',
      rounds: (data['rounds'] as List<dynamic>?)
              ?.map((r) => Map<String, dynamic>.from(r as Map))
              .toList() ??
          [],
      winnerId: data['winnerId'] as String?,
      rewards: data['rewards'] != null
          ? Map<String, dynamic>.from(data['rewards'] as Map)
          : {},
    );
  }
}

class BattleState {
  final List<CardModel> selectedDeck;
  final bool isSearching;
  final BattleResult? result;
  final String? error;

  const BattleState({
    this.selectedDeck = const [],
    this.isSearching = false,
    this.result,
    this.error,
  });

  double get totalPower =>
      selectedDeck.fold(0.0, (sum, card) => sum + card.power);

  bool get isDeckReady => selectedDeck.length == 5;

  BattleState copyWith({
    List<CardModel>? selectedDeck,
    bool? isSearching,
    BattleResult? result,
    String? error,
    bool clearResult = false,
    bool clearError = false,
  }) {
    return BattleState(
      selectedDeck: selectedDeck ?? this.selectedDeck,
      isSearching: isSearching ?? this.isSearching,
      result: clearResult ? null : (result ?? this.result),
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class BattleNotifier extends StateNotifier<BattleState> {
  final FunctionsService _functionsService;

  BattleNotifier(this._functionsService) : super(const BattleState());

  void toggleCard(CardModel card) {
    final current = List<CardModel>.from(state.selectedDeck);
    final index = current.indexWhere((c) => c.id == card.id);
    if (index >= 0) {
      current.removeAt(index);
    } else if (current.length < 5) {
      current.add(card);
    }
    state = state.copyWith(selectedDeck: current, clearError: true);
  }

  bool isSelected(String cardId) {
    return state.selectedDeck.any((c) => c.id == cardId);
  }

  void clearDeck() {
    state = state.copyWith(selectedDeck: [], clearResult: true, clearError: true);
  }

  Future<void> findMatch() async {
    if (!state.isDeckReady) return;

    state = state.copyWith(isSearching: true, clearResult: true, clearError: true);

    try {
      final deckCardIds = state.selectedDeck.map((c) => c.id).toList();
      final data = await _functionsService.callFunction(
        'findMatch',
        {'deckCardIds': deckCardIds},
      );
      final result = BattleResult.fromMap(data);
      state = state.copyWith(isSearching: false, result: result);
    } on FunctionsException catch (e) {
      state = state.copyWith(isSearching: false, error: e.message);
    } catch (e) {
      state = state.copyWith(isSearching: false, error: 'Failed to find match');
    }
  }
}

final battleProvider =
    StateNotifierProvider<BattleNotifier, BattleState>((ref) {
  final functionsService = ref.watch(functionsServiceProvider);
  return BattleNotifier(functionsService);
});
