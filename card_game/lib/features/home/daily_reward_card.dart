import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import 'home_provider.dart';

class DailyRewardCard extends ConsumerWidget {
  const DailyRewardCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(homeProvider);
    final reward = state.todayReward;

    return Card(
      color: AppColors.surface,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.calendar_today,
                    color: AppColors.secondary, size: 20),
                const SizedBox(width: 8),
                const Text(
                  'Daily Reward',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Text(
                  'Day ${state.currentStreakDay} / 7',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _StreakDots(currentDay: state.currentStreakDay),
            const SizedBox(height: 16),
            _RewardPreview(reward: reward),
            const SizedBox(height: 16),
            if (state.claimSuccess)
              _ClaimSuccessBanner()
            else
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: state.canClaimDailyReward && !state.isClaiming
                      ? () => ref.read(homeProvider.notifier).claimDailyReward()
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: state.canClaimDailyReward
                        ? AppColors.primary
                        : AppColors.textSecondary.withValues(alpha: 0.3),
                    foregroundColor: Colors.black,
                  ),
                  child: state.isClaiming
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.black),
                        )
                      : Text(
                          state.canClaimDailyReward ? 'Claim' : 'Claimed Today',
                        ),
                ),
              ),
            if (state.error != null) ...[
              const SizedBox(height: 8),
              Text(
                state.error!,
                style: const TextStyle(color: AppColors.error, fontSize: 12),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StreakDots extends StatelessWidget {
  const _StreakDots({required this.currentDay});

  final int currentDay;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: List.generate(7, (index) {
        final day = index + 1;
        final isCompleted = day < currentDay;
        final isCurrent = day == currentDay;

        return Column(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isCompleted
                    ? AppColors.success
                    : isCurrent
                        ? AppColors.primary
                        : AppColors.textSecondary.withValues(alpha: 0.3),
                border: isCurrent
                    ? Border.all(color: AppColors.primary, width: 2)
                    : null,
              ),
              child: Center(
                child: isCompleted
                    ? const Icon(Icons.check, size: 14, color: Colors.white)
                    : Text(
                        '$day',
                        style: TextStyle(
                          color: isCurrent
                              ? Colors.white
                              : AppColors.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),
          ],
        );
      }),
    );
  }
}

class _RewardPreview extends StatelessWidget {
  const _RewardPreview({required this.reward});

  final DailyRewardInfo reward;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.monetization_on,
              color: AppColors.secondary, size: 18),
          const SizedBox(width: 4),
          Text(
            '${reward.coins}',
            style: const TextStyle(
              color: AppColors.secondary,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (reward.diamonds > 0) ...[
            const SizedBox(width: 16),
            const Icon(Icons.diamond, color: AppColors.accent, size: 18),
            const SizedBox(width: 4),
            Text(
              '${reward.diamonds}',
              style: const TextStyle(
                color: AppColors.accent,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
          if (reward.items.isNotEmpty) ...[
            const SizedBox(width: 16),
            const Icon(Icons.card_giftcard,
                color: AppColors.primary, size: 18),
            const SizedBox(width: 4),
            Text(
              reward.items.join(', '),
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 14,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ClaimSuccessBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.success.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.success.withValues(alpha: 0.4)),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.check_circle, color: AppColors.success, size: 20),
          SizedBox(width: 8),
          Text(
            'Reward Claimed!',
            style: TextStyle(
              color: AppColors.success,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
