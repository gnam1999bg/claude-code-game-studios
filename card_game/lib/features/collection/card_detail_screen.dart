import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../shared/models/card_model.dart';
import '../../shared/models/card_template_model.dart';
import '../../shared/providers/firebase_providers.dart';
import '../upgrade/upgrade_provider.dart';
import '../upgrade/widgets/upgrade_animation.dart';
import '../upgrade/widgets/upgrade_panel.dart';
import 'widgets/rarity_badge.dart';

class CardDetailScreen extends ConsumerStatefulWidget {
  final CardModel card;
  final CardTemplateModel? template;

  const CardDetailScreen({
    super.key,
    required this.card,
    required this.template,
  });

  @override
  ConsumerState<CardDetailScreen> createState() => _CardDetailScreenState();
}

class _CardDetailScreenState extends ConsumerState<CardDetailScreen> {
  CardModel get card => widget.card;
  CardTemplateModel? get template => widget.template;

  static const _sellPrices = {
    'common': 50,
    'vip': 200,
    'diamond': 800,
    'legendary': 3000,
  };

  static const _nextRarity = {
    'common': 'VIP',
    'vip': 'Diamond',
    'diamond': 'Legendary',
  };

  String _formatObtainedFrom(String source) {
    switch (source) {
      case 'pack_standard':
        return 'Standard Pack';
      case 'pack_premium':
        return 'Premium Pack';
      case 'pack_event':
        return 'Event Pack';
      case 'upgrade':
        return 'Upgrade';
      default:
        return source;
    }
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final name = template?.name ?? 'Unknown Card';
    final imageUrl = template?.imageUrl ?? '';
    final rarityColor = AppColors.rarityColor(card.rarity);
    final sellPrice = _sellPrices[card.rarity] ?? 50;
    final isLegendary = card.rarity == 'legendary';
    final hasFrame = card.frameId != null && card.frameId!.isNotEmpty;

    // Watch upgrade state for animation overlay
    final upgradeState = ref.watch(upgradeProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(name),
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Card art
                Hero(
                  tag: 'card_${card.id}',
                  child: Container(
                    height: 300,
                    width: 220,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: hasFrame ? AppColors.legendary : rarityColor,
                        width: hasFrame ? 4 : 3,
                      ),
                      boxShadow: hasFrame
                          ? [
                              BoxShadow(
                                color: AppColors.legendary
                                    .withValues(alpha: 0.4),
                                blurRadius: 12,
                                spreadRadius: 2,
                              ),
                            ]
                          : null,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: imageUrl.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: imageUrl,
                            fit: BoxFit.cover,
                            placeholder: (_, __) => Container(
                              color: rarityColor.withValues(alpha: 0.1),
                              child: const Center(
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2)),
                            ),
                            errorWidget: (_, __, ___) => Container(
                              color: rarityColor.withValues(alpha: 0.1),
                              child: Icon(Icons.image_not_supported,
                                  color: AppColors.textSecondary, size: 48),
                            ),
                          )
                        : Container(
                            color: rarityColor.withValues(alpha: 0.1),
                            child: Icon(Icons.style,
                                color: rarityColor, size: 64),
                          ),
                  ),
                ),
                const SizedBox(height: 20),

                // Card name
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),

                // Rarity badge
                RarityBadge(rarity: card.rarity),
                const SizedBox(height: 12),

                // Power display
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.flash_on,
                        color: AppColors.secondary, size: 28),
                    const SizedBox(width: 4),
                    Text(
                      card.power.round().toString(),
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: AppColors.secondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Obtained info
                Text(
                  'Obtained from: ${_formatObtainedFrom(card.obtainedFrom)}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Date: ${_formatDate(card.obtainedAt)}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                  ),
                ),

                // Lore section
                if (template?.lore != null && template!.lore!.isNotEmpty) ...[
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Divider(color: AppColors.textSecondary),
                  ),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.textSecondary.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.auto_stories,
                                color: AppColors.primary, size: 18),
                            SizedBox(width: 6),
                            Text(
                              'Lore',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          template!.lore!,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 14,
                            fontStyle: FontStyle.italic,
                            height: 1.4,
                          ),
                        ),
                        if (template!.origin != null &&
                            template!.origin!.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Origin: ${template!.origin!}',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                        if (template!.artist != null &&
                            template!.artist!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Artist: ${template!.artist!}',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],

                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Divider(color: AppColors.textSecondary),
                ),

                // Upgrade section
                if (isLegendary)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.legendary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.legendary),
                    ),
                    child: const Text(
                      'MAX RARITY',
                      style: TextStyle(
                        color: AppColors.legendary,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                  )
                else
                  UpgradePanel(card: card),

                const SizedBox(height: 20),

                // Quick Sell button
                if (!card.isLocked)
                  OutlinedButton.icon(
                    onPressed: () => _confirmSell(context, sellPrice),
                    icon: const Icon(Icons.sell,
                        color: AppColors.error, size: 18),
                    label: Text(
                      'Quick Sell: $sellPrice coins',
                      style: const TextStyle(color: AppColors.error),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.error),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 12),
                    ),
                  ),

                const SizedBox(height: 12),

                // Lock/Unlock button
                OutlinedButton.icon(
                  onPressed: () => _toggleLock(context),
                  icon: Icon(
                    card.isLocked ? Icons.lock_open : Icons.lock,
                    color: AppColors.textSecondary,
                    size: 18,
                  ),
                  label: Text(
                    card.isLocked ? 'Unlock Card' : 'Lock Card',
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.textSecondary),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 12),
                  ),
                ),

                const SizedBox(height: 24),
              ],
            ),
          ),

          // Upgrade animation overlay
          if (upgradeState.lastResult != null)
            Positioned.fill(
              child: UpgradeAnimationOverlay(
                resultType: upgradeState.lastResult!,
                newRarity:
                    upgradeState.lastUpgradeResult?.newRarity,
                onComplete: () {
                  ref.read(upgradeProvider.notifier).clearResult();
                },
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _confirmSell(BuildContext context, int price) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Sell Card?'),
        content: Text(
          'Are you sure you want to sell this card for $price coins? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child:
                const Text('Sell', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      try {
        final functions = ref.read(firebaseFunctionsProvider);
        await functions.httpsCallable('sellCard').call({'cardId': card.id});
        if (context.mounted) Navigator.of(context).pop();
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to sell card: $e')),
          );
        }
      }
    }
  }

  Future<void> _toggleLock(BuildContext context) async {
    try {
      final functions = ref.read(firebaseFunctionsProvider);
      await functions
          .httpsCallable('toggleCardLock')
          .call({'cardId': card.id});
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update lock: $e')),
        );
      }
    }
  }
}
