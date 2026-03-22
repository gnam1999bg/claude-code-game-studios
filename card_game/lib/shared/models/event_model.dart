import 'package:cloud_firestore/cloud_firestore.dart';

class EventModel {
  final String id;
  final String name;
  final String description;
  final String type;
  final DateTime startAt;
  final DateTime endAt;
  final Map<String, dynamic> config;
  final List<EventReward> rewards;
  final bool isActive;
  final String? bannerImageUrl;

  const EventModel({
    required this.id,
    required this.name,
    required this.description,
    required this.type,
    required this.startAt,
    required this.endAt,
    required this.config,
    required this.rewards,
    required this.isActive,
    this.bannerImageUrl,
  });

  factory EventModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    final rawRewards = data['rewards'] as List<dynamic>? ?? [];
    return EventModel(
      id: doc.id,
      name: data['name'] as String? ?? '',
      description: data['description'] as String? ?? '',
      type: data['type'] as String? ?? '',
      startAt: (data['startAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      endAt: (data['endAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      config: Map<String, dynamic>.from(data['config'] as Map? ?? {}),
      rewards: rawRewards
          .map((e) => EventReward.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList(),
      isActive: data['isActive'] as bool? ?? false,
      bannerImageUrl: data['bannerImageUrl'] as String?,
    );
  }
}

class EventReward {
  final int threshold;
  final int? coins;
  final int? diamonds;
  final String? cardTemplateId;
  final String? description;

  const EventReward({
    required this.threshold,
    this.coins,
    this.diamonds,
    this.cardTemplateId,
    this.description,
  });

  factory EventReward.fromMap(Map<String, dynamic> data) {
    final reward = data['reward'] as Map<String, dynamic>? ?? data;
    return EventReward(
      threshold: data['threshold'] as int? ?? 0,
      coins: reward['coins'] as int?,
      diamonds: reward['diamonds'] as int?,
      cardTemplateId: reward['cardTemplateId'] as String?,
      description: reward['description'] as String?,
    );
  }
}

class EventParticipantModel {
  final String userId;
  final int progress;
  final List<int> rewardsClaimed;
  final DateTime joinedAt;
  final DateTime updatedAt;

  const EventParticipantModel({
    required this.userId,
    required this.progress,
    required this.rewardsClaimed,
    required this.joinedAt,
    required this.updatedAt,
  });

  factory EventParticipantModel.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return EventParticipantModel(
      userId: doc.id,
      progress: data['progress'] as int? ?? 0,
      rewardsClaimed: (data['rewardsClaimed'] as List<dynamic>?)
              ?.map((e) => e as int)
              .toList() ??
          [],
      joinedAt:
          (data['joinedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt:
          (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
