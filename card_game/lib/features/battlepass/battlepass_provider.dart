import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/models/battle_pass_model.dart';
import '../../shared/providers/firebase_providers.dart';
import '../../shared/services/functions_service.dart';

/// Stream of the current user's battle pass data.
final battlePassStreamProvider = StreamProvider<BattlePassModel>((ref) {
  final firestore = ref.watch(firestoreProvider);
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) {
    return Stream.value(BattlePassModel(
      xp: 0,
      currentTier: 1,
      isPremium: false,
      tiersClaimed: [],
      tiers: const [],
    ));
  }

  return firestore.collection('users').doc(user.uid).snapshots().map((snap) {
    if (!snap.exists) {
      return BattlePassModel(
        xp: 0,
        currentTier: 1,
        isPremium: false,
        tiersClaimed: [],
        tiers: const [],
      );
    }
    return BattlePassModel.fromUserData(snap.data()!);
  });
});

/// Claim a battle pass tier reward.
final claimBattlePassTierProvider =
    FutureProvider.family<Map<String, dynamic>, int>((ref, tierId) async {
  return ref.read(functionsServiceProvider).claimBattlePassTier(tierId);
});

/// Purchase premium battle pass.
final purchaseBattlePassProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  return ref.read(functionsServiceProvider).purchaseBattlePass();
});
