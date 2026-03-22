import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/models/user_model.dart';
import '../../shared/providers/firebase_providers.dart';

/// Daily reward table matching spec Section 5.
class DailyRewardInfo {
  final int day;
  final int coins;
  final int diamonds;
  final List<String> items;

  const DailyRewardInfo({
    required this.day,
    required this.coins,
    this.diamonds = 0,
    this.items = const [],
  });

  static const rewards = [
    DailyRewardInfo(day: 1, coins: 100),
    DailyRewardInfo(day: 2, coins: 150),
    DailyRewardInfo(day: 3, coins: 200, items: ['Lucky Charm']),
    DailyRewardInfo(day: 4, coins: 300),
    DailyRewardInfo(day: 5, coins: 500),
    DailyRewardInfo(day: 6, coins: 500, items: ['Shield']),
    DailyRewardInfo(day: 7, coins: 1000, diamonds: 5),
  ];

  static DailyRewardInfo forDay(int streakDay) {
    final index = ((streakDay - 1) % 7).clamp(0, 6);
    return rewards[index];
  }
}

/// State for the home screen.
class HomeState {
  final UserModel? user;
  final bool canClaimDailyReward;
  final int currentStreakDay;
  final bool isClaiming;
  final bool claimSuccess;
  final String? error;

  const HomeState({
    this.user,
    this.canClaimDailyReward = false,
    this.currentStreakDay = 1,
    this.isClaiming = false,
    this.claimSuccess = false,
    this.error,
  });

  int get upgradesRemaining => 5 - (user?.dailyUpgradesUsed ?? 0);

  DailyRewardInfo get todayReward => DailyRewardInfo.forDay(currentStreakDay);

  HomeState copyWith({
    UserModel? user,
    bool? canClaimDailyReward,
    int? currentStreakDay,
    bool? isClaiming,
    bool? claimSuccess,
    String? error,
  }) {
    return HomeState(
      user: user ?? this.user,
      canClaimDailyReward: canClaimDailyReward ?? this.canClaimDailyReward,
      currentStreakDay: currentStreakDay ?? this.currentStreakDay,
      isClaiming: isClaiming ?? this.isClaiming,
      claimSuccess: claimSuccess ?? this.claimSuccess,
      error: error,
    );
  }
}

/// Streams the current user document from Firestore.
final userStreamProvider = StreamProvider<UserModel?>((ref) {
  final auth = ref.watch(authStateProvider);
  final firestore = ref.watch(firestoreProvider);

  final uid = auth.value?.uid;
  if (uid == null) return Stream.value(null);

  return firestore
      .collection('users')
      .doc(uid)
      .snapshots()
      .map((snap) => snap.exists ? UserModel.fromFirestore(snap) : null);
});

/// Home screen state notifier.
final homeProvider =
    StateNotifierProvider<HomeNotifier, HomeState>((ref) {
  final functions = ref.watch(firebaseFunctionsProvider);
  final notifier = HomeNotifier(functions);

  ref.listen(userStreamProvider, (_, next) {
    final user = next.value;
    notifier.updateUser(user);
  });

  return notifier;
});

class HomeNotifier extends StateNotifier<HomeState> {
  final FirebaseFunctions _functions;

  HomeNotifier(this._functions) : super(const HomeState());

  void updateUser(UserModel? user) {
    if (user == null) {
      state = const HomeState();
      return;
    }

    final now = DateTime.now().toUtc();
    final lastClaimed = user.dailyRewardLastClaimed?.toUtc();

    final bool canClaim;
    if (lastClaimed == null) {
      canClaim = true;
    } else {
      canClaim = now.year != lastClaimed.year ||
          now.month != lastClaimed.month ||
          now.day != lastClaimed.day;
    }

    // Next streak day: if can claim, it's streak + 1 (or 1 if reset).
    // If already claimed today, show the current streak day.
    final int streakDay;
    if (canClaim) {
      if (lastClaimed == null) {
        streakDay = 1;
      } else {
        final yesterday = DateTime.utc(now.year, now.month, now.day)
            .subtract(const Duration(days: 1));
        final lastClaimedDate = DateTime.utc(
            lastClaimed.year, lastClaimed.month, lastClaimed.day);
        final streakContinues = !lastClaimedDate.isBefore(yesterday);
        streakDay =
            streakContinues ? (user.dailyRewardStreak % 7) + 1 : 1;
      }
    } else {
      streakDay = user.dailyRewardStreak;
    }

    state = state.copyWith(
      user: user,
      canClaimDailyReward: canClaim,
      currentStreakDay: streakDay.clamp(1, 7),
      claimSuccess: false,
    );
  }

  Future<void> claimDailyReward() async {
    if (!state.canClaimDailyReward || state.isClaiming) return;

    state = state.copyWith(isClaiming: true, error: null, claimSuccess: false);

    try {
      await _functions.httpsCallable('claimDailyReward').call({});
      state = state.copyWith(
        isClaiming: false,
        claimSuccess: true,
        canClaimDailyReward: false,
      );
    } catch (e) {
      state = state.copyWith(
        isClaiming: false,
        error: e.toString(),
      );
    }
  }
}
