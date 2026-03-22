import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/card_model.dart';
import '../providers/firebase_providers.dart';

final functionsServiceProvider = Provider<FunctionsService>((ref) {
  return FunctionsService(ref.watch(firebaseFunctionsProvider));
});

class FunctionsException implements Exception {
  final String code;
  final String message;

  FunctionsException({required this.code, required this.message});

  @override
  String toString() => 'FunctionsException($code): $message';
}

class UpgradeResult {
  final bool success;
  final String? newRarity;
  final double? newPower;
  final bool downgraded;
  final bool protectionUsed;

  const UpgradeResult({
    required this.success,
    this.newRarity,
    this.newPower,
    this.downgraded = false,
    this.protectionUsed = false,
  });

  factory UpgradeResult.fromMap(Map<String, dynamic> data) {
    return UpgradeResult(
      success: data['success'] as bool,
      newRarity: data['newRarity'] as String?,
      newPower: (data['newPower'] as num?)?.toDouble(),
      downgraded: data['downgraded'] as bool? ?? false,
      protectionUsed: data['protectionUsed'] as bool? ?? false,
    );
  }
}

class DailyRewardResult {
  final int day;
  final int? coins;
  final int? diamonds;
  final List<Map<String, dynamic>> items;

  const DailyRewardResult({
    required this.day,
    this.coins,
    this.diamonds,
    this.items = const [],
  });

  factory DailyRewardResult.fromMap(Map<String, dynamic> data) {
    final rewards = data['rewards'] as Map<String, dynamic>? ?? {};
    return DailyRewardResult(
      day: data['day'] as int,
      coins: rewards['coins'] as int?,
      diamonds: rewards['diamonds'] as int?,
      items: (rewards['items'] as List<dynamic>?)
              ?.map((e) => Map<String, dynamic>.from(e as Map))
              .toList() ??
          [],
    );
  }
}

class FunctionsService {
  final FirebaseFunctions _functions;

  FunctionsService(this._functions);

  Future<List<CardModel>> openPack(String packId) async {
    try {
      final result =
          await _functions.httpsCallable('openPack').call({'packId': packId});
      final data = Map<String, dynamic>.from(result.data as Map);
      final cards = (data['cards'] as List<dynamic>)
          .map((c) => _cardFromFunctionResult(Map<String, dynamic>.from(c as Map)))
          .toList();
      return cards;
    } on FirebaseFunctionsException catch (e) {
      throw FunctionsException(
        code: e.details?['code'] as String? ?? e.code,
        message: e.message ?? 'Failed to open pack',
      );
    }
  }

  Future<UpgradeResult> upgradeCard(
    String cardId, {
    bool useProtection = false,
    String? useBoost,
  }) async {
    try {
      final params = <String, dynamic>{
        'cardId': cardId,
        if (useProtection) 'useProtection': true,
        if (useBoost != null) 'useBoost': useBoost,
      };
      final result =
          await _functions.httpsCallable('upgradeCard').call(params);
      return UpgradeResult.fromMap(
          Map<String, dynamic>.from(result.data as Map));
    } on FirebaseFunctionsException catch (e) {
      throw FunctionsException(
        code: e.details?['code'] as String? ?? e.code,
        message: e.message ?? 'Failed to upgrade card',
      );
    }
  }

  Future<DailyRewardResult> claimDailyReward() async {
    try {
      final result =
          await _functions.httpsCallable('claimDailyReward').call({});
      return DailyRewardResult.fromMap(
          Map<String, dynamic>.from(result.data as Map));
    } on FirebaseFunctionsException catch (e) {
      throw FunctionsException(
        code: e.details?['code'] as String? ?? e.code,
        message: e.message ?? 'Failed to claim daily reward',
      );
    }
  }

  Future<int> sellCard(String cardId) async {
    try {
      final result = await _functions
          .httpsCallable('sellCard')
          .call({'cardId': cardId});
      final data = Map<String, dynamic>.from(result.data as Map);
      return data['coinsReceived'] as int;
    } on FirebaseFunctionsException catch (e) {
      throw FunctionsException(
        code: e.details?['code'] as String? ?? e.code,
        message: e.message ?? 'Failed to sell card',
      );
    }
  }

  CardModel _cardFromFunctionResult(Map<String, dynamic> data) {
    return CardModel(
      id: data['cardId'] as String,
      cardTemplateId: data['cardTemplateId'] as String,
      rarity: data['rarity'] as String,
      power: (data['power'] as num).toDouble(),
      powerSeed: 1.0,
      obtainedFrom: '',
      obtainedAt: DateTime.now(),
      isLocked: false,
    );
  }
}
