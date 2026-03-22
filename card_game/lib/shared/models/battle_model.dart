import 'package:cloud_firestore/cloud_firestore.dart';

class BattleRound {
  final int round;
  final String p1CardId;
  final String p2CardId;
  final double p1EffectivePower;
  final double p2EffectivePower;
  final String winner; // "player1" | "player2" | "draw"

  const BattleRound({
    required this.round,
    required this.p1CardId,
    required this.p2CardId,
    required this.p1EffectivePower,
    required this.p2EffectivePower,
    required this.winner,
  });

  factory BattleRound.fromMap(Map<String, dynamic> data) {
    return BattleRound(
      round: data['round'] as int? ?? 0,
      p1CardId: (data['p1Card'] as Map<String, dynamic>?)?['cardId'] as String? ?? '',
      p2CardId: (data['p2Card'] as Map<String, dynamic>?)?['cardId'] as String? ?? '',
      p1EffectivePower: (data['p1EffectivePower'] as num?)?.toDouble() ?? 0.0,
      p2EffectivePower: (data['p2EffectivePower'] as num?)?.toDouble() ?? 0.0,
      winner: data['winner'] as String? ?? 'draw',
    );
  }
}

class BattleRewards {
  final int coins;
  final int rankPoints;

  const BattleRewards({required this.coins, required this.rankPoints});

  factory BattleRewards.fromMap(Map<String, dynamic> data) {
    return BattleRewards(
      coins: data['coins'] as int? ?? 0,
      rankPoints: data['rankPoints'] as int? ?? 0,
    );
  }
}

class BattleModel {
  final String id;
  final String player1Id;
  final String player2Id;
  final List<String> player1Deck;
  final List<String> player2Deck;
  final List<BattleRound> rounds;
  final String? winnerId;
  final String status; // "matching" | "in_progress" | "completed"
  final Map<String, BattleRewards> rewards;
  final DateTime createdAt;

  const BattleModel({
    required this.id,
    required this.player1Id,
    required this.player2Id,
    required this.player1Deck,
    required this.player2Deck,
    required this.rounds,
    this.winnerId,
    required this.status,
    required this.rewards,
    required this.createdAt,
  });

  factory BattleModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    final rawRounds = data['rounds'] as List<dynamic>? ?? [];
    final rawRewards = data['rewards'] as Map<String, dynamic>? ?? {};

    return BattleModel(
      id: doc.id,
      player1Id: data['player1Id'] as String? ?? '',
      player2Id: data['player2Id'] as String? ?? '',
      player1Deck: (data['player1Deck'] as List<dynamic>?)
              ?.map((c) => (c as Map<String, dynamic>)['cardId'] as String? ?? '')
              .toList() ??
          [],
      player2Deck: (data['player2Deck'] as List<dynamic>?)
              ?.map((c) => (c as Map<String, dynamic>)['cardId'] as String? ?? '')
              .toList() ??
          [],
      rounds: rawRounds
          .map((r) => BattleRound.fromMap(Map<String, dynamic>.from(r as Map)))
          .toList(),
      winnerId: data['winnerId'] as String?,
      status: data['status'] as String? ?? 'matching',
      rewards: rawRewards.map((key, value) => MapEntry(
            key,
            BattleRewards.fromMap(Map<String, dynamic>.from(value as Map)),
          )),
      createdAt:
          (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
