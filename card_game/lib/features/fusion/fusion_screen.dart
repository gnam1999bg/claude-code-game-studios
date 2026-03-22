import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../shared/models/card_model.dart';
import '../../shared/models/card_template_model.dart';
import '../collection/collection_provider.dart';
import 'fusion_provider.dart';

class FusionScreen extends ConsumerWidget {
  const FusionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cards = ref.watch(userCardsStreamProvider).valueOrNull ?? [];
    final templates = ref.watch(cardTemplatesProvider).valueOrNull ?? {};
    final fusionState = ref.watch(fusionProvider);
    final notifier = ref.read(fusionProvider.notifier);

    // Filter: only non-locked, non-legendary cards
    final availableCards = cards
        .where((c) => !c.isLocked && c.rarity != 'legendary')
        .toList()
      ..sort((a, b) {
        final rarityCompare = _rarityOrder(b.rarity) - _rarityOrder(a.rarity);
        if (rarityCompare != 0) return rarityCompare;
        return b.power.compareTo(a.power);
      });

    return Scaffold(
      appBar: AppBar(
        title: const Text('Card Fusion'),
        actions: [
          if (fusionState.selectedCards.isNotEmpty)
            TextButton(
              onPressed: () => notifier.clearSelection(),
              child: const Text('Clear'),
            ),
        ],
      ),
      body: Column(
        children: [
          // Fusion preview area
          Container(
            padding: const EdgeInsets.all(16),
            color: AppColors.surface,
            child: Column(
              children: [
                // Selected cards + result preview
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // 3 selected card slots
                    ...List.generate(3, (index) {
                      final hasCard = index < fusionState.selectedCards.length;
                      final card =
                          hasCard ? fusionState.selectedCards[index] : null;
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: _FusionSlot(
                          card: card,
                          onRemove: card != null
                              ? () => notifier.toggleCard(card)
                              : null,
                        ),
                      );
                    }),
                    // Arrow
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Icon(
                        Icons.arrow_forward,
                        color: AppColors.secondary,
                        size: 28,
                      ),
                    ),
                    // Result preview
                    _ResultPreview(rarity: fusionState.resultRarity),
                  ],
                ),
                const SizedBox(height: 12),
                // Cost display
                if (fusionState.selectedRarity != null)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.monetization_on,
                          color: AppColors.secondary, size: 18),
                      const SizedBox(width: 4),
                      Text(
                        'Cost: ${fusionState.cost} coins',
                        style: const TextStyle(
                          color: AppColors.secondary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                // Error
                if (fusionState.error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      fusionState.error!,
                      style: const TextStyle(
                        color: AppColors.error,
                        fontSize: 13,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // Fusion result overlay
          if (fusionState.result != null)
            _FusionResultBanner(result: fusionState.result!),
          // Available cards
          Expanded(
            child: availableCards.isEmpty
                ? const Center(
                    child: Text(
                      'No cards available for fusion.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.all(12),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 0.75,
                    ),
                    itemCount: availableCards.length,
                    itemBuilder: (context, index) {
                      final card = availableCards[index];
                      final template = templates[card.cardTemplateId];
                      final isSelected = notifier.isSelected(card.id);
                      final canSelect = notifier.canSelect(card);

                      return GestureDetector(
                        onTap: isSelected
                            ? () => notifier.toggleCard(card)
                            : canSelect
                                ? () => notifier.toggleCard(card)
                                : null,
                        child: Opacity(
                          opacity: canSelect || isSelected ? 1.0 : 0.4,
                          child: _FusionCardTile(
                            card: card,
                            template: template,
                            isSelected: isSelected,
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ElevatedButton(
            onPressed: fusionState.isReady && !fusionState.isFusing
                ? () => notifier.fuseCards()
                : null,
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  fusionState.isReady ? AppColors.accent : AppColors.surface,
              minimumSize: const Size(double.infinity, 52),
            ),
            child: fusionState.isFusing
                ? const SizedBox(
                    height: 24,
                    width: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    fusionState.isReady
                        ? 'Fuse Cards'
                        : 'Select 3 Cards of Same Rarity',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

int _rarityOrder(String rarity) {
  switch (rarity) {
    case 'common':
      return 0;
    case 'vip':
      return 1;
    case 'diamond':
      return 2;
    case 'legendary':
      return 3;
    default:
      return 0;
  }
}

class _FusionSlot extends StatelessWidget {
  final CardModel? card;
  final VoidCallback? onRemove;

  const _FusionSlot({this.card, this.onRemove});

  @override
  Widget build(BuildContext context) {
    if (card == null) {
      return Container(
        width: 56,
        height: 72,
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: AppColors.textSecondary.withValues(alpha: 0.3),
          ),
        ),
        child: const Icon(Icons.add, color: AppColors.textSecondary, size: 20),
      );
    }

    final rarityColor = AppColors.rarityColor(card!.rarity);
    return GestureDetector(
      onTap: onRemove,
      child: Container(
        width: 56,
        height: 72,
        decoration: BoxDecoration(
          color: rarityColor.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: rarityColor, width: 2),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.style, color: rarityColor, size: 20),
            const SizedBox(height: 2),
            Text(
              card!.power.round().toString(),
              style: const TextStyle(
                color: AppColors.secondary,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResultPreview extends StatelessWidget {
  final String? rarity;

  const _ResultPreview({this.rarity});

  @override
  Widget build(BuildContext context) {
    if (rarity == null) {
      return Container(
        width: 64,
        height: 80,
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: AppColors.textSecondary.withValues(alpha: 0.3),
          ),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.help_outline, color: AppColors.textSecondary, size: 24),
            SizedBox(height: 2),
            Text(
              '?',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
          ],
        ),
      );
    }

    final rarityColor = AppColors.rarityColor(rarity!);
    final rarityLabel = rarity![0].toUpperCase() + rarity!.substring(1);

    return Container(
      width: 64,
      height: 80,
      decoration: BoxDecoration(
        color: rarityColor.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: rarityColor, width: 2),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.auto_awesome, color: rarityColor, size: 24),
          const SizedBox(height: 2),
          Text(
            rarityLabel,
            style: TextStyle(
              color: rarityColor,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _FusionResultBanner extends StatelessWidget {
  final FusionResult result;

  const _FusionResultBanner({required this.result});

  @override
  Widget build(BuildContext context) {
    final rarityColor = AppColors.rarityColor(result.rarity);
    final rarityLabel =
        result.rarity[0].toUpperCase() + result.rarity.substring(1);

    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: rarityColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: rarityColor, width: 2),
      ),
      child: Row(
        children: [
          Icon(Icons.auto_awesome, color: rarityColor, size: 32),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Fusion Successful!',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${result.name} ($rarityLabel)',
                  style: TextStyle(
                    color: rarityColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Row(
            children: [
              Icon(Icons.flash_on, color: AppColors.secondary, size: 18),
              Text(
                result.power.round().toString(),
                style: const TextStyle(
                  color: AppColors.secondary,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FusionCardTile extends StatelessWidget {
  final CardModel card;
  final CardTemplateModel? template;
  final bool isSelected;

  const _FusionCardTile({
    required this.card,
    this.template,
    required this.isSelected,
  });

  @override
  Widget build(BuildContext context) {
    final rarityColor = AppColors.rarityColor(card.rarity);
    final name = template?.name ?? 'Unknown';

    return Container(
      decoration: BoxDecoration(
        color: isSelected
            ? rarityColor.withValues(alpha: 0.2)
            : AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelected ? AppColors.accent : rarityColor,
          width: isSelected ? 3 : 2,
        ),
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.style, color: rarityColor, size: 28),
                const SizedBox(height: 4),
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.flash_on,
                        color: AppColors.secondary, size: 14),
                    Text(
                      card.power.round().toString(),
                      style: const TextStyle(
                        color: AppColors.secondary,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  card.rarity[0].toUpperCase() + card.rarity.substring(1),
                  style: TextStyle(
                    color: rarityColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          if (isSelected)
            Positioned(
              top: 4,
              right: 4,
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: const BoxDecoration(
                  color: AppColors.accent,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check, color: Colors.white, size: 14),
              ),
            ),
        ],
      ),
    );
  }
}
