import 'package:cloud_firestore/cloud_firestore.dart';

class CardModel {
  final String id;
  final String cardTemplateId;
  final String rarity;
  final double power;
  final double powerSeed;
  final String obtainedFrom;
  final DateTime obtainedAt;
  final bool isLocked;

  const CardModel({
    required this.id,
    required this.cardTemplateId,
    required this.rarity,
    required this.power,
    required this.powerSeed,
    required this.obtainedFrom,
    required this.obtainedAt,
    required this.isLocked,
  });

  factory CardModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return CardModel(
      id: doc.id,
      cardTemplateId: data['cardTemplateId'] as String? ?? '',
      rarity: data['rarity'] as String? ?? 'common',
      power: (data['power'] as num?)?.toDouble() ?? 0.0,
      powerSeed: (data['powerSeed'] as num?)?.toDouble() ?? 1.0,
      obtainedFrom: data['obtainedFrom'] as String? ?? '',
      obtainedAt:
          (data['obtainedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isLocked: data['isLocked'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'cardTemplateId': cardTemplateId,
      'rarity': rarity,
      'power': power,
      'powerSeed': powerSeed,
      'obtainedFrom': obtainedFrom,
      'obtainedAt': Timestamp.fromDate(obtainedAt),
      'isLocked': isLocked,
    };
  }

  CardModel copyWith({
    String? id,
    String? cardTemplateId,
    String? rarity,
    double? power,
    double? powerSeed,
    String? obtainedFrom,
    DateTime? obtainedAt,
    bool? isLocked,
  }) {
    return CardModel(
      id: id ?? this.id,
      cardTemplateId: cardTemplateId ?? this.cardTemplateId,
      rarity: rarity ?? this.rarity,
      power: power ?? this.power,
      powerSeed: powerSeed ?? this.powerSeed,
      obtainedFrom: obtainedFrom ?? this.obtainedFrom,
      obtainedAt: obtainedAt ?? this.obtainedAt,
      isLocked: isLocked ?? this.isLocked,
    );
  }
}
