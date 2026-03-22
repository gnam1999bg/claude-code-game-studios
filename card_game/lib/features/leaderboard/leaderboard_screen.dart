import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../shared/models/leaderboard_entry_model.dart';
import 'leaderboard_provider.dart';

class LeaderboardScreen extends ConsumerStatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  ConsumerState<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends ConsumerState<LeaderboardScreen> {
  Timer? _weeklyTimer;
  Duration _timeToReset = Duration.zero;

  @override
  void initState() {
    super.initState();
    _updateWeeklyCountdown();
    _weeklyTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _updateWeeklyCountdown();
    });
  }

  @override
  void dispose() {
    _weeklyTimer?.cancel();
    super.dispose();
  }

  void _updateWeeklyCountdown() {
    final now = DateTime.now().toUtc();
    final daysUntilMonday = (DateTime.monday - now.weekday + 7) % 7;
    final nextMonday = DateTime.utc(
      now.year,
      now.month,
      now.day + (daysUntilMonday == 0 ? 7 : daysUntilMonday),
    );
    setState(() {
      _timeToReset = nextMonday.difference(now);
    });
  }

  String _formatDuration(Duration d) {
    final days = d.inDays;
    final hours = d.inHours % 24;
    final minutes = d.inMinutes % 60;
    final seconds = d.inSeconds % 60;
    if (days > 0) return '${days}d ${hours}h ${minutes}m';
    if (hours > 0) return '${hours}h ${minutes}m ${seconds}s';
    return '${minutes}m ${seconds}s';
  }

  @override
  Widget build(BuildContext context) {
    final selectedBoard = ref.watch(selectedBoardProvider);
    final leaderboardAsync = ref.watch(leaderboardDataProvider(selectedBoard));

    return Scaffold(
      appBar: AppBar(title: const Text('Leaderboard')),
      body: Column(
        children: [
          // Tab bar
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              children: LeaderboardBoard.values.map((board) {
                final isSelected = selectedBoard == board;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    selected: isSelected,
                    label: Text(board.label),
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.black : AppColors.primary,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                    backgroundColor: AppColors.surface,
                    selectedColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    showCheckmark: false,
                    onSelected: (_) {
                      ref.read(selectedBoardProvider.notifier).state = board;
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          // Weekly countdown
          if (selectedBoard == LeaderboardBoard.weeklyPower)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.secondary.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.timer, color: AppColors.secondary, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'Resets in ${_formatDuration(_timeToReset)}',
                    style: const TextStyle(
                      color: AppColors.secondary,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const Spacer(),
                  const _WeeklyRewardsTip(),
                ],
              ),
            ),
          // Content
          Expanded(
            child: leaderboardAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    'Failed to load leaderboard.\n$e',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                ),
              ),
              data: (result) => RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(leaderboardDataProvider(selectedBoard));
                },
                child: result.entries.isEmpty
                    ? ListView(
                        children: const [
                          SizedBox(height: 100),
                          Center(
                            child: Text(
                              'No entries yet. Start playing!',
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                          ),
                        ],
                      )
                    : _LeaderboardList(result: result),
              ),
            ),
          ),
          // My Rank footer
          leaderboardAsync.whenOrNull(
                data: (result) => _MyRankFooter(
                  rank: result.myRank,
                  score: result.myScore,
                ),
              ) ??
              const SizedBox.shrink(),
        ],
      ),
    );
  }
}

class _WeeklyRewardsTip extends StatelessWidget {
  const _WeeklyRewardsTip();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        showModalBottomSheet(
          context: context,
          backgroundColor: AppColors.surface,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
          ),
          builder: (_) => Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Weekly Rewards',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                _rewardRow('#1', '100 diamonds + exclusive border'),
                _rewardRow('#2 - #10', '50 diamonds'),
                _rewardRow('#11 - #50', '20 diamonds'),
                _rewardRow('#51 - #100', '5 diamonds'),
                const SizedBox(height: 16),
              ],
            ),
          ),
        );
      },
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.emoji_events, color: AppColors.secondary, size: 16),
          SizedBox(width: 4),
          Text(
            'Rewards',
            style: TextStyle(
              color: AppColors.secondary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  static Widget _rewardRow(String rank, String reward) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            child: Text(
              rank,
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              reward,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _LeaderboardList extends StatelessWidget {
  final LeaderboardResult result;

  const _LeaderboardList({required this.result});

  @override
  Widget build(BuildContext context) {
    final entries = result.entries;
    final top3 = entries.take(3).toList();
    final rest = entries.skip(3).toList();

    return ListView(
      padding: const EdgeInsets.only(bottom: 8),
      children: [
        if (top3.isNotEmpty) _PodiumSection(top3: top3),
        ...rest.map((entry) => _RankedEntryTile(entry: entry)),
      ],
    );
  }
}

class _PodiumSection extends StatelessWidget {
  final List<LeaderboardEntryModel> top3;

  const _PodiumSection({required this.top3});

  static const _gold = Color(0xFFFFD54F);
  static const _silver = Color(0xFFB0BEC5);
  static const _bronze = Color(0xFFCD7F32);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (top3.length > 1)
            _PodiumCard(entry: top3[1], color: _silver, height: 100, icon: Icons.workspace_premium),
          if (top3.length > 1) const SizedBox(width: 8),
          if (top3.isNotEmpty)
            _PodiumCard(entry: top3[0], color: _gold, height: 130, icon: Icons.emoji_events),
          if (top3.length > 2) const SizedBox(width: 8),
          if (top3.length > 2)
            _PodiumCard(entry: top3[2], color: _bronze, height: 80, icon: Icons.military_tech),
        ],
      ),
    );
  }
}

class _PodiumCard extends StatelessWidget {
  final LeaderboardEntryModel entry;
  final Color color;
  final double height;
  final IconData icon;

  const _PodiumCard({
    required this.entry,
    required this.color,
    required this.height,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 100,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 4),
          CircleAvatar(
            radius: 24,
            backgroundColor: color.withValues(alpha: 0.3),
            child: Text(
              entry.displayName.isNotEmpty ? entry.displayName[0].toUpperCase() : '?',
              style: TextStyle(
                color: color,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            entry.displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
          Text(
            '${entry.score}',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 4),
          Container(
            height: height,
            width: 80,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
              border: Border.all(color: color.withValues(alpha: 0.4)),
            ),
            alignment: Alignment.center,
            child: Text(
              '#${entry.rank}',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 22,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RankedEntryTile extends StatelessWidget {
  final LeaderboardEntryModel entry;

  const _RankedEntryTile({required this.entry});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 36,
            child: Text(
              '#${entry.rank}',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
          CircleAvatar(
            radius: 16,
            backgroundColor: AppColors.primary.withValues(alpha: 0.2),
            child: Text(
              entry.displayName.isNotEmpty ? entry.displayName[0].toUpperCase() : '?',
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              entry.displayName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Text(
            '${entry.score}',
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }
}

class _MyRankFooter extends StatelessWidget {
  final int rank;
  final int score;

  const _MyRankFooter({required this.rank, required this.score});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.primary, width: 1)),
      ),
      child: Row(
        children: [
          const Icon(Icons.person, color: AppColors.primary, size: 20),
          const SizedBox(width: 8),
          const Text(
            'My Rank',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const Spacer(),
          if (rank > 0)
            Text(
              '#$rank',
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            )
          else
            const Text(
              'Unranked',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          const SizedBox(width: 16),
          Text(
            '$score',
            style: const TextStyle(
              color: AppColors.secondary,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }
}
