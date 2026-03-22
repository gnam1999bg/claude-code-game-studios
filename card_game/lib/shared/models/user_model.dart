import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String id;
  final String displayName;
  final String authProvider;
  final int coins;
  final int diamonds;
  final int dailyUpgradesUsed;
  final DateTime? dailyUpgradesResetAt;
  final DateTime? dailyRewardLastClaimed;
  final int dailyRewardStreak;
  final Map<String, int> pityCounter;
  final int packPityCounter;
  final int dailyExtraUpgradesBought;
  final Map<String, bool> notificationSettings;
  final int rankPoints;
  final int battleWins;
  final int battleLosses;
  final String? guildId;
  final String role;
  final DateTime createdAt;
  final DateTime updatedAt;

  const UserModel({
    required this.id,
    required this.displayName,
    required this.authProvider,
    required this.coins,
    required this.diamonds,
    required this.dailyUpgradesUsed,
    this.dailyUpgradesResetAt,
    this.dailyRewardLastClaimed,
    required this.dailyRewardStreak,
    required this.pityCounter,
    required this.packPityCounter,
    required this.dailyExtraUpgradesBought,
    required this.notificationSettings,
    required this.rankPoints,
    required this.battleWins,
    required this.battleLosses,
    this.guildId,
    this.role = 'player',
    required this.createdAt,
    required this.updatedAt,
  });

  factory UserModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return UserModel(
      id: doc.id,
      displayName: data['displayName'] as String? ?? '',
      authProvider: data['authProvider'] as String? ?? '',
      coins: data['coins'] as int? ?? 0,
      diamonds: data['diamonds'] as int? ?? 0,
      dailyUpgradesUsed: data['dailyUpgradesUsed'] as int? ?? 0,
      dailyUpgradesResetAt:
          (data['dailyUpgradesResetAt'] as Timestamp?)?.toDate(),
      dailyRewardLastClaimed:
          (data['dailyRewardLastClaimed'] as Timestamp?)?.toDate(),
      dailyRewardStreak: data['dailyRewardStreak'] as int? ?? 0,
      pityCounter: Map<String, int>.from(
        (data['pityCounter'] as Map<String, dynamic>?) ??
            {'vip': 0, 'diamond': 0, 'legendary': 0},
      ),
      packPityCounter: data['packPityCounter'] as int? ?? 0,
      dailyExtraUpgradesBought:
          data['dailyExtraUpgradesBought'] as int? ?? 0,
      notificationSettings: Map<String, bool>.from(
        (data['notificationSettings'] as Map<String, dynamic>?) ??
            {
              'cardSold': true,
              'tradeOffer': true,
              'eventStart': true,
              'weeklyLeaderboard': true,
              'dailyReminder': true,
            },
      ),
      rankPoints: data['rankPoints'] as int? ?? 0,
      battleWins: data['battleWins'] as int? ?? 0,
      battleLosses: data['battleLosses'] as int? ?? 0,
      guildId: data['guildId'] as String?,
      role: data['role'] as String? ?? 'player',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'displayName': displayName,
      'authProvider': authProvider,
      'coins': coins,
      'diamonds': diamonds,
      'dailyUpgradesUsed': dailyUpgradesUsed,
      'dailyUpgradesResetAt': dailyUpgradesResetAt != null
          ? Timestamp.fromDate(dailyUpgradesResetAt!)
          : null,
      'dailyRewardLastClaimed': dailyRewardLastClaimed != null
          ? Timestamp.fromDate(dailyRewardLastClaimed!)
          : null,
      'dailyRewardStreak': dailyRewardStreak,
      'pityCounter': pityCounter,
      'packPityCounter': packPityCounter,
      'dailyExtraUpgradesBought': dailyExtraUpgradesBought,
      'notificationSettings': notificationSettings,
      'rankPoints': rankPoints,
      'battleWins': battleWins,
      'battleLosses': battleLosses,
      if (guildId != null) 'guildId': guildId,
      'role': role,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  static UserModel defaultUser({
    required String id,
    required String name,
    required String provider,
  }) {
    final now = DateTime.now();
    return UserModel(
      id: id,
      displayName: name,
      authProvider: provider,
      coins: 500,
      diamonds: 10,
      dailyUpgradesUsed: 0,
      dailyUpgradesResetAt: null,
      dailyRewardLastClaimed: null,
      dailyRewardStreak: 0,
      pityCounter: const {'vip': 0, 'diamond': 0, 'legendary': 0},
      packPityCounter: 0,
      dailyExtraUpgradesBought: 0,
      notificationSettings: const {
        'cardSold': true,
        'tradeOffer': true,
        'eventStart': true,
        'weeklyLeaderboard': true,
        'dailyReminder': true,
      },
      rankPoints: 0,
      battleWins: 0,
      battleLosses: 0,
      createdAt: now,
      updatedAt: now,
    );
  }

  UserModel copyWith({
    String? id,
    String? displayName,
    String? authProvider,
    int? coins,
    int? diamonds,
    int? dailyUpgradesUsed,
    DateTime? dailyUpgradesResetAt,
    DateTime? dailyRewardLastClaimed,
    int? dailyRewardStreak,
    Map<String, int>? pityCounter,
    int? packPityCounter,
    int? dailyExtraUpgradesBought,
    Map<String, bool>? notificationSettings,
    int? rankPoints,
    int? battleWins,
    int? battleLosses,
    String? guildId,
    String? role,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      authProvider: authProvider ?? this.authProvider,
      coins: coins ?? this.coins,
      diamonds: diamonds ?? this.diamonds,
      dailyUpgradesUsed: dailyUpgradesUsed ?? this.dailyUpgradesUsed,
      dailyUpgradesResetAt: dailyUpgradesResetAt ?? this.dailyUpgradesResetAt,
      dailyRewardLastClaimed:
          dailyRewardLastClaimed ?? this.dailyRewardLastClaimed,
      dailyRewardStreak: dailyRewardStreak ?? this.dailyRewardStreak,
      pityCounter: pityCounter ?? this.pityCounter,
      packPityCounter: packPityCounter ?? this.packPityCounter,
      dailyExtraUpgradesBought:
          dailyExtraUpgradesBought ?? this.dailyExtraUpgradesBought,
      notificationSettings:
          notificationSettings ?? this.notificationSettings,
      rankPoints: rankPoints ?? this.rankPoints,
      battleWins: battleWins ?? this.battleWins,
      battleLosses: battleLosses ?? this.battleLosses,
      guildId: guildId ?? this.guildId,
      role: role ?? this.role,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
