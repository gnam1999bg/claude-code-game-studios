import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/models/card_model.dart';
import '../../shared/models/item_model.dart';
import '../../shared/models/user_model.dart';
import '../../shared/services/firestore_service.dart';
import '../../shared/services/functions_service.dart';

enum UpgradeResultType { success, fail, downgrade, protected }

class UpgradeState {
  final bool isUpgrading;
  final UpgradeResultType? lastResult;
  final UpgradeResult? lastUpgradeResult;
  final bool useProtection;
  final String? selectedBoost; // itemId of selected boost charm
  final List<ItemModel> availableItems;
  final List<InventoryItemModel> inventory;

  const UpgradeState({
    this.isUpgrading = false,
    this.lastResult,
    this.lastUpgradeResult,
    this.useProtection = false,
    this.selectedBoost,
    this.availableItems = const [],
    this.inventory = const [],
  });

  UpgradeState copyWith({
    bool? isUpgrading,
    UpgradeResultType? lastResult,
    UpgradeResult? lastUpgradeResult,
    bool? useProtection,
    String? selectedBoost,
    List<ItemModel>? availableItems,
    List<InventoryItemModel>? inventory,
    bool clearLastResult = false,
    bool clearSelectedBoost = false,
  }) {
    return UpgradeState(
      isUpgrading: isUpgrading ?? this.isUpgrading,
      lastResult: clearLastResult ? null : (lastResult ?? this.lastResult),
      lastUpgradeResult: clearLastResult
          ? null
          : (lastUpgradeResult ?? this.lastUpgradeResult),
      useProtection: useProtection ?? this.useProtection,
      selectedBoost: clearSelectedBoost
          ? null
          : (selectedBoost ?? this.selectedBoost),
      availableItems: availableItems ?? this.availableItems,
      inventory: inventory ?? this.inventory,
    );
  }
}

class UpgradeNotifier extends StateNotifier<UpgradeState> {
  final FunctionsService _functionsService;
  final FirestoreService _firestoreService;
  final Ref _ref;

  UpgradeNotifier(this._functionsService, this._firestoreService, this._ref)
      : super(const UpgradeState()) {
    _loadItems();
  }

  Future<void> _loadItems() async {
    try {
      final items = await _firestoreService.getItems();
      state = state.copyWith(availableItems: items);
    } catch (_) {}
  }

  void updateInventory(List<InventoryItemModel> inventory) {
    state = state.copyWith(inventory: inventory);
  }

  void toggleProtection() {
    state = state.copyWith(useProtection: !state.useProtection);
  }

  void selectBoost(String? itemId) {
    if (state.selectedBoost == itemId) {
      state = state.copyWith(clearSelectedBoost: true);
    } else {
      state = state.copyWith(
        selectedBoost: itemId,
        clearSelectedBoost: itemId == null,
      );
    }
  }

  void clearResult() {
    state = state.copyWith(clearLastResult: true);
  }

  int getInventoryCount(String itemId) {
    final inv = state.inventory.where((i) => i.itemId == itemId);
    if (inv.isEmpty) return 0;
    return inv.first.quantity;
  }

  Future<void> upgradeCard(CardModel card) async {
    state = state.copyWith(isUpgrading: true, clearLastResult: true);

    try {
      final result = await _functionsService.upgradeCard(
        card.id,
        useProtection: state.useProtection,
        useBoost: state.selectedBoost,
      );

      UpgradeResultType resultType;
      if (result.success) {
        resultType = UpgradeResultType.success;
      } else if (result.protectionUsed) {
        resultType = UpgradeResultType.protected;
      } else if (result.downgraded) {
        resultType = UpgradeResultType.downgrade;
      } else {
        resultType = UpgradeResultType.fail;
      }

      state = state.copyWith(
        isUpgrading: false,
        lastResult: resultType,
        lastUpgradeResult: result,
        useProtection: false,
        clearSelectedBoost: true,
      );
    } on FunctionsException catch (e) {
      state = state.copyWith(isUpgrading: false);
      throw e;
    } catch (e) {
      state = state.copyWith(isUpgrading: false);
      rethrow;
    }
  }

  static const baseRates = {
    'common': 0.60,
    'vip': 0.40,
    'diamond': 0.20,
  };

  static const pityRates = {
    'common': 0.05,
    'vip': 0.04,
    'diamond': 0.03,
  };

  static const upgradeCosts = {
    'common': 200,
    'vip': 500,
    'diamond': 1500,
  };

  static const nextRarityKey = {
    'common': 'vip',
    'vip': 'diamond',
    'diamond': 'legendary',
  };

  static const nextRarityLabel = {
    'common': 'VIP',
    'vip': 'Diamond',
    'diamond': 'Legendary',
  };

  double getDisplayedRate(String currentRarity, UserModel user) {
    final targetKey = nextRarityKey[currentRarity];
    if (targetKey == null) return 0;

    final base = baseRates[currentRarity] ?? 0;
    final pityRate = pityRates[currentRarity] ?? 0;
    final pityCount = user.pityCounter[targetKey] ?? 0;
    final pityBonus = pityCount * pityRate;

    double boostBonus = 0;
    if (state.selectedBoost != null) {
      final boostItem = state.availableItems
          .where((i) => i.id == state.selectedBoost)
          .firstOrNull;
      if (boostItem != null) {
        boostBonus = ((boostItem.effect['bonusPercent'] as num?) ?? 0) / 100.0;
      }
    }

    final total = base + pityBonus + boostBonus;
    return total.clamp(0.0, 0.95);
  }

  double getBaseRate(String currentRarity) {
    return baseRates[currentRarity] ?? 0;
  }

  double getPityBonus(String currentRarity, UserModel user) {
    final targetKey = nextRarityKey[currentRarity];
    if (targetKey == null) return 0;
    final pityRate = pityRates[currentRarity] ?? 0;
    final pityCount = user.pityCounter[targetKey] ?? 0;
    return pityCount * pityRate;
  }

  double getBoostBonus() {
    if (state.selectedBoost == null) return 0;
    final boostItem = state.availableItems
        .where((i) => i.id == state.selectedBoost)
        .firstOrNull;
    if (boostItem != null) {
      return ((boostItem.effect['bonusPercent'] as num?) ?? 0) / 100.0;
    }
    return 0;
  }

  int getUpgradeCost(String currentRarity) {
    return upgradeCosts[currentRarity] ?? 0;
  }

  int getRemainingUpgrades(UserModel user) {
    final base = 5;
    final extra = user.dailyExtraUpgradesBought;
    return (base + extra) - user.dailyUpgradesUsed;
  }

  bool canBuyExtraUpgrade(UserModel user) {
    return user.dailyExtraUpgradesBought < 5;
  }
}

final upgradeProvider =
    StateNotifierProvider<UpgradeNotifier, UpgradeState>((ref) {
  final functionsService = ref.watch(functionsServiceProvider);
  final firestoreService = ref.watch(firestoreServiceProvider);
  return UpgradeNotifier(functionsService, firestoreService, ref);
});

final inventoryStreamProvider =
    StreamProvider.family<List<InventoryItemModel>, String>((ref, userId) {
  final firestoreService = ref.watch(firestoreServiceProvider);
  return firestoreService.getInventoryStream(userId);
});
