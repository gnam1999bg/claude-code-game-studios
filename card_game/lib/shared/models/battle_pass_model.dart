class BattlePassTier {
  final int level;
  final Map<String, dynamic> freeReward;
  final Map<String, dynamic> premiumReward;

  const BattlePassTier({
    required this.level,
    required this.freeReward,
    required this.premiumReward,
  });
}

class BattlePassModel {
  final int xp;
  final int currentTier;
  final bool isPremium;
  final List<int> tiersClaimed;
  final List<BattlePassTier> tiers;

  const BattlePassModel({
    required this.xp,
    required this.currentTier,
    required this.isPremium,
    required this.tiersClaimed,
    required this.tiers,
  });

  static const int xpPerLevel = 100;
  static const int maxTier = 30;

  double get xpProgress {
    final xpInCurrentTier = xp - ((currentTier - 1) * xpPerLevel);
    return (xpInCurrentTier / xpPerLevel).clamp(0.0, 1.0);
  }

  int get xpInCurrentTier => xp - ((currentTier - 1) * xpPerLevel);
  int get xpNeeded => xpPerLevel;

  bool isTierClaimed(int level) => tiersClaimed.contains(level);
  bool isTierReached(int level) => currentTier >= level;

  factory BattlePassModel.fromUserData(Map<String, dynamic> data) {
    final xp = data['battlePassXp'] as int? ?? 0;
    final tier = (xp ~/ xpPerLevel + 1).clamp(1, maxTier);
    final premium = data['battlePassPremium'] as bool? ?? false;
    final claimed = (data['battlePassTiersClaimed'] as List<dynamic>?)
            ?.map((e) => e as int)
            .toList() ??
        [];

    return BattlePassModel(
      xp: xp,
      currentTier: tier,
      isPremium: premium,
      tiersClaimed: claimed,
      tiers: _buildTiers(),
    );
  }

  static List<BattlePassTier> _buildTiers() {
    return List.generate(maxTier, (i) {
      final level = i + 1;
      final freeReward = <String, dynamic>{
        'coins': 50 + level * 10,
      };
      if (level % 5 == 0) {
        freeReward['freePack'] = true;
      }

      final premiumReward = <String, dynamic>{
        'diamonds': 5 + (level ~/ 3),
        'coins': 100 + level * 15,
      };
      if (level % 5 == 0) {
        premiumReward['diamonds'] = (premiumReward['diamonds'] as int) + 20;
      }
      if (level == maxTier) {
        premiumReward['diamonds'] = (premiumReward['diamonds'] as int) + 50;
      }

      return BattlePassTier(
        level: level,
        freeReward: freeReward,
        premiumReward: premiumReward,
      );
    });
  }
}
