import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/models/achievement_model.dart';
import '../../shared/providers/firebase_providers.dart';
import '../../shared/services/functions_service.dart';

/// Stream of user's achievements, merged with static definitions.
final achievementsStreamProvider =
    StreamProvider<List<AchievementModel>>((ref) {
  final firestore = ref.watch(firestoreProvider);
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return Stream.value([]);

  return firestore
      .collection('users')
      .doc(user.uid)
      .collection('achievements')
      .snapshots()
      .map((snapshot) {
    final docsMap = <String, DocumentSnapshot<Map<String, dynamic>>>{};
    for (final doc in snapshot.docs) {
      docsMap[doc.id] = doc;
    }

    return achievementDefinitions.map((def) {
      final doc = docsMap[def.id];
      if (doc != null && doc.exists) {
        return AchievementModel.fromFirestore(doc, def);
      }
      // Not yet tracked on server
      return AchievementModel(
        id: def.id,
        name: def.name,
        description: def.description,
        category: def.category,
        target: def.target,
        progress: 0,
        completed: false,
        reward: def.reward,
      );
    }).toList();
  });
});

/// Selected category filter.
final achievementCategoryProvider = StateProvider<String?>((ref) => null);

/// Filtered achievements by category.
final filteredAchievementsProvider =
    Provider<AsyncValue<List<AchievementModel>>>((ref) {
  final category = ref.watch(achievementCategoryProvider);
  return ref.watch(achievementsStreamProvider).whenData((achievements) {
    if (category == null) return achievements;
    return achievements.where((a) => a.category == category).toList();
  });
});

/// Claim an achievement reward.
final claimAchievementProvider =
    FutureProvider.family<Map<String, dynamic>, String>(
        (ref, achievementId) async {
  // First refresh achievements progress
  await ref.read(functionsServiceProvider).checkAchievements();
  return ref
      .read(functionsServiceProvider)
      .claimAchievementReward(achievementId);
});
