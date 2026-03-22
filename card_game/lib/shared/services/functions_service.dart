import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/card_model.dart';
import '../models/leaderboard_entry_model.dart';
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

class PurchaseResult {
  final int diamonds;
  final int newBalance;

  const PurchaseResult({required this.diamonds, required this.newBalance});

  factory PurchaseResult.fromMap(Map<String, dynamic> data) {
    return PurchaseResult(
      diamonds: data['diamonds'] as int,
      newBalance: data['newBalance'] as int,
    );
  }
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

class BuyResult {
  final String cardId;
  final int pricePaid;

  const BuyResult({required this.cardId, required this.pricePaid});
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

  Future<String> createCard({
    required String name,
    required String description,
    required String imageBase64,
  }) async {
    try {
      final result = await _functions.httpsCallable('createCard').call({
        'name': name,
        'description': description,
        'imageBase64': imageBase64,
      });
      final data = Map<String, dynamic>.from(result.data as Map);
      return data['cardId'] as String;
    } on FirebaseFunctionsException catch (e) {
      throw FunctionsException(
        code: e.details?['code'] as String? ?? e.code,
        message: e.message ?? 'Failed to create card',
      );
    }
  }

  Future<String> listCardForSale(String cardId, int price) async {
    try {
      final result = await _functions.httpsCallable('listCard').call({
        'cardId': cardId,
        'price': price,
      });
      final data = Map<String, dynamic>.from(result.data as Map);
      return data['listingId'] as String;
    } on FirebaseFunctionsException catch (e) {
      throw FunctionsException(
        code: e.details?['code'] as String? ?? e.code,
        message: e.message ?? 'Failed to list card',
      );
    }
  }

  Future<BuyResult> buyCard(String listingId) async {
    try {
      final result = await _functions.httpsCallable('buyCard').call({
        'listingId': listingId,
      });
      final data = Map<String, dynamic>.from(result.data as Map);
      return BuyResult(
        cardId: data['cardId'] as String,
        pricePaid: data['pricePaid'] as int,
      );
    } on FirebaseFunctionsException catch (e) {
      throw FunctionsException(
        code: e.details?['code'] as String? ?? e.code,
        message: e.message ?? 'Failed to buy card',
      );
    }
  }

  Future<void> cancelListing(String listingId) async {
    try {
      await _functions.httpsCallable('cancelListing').call({
        'listingId': listingId,
      });
    } on FirebaseFunctionsException catch (e) {
      throw FunctionsException(
        code: e.details?['code'] as String? ?? e.code,
        message: e.message ?? 'Failed to cancel listing',
      );
    }
  }

  Future<LeaderboardResult> getLeaderboard(String boardId, {int limit = 50}) async {
    try {
      final result = await _functions
          .httpsCallable('getLeaderboard')
          .call({'boardId': boardId, 'limit': limit});
      return LeaderboardResult.fromMap(
          Map<String, dynamic>.from(result.data as Map));
    } on FirebaseFunctionsException catch (e) {
      throw FunctionsException(
        code: e.details?['code'] as String? ?? e.code,
        message: e.message ?? 'Failed to get leaderboard',
      );
    }
  }

  Future<void> joinEvent(String eventId) async {
    try {
      await _functions
          .httpsCallable('joinEvent')
          .call({'eventId': eventId});
    } on FirebaseFunctionsException catch (e) {
      throw FunctionsException(
        code: e.details?['code'] as String? ?? e.code,
        message: e.message ?? 'Failed to join event',
      );
    }
  }

  Future<Map<String, dynamic>> claimEventReward(String eventId, int threshold) async {
    try {
      final result = await _functions
          .httpsCallable('claimEventReward')
          .call({'eventId': eventId, 'threshold': threshold});
      return Map<String, dynamic>.from(result.data as Map);
    } on FirebaseFunctionsException catch (e) {
      throw FunctionsException(
        code: e.details?['code'] as String? ?? e.code,
        message: e.message ?? 'Failed to claim event reward',
      );
    }
  }

  Future<PurchaseResult> verifyPurchase(
    String productId,
    String receipt,
    String platform,
  ) async {
    try {
      final result =
          await _functions.httpsCallable('verifyPurchase').call({
        'productId': productId,
        'receipt': receipt,
        'platform': platform,
      });
      return PurchaseResult.fromMap(
          Map<String, dynamic>.from(result.data as Map));
    } on FirebaseFunctionsException catch (e) {
      throw FunctionsException(
        code: e.details?['code'] as String? ?? e.code,
        message: e.message ?? 'Failed to verify purchase',
      );
    }
  }

  Future<Map<String, dynamic>> callFunction(
    String name,
    Map<String, dynamic> params,
  ) async {
    try {
      final result = await _functions.httpsCallable(name).call(params);
      return Map<String, dynamic>.from(result.data as Map);
    } on FirebaseFunctionsException catch (e) {
      throw FunctionsException(
        code: e.details?['code'] as String? ?? e.code,
        message: e.message ?? 'Failed to call $name',
      );
    }
  }

  // --- Guilds ---

  Future<String> createGuild(String name, String description) async {
    try {
      final result = await _functions.httpsCallable('createGuild').call({
        'name': name,
        'description': description,
      });
      final data = Map<String, dynamic>.from(result.data as Map);
      return data['guildId'] as String;
    } on FirebaseFunctionsException catch (e) {
      throw FunctionsException(
        code: e.details?['code'] as String? ?? e.code,
        message: e.message ?? 'Failed to create guild',
      );
    }
  }

  Future<void> joinGuild(String guildId) async {
    try {
      await _functions.httpsCallable('joinGuild').call({'guildId': guildId});
    } on FirebaseFunctionsException catch (e) {
      throw FunctionsException(
        code: e.details?['code'] as String? ?? e.code,
        message: e.message ?? 'Failed to join guild',
      );
    }
  }

  Future<void> leaveGuild() async {
    try {
      await _functions.httpsCallable('leaveGuild').call({});
    } on FirebaseFunctionsException catch (e) {
      throw FunctionsException(
        code: e.details?['code'] as String? ?? e.code,
        message: e.message ?? 'Failed to leave guild',
      );
    }
  }

  Future<String> sendGuildMessage(String message) async {
    try {
      final result = await _functions
          .httpsCallable('sendGuildMessage')
          .call({'message': message});
      final data = Map<String, dynamic>.from(result.data as Map);
      return data['messageId'] as String;
    } on FirebaseFunctionsException catch (e) {
      throw FunctionsException(
        code: e.details?['code'] as String? ?? e.code,
        message: e.message ?? 'Failed to send message',
      );
    }
  }

  Future<void> kickMember(String userId) async {
    try {
      await _functions.httpsCallable('kickMember').call({'userId': userId});
    } on FirebaseFunctionsException catch (e) {
      throw FunctionsException(
        code: e.details?['code'] as String? ?? e.code,
        message: e.message ?? 'Failed to kick member',
      );
    }
  }

  // --- Trading ---

  Future<String> createTradeOffer(
    String receiverId,
    List<String> myCardIds,
    List<String> theirCardIds,
  ) async {
    try {
      final result = await _functions.httpsCallable('createTradeOffer').call({
        'receiverId': receiverId,
        'myCardIds': myCardIds,
        'theirCardIds': theirCardIds,
      });
      final data = Map<String, dynamic>.from(result.data as Map);
      return data['offerId'] as String;
    } on FirebaseFunctionsException catch (e) {
      throw FunctionsException(
        code: e.details?['code'] as String? ?? e.code,
        message: e.message ?? 'Failed to create trade offer',
      );
    }
  }

  Future<void> respondToTrade(String offerId, bool accept) async {
    try {
      await _functions.httpsCallable('respondToTrade').call({
        'offerId': offerId,
        'accept': accept,
      });
    } on FirebaseFunctionsException catch (e) {
      throw FunctionsException(
        code: e.details?['code'] as String? ?? e.code,
        message: e.message ?? 'Failed to respond to trade',
      );
    }
  }

  Future<void> cancelTrade(String offerId) async {
    try {
      await _functions
          .httpsCallable('cancelTrade')
          .call({'offerId': offerId});
    } on FirebaseFunctionsException catch (e) {
      throw FunctionsException(
        code: e.details?['code'] as String? ?? e.code,
        message: e.message ?? 'Failed to cancel trade',
      );
    }
  }

  // --- Battle ---

  Future<Map<String, dynamic>> findMatch(List<String> deckCardIds) async {
    try {
      final result = await _functions
          .httpsCallable('findMatch')
          .call({'deckCardIds': deckCardIds});
      return Map<String, dynamic>.from(result.data as Map);
    } on FirebaseFunctionsException catch (e) {
      throw FunctionsException(
        code: e.details?['code'] as String? ?? e.code,
        message: e.message ?? 'Failed to find match',
      );
    }
  }

  // --- Fusion ---

  Future<Map<String, dynamic>> fuseCards(List<String> cardIds) async {
    try {
      final result = await _functions
          .httpsCallable('fuseCards')
          .call({'cardIds': cardIds});
      return Map<String, dynamic>.from(result.data as Map);
    } on FirebaseFunctionsException catch (e) {
      throw FunctionsException(
        code: e.details?['code'] as String? ?? e.code,
        message: e.message ?? 'Failed to fuse cards',
      );
    }
  }

  // --- Frames ---

  Future<void> purchaseFrame(String frameId) async {
    try {
      await _functions
          .httpsCallable('purchaseFrame')
          .call({'frameId': frameId});
    } on FirebaseFunctionsException catch (e) {
      throw FunctionsException(
        code: e.details?['code'] as String? ?? e.code,
        message: e.message ?? 'Failed to purchase frame',
      );
    }
  }

  Future<void> applyFrame(String cardId, String? frameId) async {
    try {
      await _functions.httpsCallable('applyFrame').call({
        'cardId': cardId,
        'frameId': frameId,
      });
    } on FirebaseFunctionsException catch (e) {
      throw FunctionsException(
        code: e.details?['code'] as String? ?? e.code,
        message: e.message ?? 'Failed to apply frame',
      );
    }
  }

  // --- Achievements ---

  Future<Map<String, dynamic>> checkAchievements() async {
    return callFunction('checkAchievements', {});
  }

  Future<Map<String, dynamic>> claimAchievementReward(
      String achievementId) async {
    return callFunction('claimAchievementReward', {
      'achievementId': achievementId,
    });
  }

  // --- Battle Pass ---

  Future<Map<String, dynamic>> claimBattlePassTier(int tierId) async {
    return callFunction('claimBattlePassTier', {'tierId': tierId});
  }

  Future<Map<String, dynamic>> purchaseBattlePass() async {
    return callFunction('purchaseBattlePass', {});
  }

  // --- Referrals ---

  Future<Map<String, dynamic>> applyReferral(String referralCode) async {
    return callFunction('applyReferral', {'referralCode': referralCode});
  }

  Future<Map<String, dynamic>> generateReferralCode() async {
    return callFunction('generateUserReferralCode', {});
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
