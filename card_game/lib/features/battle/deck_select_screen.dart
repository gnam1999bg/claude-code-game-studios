import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../shared/models/card_model.dart';
import '../../shared/models/card_template_model.dart';
import '../collection/collection_provider.dart';
import 'battle_provider.dart';
import 'battle_screen.dart';

class DeckSelectScreen extends ConsumerWidget {
  const DeckSelectScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cards = ref.watch(userCardsStreamProvider).valueOrNull ?? [];
    final templates = ref.watch(cardTemplatesProvider).valueOrNull ?? {};
    final battleState = ref.watch(battleProvider);
    final notifier = ref.read(battleProvider.notifier);

    // Filter out locked cards
    final availableCards = cards.where((c) => !c.isLocked).toList()
      ..sort((a, b) => b.power.compareTo(a.power));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Battle Deck'),
        actions: [
          if (battleState.selectedDeck.isNotEmpty)
            TextButton(
              onPressed: () => notifier.clearDeck(),
              child: const Text('Clear'),
            ),
        ],
      ),
      body: Column(
        children: [
          // Deck summary
          Container(
            padding: const EdgeInsets.all(16),
            color: AppColors.surface,
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    final hasCard = index < battleState.selectedDeck.length;
                    final card = hasCard ? battleState.selectedDeck[index] : null;
                    final template = card != null
                        ? templates[card.cardTemplateId]
                        : null;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: _DeckSlot(
                        card: card,
                        template: template,
                        onRemove: card != null
                            ? () => notifier.toggleCard(card)
                            : null,
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.flash_on, color: AppColors.secondary, size: 20),
                    const SizedBox(width: 4),
                    Text(
                      'Total Power: ${battleState.totalPower.round()}',
                      style: const TextStyle(
                        color: AppColors.secondary,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Text(
                      '${battleState.selectedDeck.length}/5',
                      style: TextStyle(
                        color: battleState.isDeckReady
                            ? AppColors.success
                            : AppColors.textSecondary,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Available cards grid
          Expanded(
            child: availableCards.isEmpty
                ? const Center(
                    child: Text(
                      'No cards available. Open some packs first!',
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

                      return GestureDetector(
                        onTap: () => notifier.toggleCard(card),
                        child: _SelectableCardTile(
                          card: card,
                          template: template,
                          isSelected: isSelected,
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
            onPressed: battleState.isDeckReady && !battleState.isSearching
                ? () async {
                    await notifier.findMatch();
                    final result =
                        ref.read(battleProvider).result;
                    if (result != null && context.mounted) {
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute(
                          builder: (_) => BattleScreen(result: result),
                        ),
                      );
                    }
                  }
                : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: battleState.isDeckReady
                  ? AppColors.primary
                  : AppColors.surface,
              minimumSize: const Size(double.infinity, 52),
            ),
            child: battleState.isSearching
                ? const SizedBox(
                    height: 24,
                    width: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.black,
                    ),
                  )
                : Text(
                    battleState.isDeckReady
                        ? 'Find Match'
                        : 'Select 5 Cards',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _DeckSlot extends StatelessWidget {
  final CardModel? card;
  final CardTemplateModel? template;
  final VoidCallback? onRemove;

  const _DeckSlot({this.card, this.template, this.onRemove});

  @override
  Widget build(BuildContext context) {
    if (card == null) {
      return Container(
        width: 52,
        height: 68,
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: AppColors.textSecondary.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        child: const Icon(Icons.add, color: AppColors.textSecondary, size: 20),
      );
    }

    final rarityColor = AppColors.rarityColor(card!.rarity);
    return GestureDetector(
      onTap: onRemove,
      child: Container(
        width: 52,
        height: 68,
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
              style: TextStyle(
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

class _SelectableCardTile extends StatelessWidget {
  final CardModel card;
  final CardTemplateModel? template;
  final bool isSelected;

  const _SelectableCardTile({
    required this.card,
    this.template,
    required this.isSelected,
  });

  @override
  Widget build(BuildContext context) {
    final rarityColor = AppColors.rarityColor(card.rarity);
    final name = template?.name ?? 'Unknown';
    final category = template?.category ?? '';

    return Container(
      decoration: BoxDecoration(
        color: isSelected
            ? rarityColor.withValues(alpha: 0.2)
            : AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelected ? AppColors.success : rarityColor,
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
                if (category.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    category,
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 10,
                    ),
                  ),
                ],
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
                  color: AppColors.success,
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
