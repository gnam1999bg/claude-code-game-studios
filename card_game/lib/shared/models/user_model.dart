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
  final int dailyExtraUpgradesBought;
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
    required this.dailyExtraUpgradesBought,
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
      dailyExtraUpgradesBought:
          data['dailyExtraUpgradesBought'] as int? ?? 0,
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
      'dailyExtraUpgradesBought': dailyExtraUpgradesBought,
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
      dailyExtraUpgradesBought: 0,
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
    int? dailyExtraUpgradesBought,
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
      dailyExtraUpgradesBought:
          dailyExtraUpgradesBought ?? this.dailyExtraUpgradesBought,
      role: role ?? this.role,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
