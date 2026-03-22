import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/models/leaderboard_entry_model.dart';
import '../../shared/services/functions_service.dart';

enum LeaderboardBoard { totalPower, collection, legendaryCount, weeklyPower }

extension LeaderboardBoardX on LeaderboardBoard {
  String get id {
    switch (this) {
      case LeaderboardBoard.totalPower:
        return 'totalPower';
      case LeaderboardBoard.collection:
        return 'collection';
      case LeaderboardBoard.legendaryCount:
        return 'legendaryCount';
      case LeaderboardBoard.weeklyPower:
        return 'weeklyPower';
    }
  }

  String get label {
    switch (this) {
      case LeaderboardBoard.totalPower:
        return 'Total Power';
      case LeaderboardBoard.collection:
        return 'Collection';
      case LeaderboardBoard.legendaryCount:
        return 'Legendaries';
      case LeaderboardBoard.weeklyPower:
        return 'Weekly';
    }
  }
}

final selectedBoardProvider = StateProvider<LeaderboardBoard>((ref) {
  return LeaderboardBoard.totalPower;
});

final leaderboardDataProvider =
    FutureProvider.family<LeaderboardResult, LeaderboardBoard>((ref, board) async {
  final functions = ref.watch(functionsServiceProvider);
  return functions.getLeaderboard(board.id);
});
