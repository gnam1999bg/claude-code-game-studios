import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../shared/models/achievement_model.dart';
import '../../shared/services/functions_service.dart';
import 'achievements_provider.dart';

class AchievementsScreen extends ConsumerWidget {
  const AchievementsScreen({super.key});

  static const _categories = [
    (null, 'All'),
    ('collection', 'Collection'),
    ('battle', 'Battle'),
    ('social', 'Social'),
    ('economy', 'Economy'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedCategory = ref.watch(achievementCategoryProvider);
    final achievementsAsync = ref.watch(filteredAchievementsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Achievements')),
      body: Column(
        children: [
          // Category tabs
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              children: _categories.map((cat) {
                final isSelected = selectedCategory == cat.$1;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    selected: isSelected,
                    label: Text(cat.$2),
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
                      ref.read(achievementCategoryProvider.notifier).state =
                          cat.$1;
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          // Achievement grid
          Expanded(
            child: achievementsAsync.when(
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(
                child: Text(
                  'Failed to load achievements.\n$e',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ),
              data: (achievements) => achievements.isEmpty
                  ? const Center(
                      child: Text(
                        'No achievements in this category.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.all(12),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        childAspectRatio: 0.85,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                      ),
                      itemCount: achievements.length,
                      itemBuilder: (context, index) =>
                          _AchievementCard(achievement: achievements[index]),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AchievementCard extends ConsumerStatefulWidget {
  final AchievementModel achievement;

  const _AchievementCard({required this.achievement});

  @override
  ConsumerState<_AchievementCard> createState() => _AchievementCardState();
}

class _AchievementCardState extends ConsumerState<_AchievementCard> {
  bool _claiming = false;

  Future<void> _claim() async {
    if (_claiming) return;
    setState(() => _claiming = true);
    try {
      await ref
          .read(functionsServiceProvider)
          .claimAchievementReward(widget.achievement.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Reward claimed!')),
        );
      }
    } on FunctionsException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } finally {
      if (mounted) setState(() => _claiming = false);
    }
  }

  IconData _categoryIcon(String category) {
    switch (category) {
      case 'collection':
        return Icons.collections;
      case 'battle':
        return Icons.sports_mma;
      case 'social':
        return Icons.people;
      case 'economy':
        return Icons.monetization_on;
      default:
        return Icons.star;
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.achievement;
    final canClaim = a.completed && !a.isClaimed;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: a.isClaimed
              ? AppColors.success.withValues(alpha: 0.5)
              : a.completed
                  ? AppColors.secondary.withValues(alpha: 0.5)
                  : AppColors.textSecondary.withValues(alpha: 0.2),
        ),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _categoryIcon(a.category),
                size: 20,
                color: a.completed ? AppColors.secondary : AppColors.textSecondary,
              ),
              const Spacer(),
              if (a.isClaimed)
                const Icon(Icons.check_circle, size: 20, color: AppColors.success),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            a.name,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            a.description,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: a.progressPercent,
              backgroundColor: AppColors.background,
              valueColor: AlwaysStoppedAnimation<Color>(
                a.completed ? AppColors.success : AppColors.primary,
              ),
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${a.progress} / ${a.target}',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
            ),
          ),
          const Spacer(),
          // Reward info + claim button
          Row(
            children: [
              Expanded(
                child: _RewardLabel(reward: a.reward),
              ),
              if (canClaim)
                SizedBox(
                  height: 28,
                  child: ElevatedButton(
                    onPressed: _claiming ? null : _claim,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      textStyle: const TextStyle(fontSize: 11),
                    ),
                    child: _claiming
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Claim'),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RewardLabel extends StatelessWidget {
  final Map<String, int> reward;

  const _RewardLabel({required this.reward});

  @override
  Widget build(BuildContext context) {
    final parts = <Widget>[];
    if (reward.containsKey('coins')) {
      parts.add(Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.monetization_on, size: 12, color: AppColors.secondary),
          const SizedBox(width: 2),
          Text(
            '${reward['coins']}',
            style: const TextStyle(color: AppColors.secondary, fontSize: 11),
          ),
        ],
      ));
    }
    if (reward.containsKey('diamonds')) {
      parts.add(Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.diamond, size: 12, color: AppColors.accent),
          const SizedBox(width: 2),
          Text(
            '${reward['diamonds']}',
            style: const TextStyle(color: AppColors.accent, fontSize: 11),
          ),
        ],
      ));
    }
    return Wrap(spacing: 8, children: parts);
  }
}
