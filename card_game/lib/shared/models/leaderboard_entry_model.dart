import 'package:cloud_firestore/cloud_firestore.dart';

class LeaderboardEntryModel {
  final String userId;
  final String displayName;
  final int score;
  final int rank;
  final DateTime updatedAt;

  const LeaderboardEntryModel({
    required this.userId,
    required this.displayName,
    required this.score,
    required this.rank,
    required this.updatedAt,
  });

  factory LeaderboardEntryModel.fromMap(Map<String, dynamic> data, {int rank = 0}) {
    return LeaderboardEntryModel(
      userId: data['userId'] as String? ?? '',
      displayName: data['displayName'] as String? ?? '',
      score: data['score'] as int? ?? 0,
      rank: data['rank'] as int? ?? rank,
      updatedAt: data['updatedAt'] is Timestamp
          ? (data['updatedAt'] as Timestamp).toDate()
          : DateTime.fromMillisecondsSinceEpoch(data['updatedAt'] as int? ?? 0),
    );
  }
}

class LeaderboardResult {
  final List<LeaderboardEntryModel> entries;
  final int myRank;
  final int myScore;

  const LeaderboardResult({
    required this.entries,
    required this.myRank,
    required this.myScore,
  });

  factory LeaderboardResult.fromMap(Map<String, dynamic> data) {
    final rawEntries = data['entries'] as List<dynamic>? ?? [];
    return LeaderboardResult(
      entries: rawEntries
          .map((e) => LeaderboardEntryModel.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList(),
      myRank: data['myRank'] as int? ?? 0,
      myScore: data['myScore'] as int? ?? 0,
    );
  }
}
