import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../shared/models/card_model.dart';
import '../../../shared/models/user_model.dart';
import '../../../shared/providers/firebase_providers.dart';
import '../../../shared/providers/user_provider.dart';
import '../upgrade_provider.dart';

class UpgradePanel extends ConsumerWidget {
  final CardModel card;

  const UpgradePanel({super.key, required this.card});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(userProvider);
    final upgradeState = ref.watch(upgradeProvider);
    final notifier = ref.read(upgradeProvider.notifier);

    // Listen to inventory stream
    final uid = ref.watch(authStateProvider).valueOrNull?.uid;
    if (uid != null) {
      final inventoryAsync = ref.watch(inventoryStreamProvider(uid));
      inventoryAsync.whenData((inv) {
        Future.microtask(() => notifier.updateInventory(inv));
      });
    }

    return userAsync.when(
      data: (user) {
        if (user == null) return const SizedBox.shrink();
        return _buildPanel(context, ref, user, upgradeState, notifier);
      },
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  Widget _buildPanel(
    BuildContext context,
    WidgetRef ref,
    UserModel user,
    UpgradeState state,
    UpgradeNotifier notifier,
  ) {
    final nextRarityLabel = UpgradeNotifier.nextRarityLabel[card.rarity];
    final nextRarityKey = UpgradeNotifier.nextRarityKey[card.rarity];
    if (nextRarityLabel == null || nextRarityKey == null) {
      return const SizedBox.shrink();
    }

    final targetColor = AppColors.rarityColor(nextRarityKey);
    final displayedRate = notifier.getDisplayedRate(card.rarity, user);
    final baseRate = notifier.getBaseRate(card.rarity);
    final pityBonus = notifier.getPityBonus(card.rarity, user);
    final boostBonus = notifier.getBoostBonus();
    final cost = notifier.getUpgradeCost(card.rarity);
    final remaining = notifier.getRemainingUpgrades(user);
    final canBuyExtra = notifier.canBuyExtraUpgrade(user);
    final hasEnoughCoins = user.coins >= cost;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header
        Text(
          'Upgrade to $nextRarityLabel',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: targetColor,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),

        // Success rate
        Center(
          child: Column(
            children: [
              Text(
                '${(displayedRate * 100).round()}%',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 42,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _buildRateBreakdown(baseRate, pityBonus, boostBonus),
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Cost
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.monetization_on,
              color: hasEnoughCoins ? AppColors.secondary : AppColors.error,
              size: 20,
            ),
            const SizedBox(width: 6),
            Text(
              '$cost coins',
              style: TextStyle(
                color: hasEnoughCoins ? AppColors.secondary : AppColors.error,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Item toggles
        _buildItemToggles(state, notifier),
        const SizedBox(height: 16),

        // Daily upgrades remaining
        _buildDailyUpgradesRow(remaining, canBuyExtra, user),
        const SizedBox(height: 20),

        // Upgrade button
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: _canUpgrade(state, remaining, hasEnoughCoins)
                ? () => _doUpgrade(context, ref, notifier)
                : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: targetColor,
              foregroundColor: Colors.black,
              disabledBackgroundColor:
                  AppColors.textSecondary.withValues(alpha: 0.3),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: state.isUpgrading
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.black,
                    ),
                  )
                : const Text(
                    'UPGRADE',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  String _buildRateBreakdown(
      double baseRate, double pityBonus, double boostBonus) {
    final parts = <String>['Base ${(baseRate * 100).round()}%'];
    if (pityBonus > 0) {
      parts.add('Pity +${(pityBonus * 100).round()}%');
    }
    if (boostBonus > 0) {
      parts.add('Boost +${(boostBonus * 100).round()}%');
    }
    return '(${parts.join(' + ')})';
  }

  Widget _buildItemToggles(UpgradeState state, UpgradeNotifier notifier) {
    final protectionItems =
        state.availableItems.where((i) => i.type == 'protection').toList();
    final boostItems =
        state.availableItems.where((i) => i.type == 'boost').toList();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.textSecondary.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Items',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          for (final item in protectionItems)
            _buildItemTile(
              name: item.name,
              isSelected: state.useProtection,
              count: notifier.getInventoryCount(item.id),
              subtitle: 'Prevents downgrade on failure',
              costText: '${item.price['amount']} ${item.price['currency']}',
              onToggle: notifier.getInventoryCount(item.id) > 0
                  ? () => notifier.toggleProtection()
                  : null,
            ),
          for (final item in boostItems)
            _buildItemTile(
              name: item.name,
              isSelected: state.selectedBoost == item.id,
              count: notifier.getInventoryCount(item.id),
              subtitle: '+${item.effect['bonusPercent']}% success rate',
              costText: '${item.price['amount']} ${item.price['currency']}',
              onToggle: notifier.getInventoryCount(item.id) > 0
                  ? () => notifier.selectBoost(item.id)
                  : null,
            ),
          if (protectionItems.isEmpty && boostItems.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'No items available',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildItemTile({
    required String name,
    required bool isSelected,
    required int count,
    required String subtitle,
    required String costText,
    required VoidCallback? onToggle,
  }) {
    final disabled = count <= 0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: CheckboxListTile(
        value: isSelected,
        onChanged: disabled ? null : (_) => onToggle?.call(),
        dense: true,
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        activeColor: AppColors.primary,
        title: Row(
          children: [
            Expanded(
              child: Text(
                '$name (x$count)',
                style: TextStyle(
                  color: disabled
                      ? AppColors.textSecondary.withValues(alpha: 0.5)
                      : AppColors.textPrimary,
                  fontSize: 13,
                ),
              ),
            ),
            Text(
              costText,
              style: TextStyle(
                color: disabled
                    ? AppColors.textSecondary.withValues(alpha: 0.5)
                    : AppColors.accent,
                fontSize: 12,
              ),
            ),
          ],
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(
            color: disabled
                ? AppColors.textSecondary.withValues(alpha: 0.4)
                : AppColors.textSecondary,
            fontSize: 11,
          ),
        ),
      ),
    );
  }

  Widget _buildDailyUpgradesRow(
    int remaining,
    bool canBuyExtra,
    UserModel user,
  ) {
    final total = 5 + user.dailyExtraUpgradesBought;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.today,
          color: remaining > 0 ? AppColors.primary : AppColors.error,
          size: 18,
        ),
        const SizedBox(width: 6),
        Text(
          '$remaining/$total remaining',
          style: TextStyle(
            color: remaining > 0 ? AppColors.textPrimary : AppColors.error,
            fontSize: 14,
          ),
        ),
        if (remaining <= 0 && canBuyExtra) ...[
          const SizedBox(width: 12),
          TextButton.icon(
            onPressed: () {
              // Extra upgrade purchase handled server-side
              // when upgradeCard is called past daily limit
            },
            icon: const Icon(Icons.diamond, size: 14),
            label: const Text(
              'Buy extra (10 diamonds)',
              style: TextStyle(fontSize: 12),
            ),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.accent,
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
          ),
        ],
      ],
    );
  }

  bool _canUpgrade(UpgradeState state, int remaining, bool hasEnoughCoins) {
    if (state.isUpgrading) return false;
    if (!hasEnoughCoins) return false;
    if (remaining <= 0) return false;
    return true;
  }

  Future<void> _doUpgrade(
    BuildContext context,
    WidgetRef ref,
    UpgradeNotifier notifier,
  ) async {
    try {
      await notifier.upgradeCard(card);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Upgrade failed: $e')),
        );
      }
    }
  }
}
