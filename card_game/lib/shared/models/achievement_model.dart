import 'package:cloud_firestore/cloud_firestore.dart';

class AchievementModel {
  final String id;
  final String name;
  final String description;
  final String category;
  final int target;
  final int progress;
  final bool completed;
  final DateTime? claimedAt;
  final Map<String, int> reward;

  const AchievementModel({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.target,
    required this.progress,
    required this.completed,
    this.claimedAt,
    required this.reward,
  });

  bool get isClaimed => claimedAt != null;

  double get progressPercent =>
      target > 0 ? (progress / target).clamp(0.0, 1.0) : 0.0;

  factory AchievementModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
    AchievementDefinition def,
  ) {
    final data = doc.data()!;
    return AchievementModel(
      id: doc.id,
      name: def.name,
      description: def.description,
      category: def.category,
      target: def.target,
      progress: data['progress'] as int? ?? 0,
      completed: data['completed'] as bool? ?? false,
      claimedAt: (data['claimedAt'] as Timestamp?)?.toDate(),
      reward: def.reward,
    );
  }
}

class AchievementDefinition {
  final String id;
  final String name;
  final String description;
  final String category;
  final int target;
  final Map<String, int> reward;

  const AchievementDefinition({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.target,
    required this.reward,
  });
}

const List<AchievementDefinition> achievementDefinitions = [
  AchievementDefinition(id: 'packs_10', name: 'Pack Opener', description: 'Open 10 packs', category: 'collection', target: 10, reward: {'coins': 200}),
  AchievementDefinition(id: 'packs_100', name: 'Pack Master', description: 'Open 100 packs', category: 'collection', target: 100, reward: {'coins': 1000, 'diamonds': 20}),
  AchievementDefinition(id: 'legendary_1', name: 'First Legend', description: 'Own 1 legendary card', category: 'collection', target: 1, reward: {'coins': 500}),
  AchievementDefinition(id: 'legendary_5', name: 'Legend Collector', description: 'Own 5 legendary cards', category: 'collection', target: 5, reward: {'diamonds': 50}),
  AchievementDefinition(id: 'battle_10', name: 'Fighter', description: 'Win 10 battles', category: 'battle', target: 10, reward: {'coins': 300}),
  AchievementDefinition(id: 'battle_100', name: 'Champion', description: 'Win 100 battles', category: 'battle', target: 100, reward: {'diamonds': 100}),
  AchievementDefinition(id: 'upgrade_10', name: 'Upgrader', description: '10 successful upgrades', category: 'economy', target: 10, reward: {'coins': 500}),
  AchievementDefinition(id: 'collection_50', name: 'Collector', description: 'Own 50 cards', category: 'collection', target: 50, reward: {'diamonds': 20}),
  AchievementDefinition(id: 'market_sell_5', name: 'Merchant', description: 'Sell 5 cards on market', category: 'economy', target: 5, reward: {'coins': 300}),
  AchievementDefinition(id: 'streak_7', name: 'Dedicated', description: '7-day login streak', category: 'social', target: 7, reward: {'diamonds': 10}),
  AchievementDefinition(id: 'fusion_5', name: 'Alchemist', description: 'Fuse 5 times', category: 'economy', target: 5, reward: {'coins': 500}),
  AchievementDefinition(id: 'guild_join', name: 'Team Player', description: 'Join a guild', category: 'social', target: 1, reward: {'coins': 200}),
  AchievementDefinition(id: 'trade_5', name: 'Trader', description: 'Complete 5 trades', category: 'social', target: 5, reward: {'coins': 500}),
  AchievementDefinition(id: 'power_5000', name: 'Powerhouse', description: 'Reach 5000 total power', category: 'battle', target: 5000, reward: {'diamonds': 30}),
];
