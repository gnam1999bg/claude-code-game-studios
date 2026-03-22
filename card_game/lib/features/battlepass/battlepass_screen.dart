import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../shared/models/battle_pass_model.dart';
import '../../shared/services/functions_service.dart';
import 'battlepass_provider.dart';

class BattlePassScreen extends ConsumerWidget {
  const BattlePassScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bpAsync = ref.watch(battlePassStreamProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Battle Pass')),
      body: bpAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Text(
            'Failed to load battle pass.\n$e',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        ),
        data: (bp) => Column(
          children: [
            _XpProgressHeader(bp: bp),
            if (!bp.isPremium) _UnlockPremiumBanner(ref: ref),
            Expanded(child: _TierTrack(bp: bp)),
          ],
        ),
      ),
    );
  }
}

class _XpProgressHeader extends StatelessWidget {
  final BattlePassModel bp;

  const _XpProgressHeader({required this.bp});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: bp.isPremium
              ? AppColors.secondary.withValues(alpha: 0.5)
              : AppColors.primary.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                bp.isPremium ? Icons.workspace_premium : Icons.card_giftcard,
                color: bp.isPremium ? AppColors.secondary : AppColors.primary,
              ),
              const SizedBox(width: 8),
              Text(
                'Tier ${bp.currentTier} / ${BattlePassModel.maxTier}',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              const Spacer(),
              if (bp.isPremium)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.secondary.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'PREMIUM',
                    style: TextStyle(
                      color: AppColors.secondary,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: bp.xpProgress,
              backgroundColor: AppColors.background,
              valueColor: AlwaysStoppedAnimation<Color>(
                bp.isPremium ? AppColors.secondary : AppColors.primary,
              ),
              minHeight: 10,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${bp.xpInCurrentTier} / ${bp.xpNeeded} XP',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _UnlockPremiumBanner extends StatefulWidget {
  final WidgetRef ref;

  const _UnlockPremiumBanner({required this.ref});

  @override
  State<_UnlockPremiumBanner> createState() => _UnlockPremiumBannerState();
}

class _UnlockPremiumBannerState extends State<_UnlockPremiumBanner> {
  bool _purchasing = false;

  Future<void> _purchase() async {
    if (_purchasing) return;
    setState(() => _purchasing = true);
    try {
      await widget.ref.read(functionsServiceProvider).purchaseBattlePass();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Premium unlocked!')),
        );
      }
    } on FunctionsException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } finally {
      if (mounted) setState(() => _purchasing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.secondary.withValues(alpha: 0.2),
            AppColors.accent.withValues(alpha: 0.2),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.workspace_premium,
              color: AppColors.secondary, size: 28),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Unlock Premium',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                Text(
                  'Get exclusive rewards every tier!',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: _purchasing ? null : _purchase,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.secondary,
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
            child: _purchasing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.diamond, size: 14),
                      SizedBox(width: 4),
                      Text('500'),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _TierTrack extends ConsumerWidget {
  final BattlePassModel bp;

  const _TierTrack({required this.bp});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView.builder(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.all(16),
      itemCount: bp.tiers.length,
      itemBuilder: (context, index) {
        final tier = bp.tiers[index];
        return _TierCard(
          tier: tier,
          isReached: bp.isTierReached(tier.level),
          isClaimed: bp.isTierClaimed(tier.level),
          isPremium: bp.isPremium,
        );
      },
    );
  }
}

class _TierCard extends ConsumerStatefulWidget {
  final BattlePassTier tier;
  final bool isReached;
  final bool isClaimed;
  final bool isPremium;

  const _TierCard({
    required this.tier,
    required this.isReached,
    required this.isClaimed,
    required this.isPremium,
  });

  @override
  ConsumerState<_TierCard> createState() => _TierCardState();
}

class _TierCardState extends ConsumerState<_TierCard> {
  bool _claiming = false;

  Future<void> _claim() async {
    if (_claiming) return;
    setState(() => _claiming = true);
    try {
      await ref
          .read(functionsServiceProvider)
          .claimBattlePassTier(widget.tier.level);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Tier ${widget.tier.level} claimed!')),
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

  @override
  Widget build(BuildContext context) {
    final canClaim = widget.isReached && !widget.isClaimed;

    return Container(
      width: 130,
      margin: const EdgeInsets.only(right: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: widget.isClaimed
              ? AppColors.success.withValues(alpha: 0.5)
              : widget.isReached
                  ? AppColors.primary.withValues(alpha: 0.5)
                  : AppColors.textSecondary.withValues(alpha: 0.2),
        ),
      ),
      padding: const EdgeInsets.all(10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Tier number
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: widget.isReached
                  ? AppColors.primary.withValues(alpha: 0.2)
                  : AppColors.background,
            ),
            alignment: Alignment.center,
            child: Text(
              '${widget.tier.level}',
              style: TextStyle(
                color: widget.isReached
                    ? AppColors.primary
                    : AppColors.textSecondary,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(height: 8),
          // Free reward
          const Text(
            'FREE',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 9,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          _RewardChip(reward: widget.tier.freeReward, color: AppColors.primary),
          const SizedBox(height: 8),
          // Premium reward
          Text(
            'PREMIUM',
            style: TextStyle(
              color: widget.isPremium
                  ? AppColors.secondary
                  : AppColors.textSecondary.withValues(alpha: 0.5),
              fontSize: 9,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Opacity(
            opacity: widget.isPremium ? 1.0 : 0.4,
            child: _RewardChip(
              reward: widget.tier.premiumReward,
              color: AppColors.secondary,
            ),
          ),
          const Spacer(),
          // Claim button or status
          if (widget.isClaimed)
            const Icon(Icons.check_circle, color: AppColors.success, size: 22)
          else if (canClaim)
            SizedBox(
              width: double.infinity,
              height: 28,
              child: ElevatedButton(
                onPressed: _claiming ? null : _claim,
                style: ElevatedButton.styleFrom(
                  padding: EdgeInsets.zero,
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
            )
          else
            const Icon(Icons.lock, color: AppColors.textSecondary, size: 18),
        ],
      ),
    );
  }
}

class _RewardChip extends StatelessWidget {
  final Map<String, dynamic> reward;
  final Color color;

  const _RewardChip({required this.reward, required this.color});

  @override
  Widget build(BuildContext context) {
    final parts = <Widget>[];
    if (reward.containsKey('coins')) {
      parts.add(Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.monetization_on, size: 10, color: AppColors.secondary),
          const SizedBox(width: 2),
          Text(
            '${reward['coins']}',
            style: TextStyle(color: color, fontSize: 10),
          ),
        ],
      ));
    }
    if (reward.containsKey('diamonds')) {
      parts.add(Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.diamond, size: 10, color: AppColors.accent),
          const SizedBox(width: 2),
          Text(
            '${reward['diamonds']}',
            style: TextStyle(color: color, fontSize: 10),
          ),
        ],
      ));
    }
    if (reward['freePack'] == true) {
      parts.add(Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.card_giftcard, size: 10, color: color),
          const SizedBox(width: 2),
          Text(
            'Pack',
            style: TextStyle(color: color, fontSize: 10),
          ),
        ],
      ));
    }
    return Wrap(spacing: 4, runSpacing: 2, children: parts);
  }
}
