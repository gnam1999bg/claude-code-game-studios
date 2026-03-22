import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../shared/models/card_model.dart';
import '../../shared/models/card_template_model.dart';
import '../collection/collection_provider.dart';
import 'marketplace_provider.dart';

class CreateListingScreen extends ConsumerStatefulWidget {
  const CreateListingScreen({super.key});

  @override
  ConsumerState<CreateListingScreen> createState() =>
      _CreateListingScreenState();
}

class _CreateListingScreenState extends ConsumerState<CreateListingScreen> {
  CardModel? _selectedCard;
  final _priceController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _priceController.dispose();
    super.dispose();
  }

  int? get _price {
    final text = _priceController.text.trim();
    if (text.isEmpty) return null;
    return int.tryParse(text);
  }

  int get _fee {
    final price = _price;
    if (price == null) return 0;
    return (price * 0.05).round().clamp(10, price);
  }

  int get _youReceive {
    final price = _price;
    if (price == null) return 0;
    return price - _fee;
  }

  @override
  Widget build(BuildContext context) {
    final cardsAsync = ref.watch(userCardsStreamProvider);
    final templates = ref.watch(cardTemplatesProvider).valueOrNull ?? {};

    return Scaffold(
      appBar: AppBar(
        title: const Text('List Card for Sale'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Select a card to list:',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),

            if (_selectedCard != null) ...[
              _SelectedCardPreview(
                card: _selectedCard!,
                template: templates[_selectedCard!.cardTemplateId],
                onClear: () => setState(() => _selectedCard = null),
              ),
              const SizedBox(height: 16),

              // Price input
              TextField(
                controller: _priceController,
                decoration: InputDecoration(
                  labelText: 'Price (coins)',
                  hintText: 'Min 10',
                  labelStyle:
                      const TextStyle(color: AppColors.textSecondary),
                  hintStyle:
                      const TextStyle(color: AppColors.textSecondary),
                  prefixIcon: const Icon(Icons.monetization_on,
                      color: AppColors.secondary),
                  filled: true,
                  fillColor: AppColors.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
                style: const TextStyle(color: AppColors.textPrimary),
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly
                ],
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),

              // Fee preview
              if (_price != null && _price! >= 10) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Price:',
                              style: TextStyle(
                                  color: AppColors.textSecondary)),
                          Text('${_price!} coins',
                              style: const TextStyle(
                                  color: AppColors.textPrimary)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Platform fee (5%):',
                              style: TextStyle(
                                  color: AppColors.textSecondary)),
                          Text('$_fee coins',
                              style: const TextStyle(
                                  color: AppColors.textSecondary)),
                        ],
                      ),
                      const Divider(
                          color: AppColors.textSecondary),
                      Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                        children: [
                          const Text("You'll receive:",
                              style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.bold)),
                          Text('$_youReceive coins',
                              style: const TextStyle(
                                  color: AppColors.success,
                                  fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // List button
              ElevatedButton(
                onPressed:
                    (_price != null && _price! >= 10 && !_isLoading)
                        ? _listCard
                        : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding:
                      const EdgeInsets.symmetric(vertical: 14),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2),
                      )
                    : const Text('List for Sale',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold)),
              ),
            ] else ...[
              // Card selection grid
              cardsAsync.when(
                loading: () => const Center(
                    child: CircularProgressIndicator()),
                error: (e, _) => Text('Error: $e',
                    style:
                        const TextStyle(color: AppColors.error)),
                data: (cards) {
                  final unlocked = cards
                      .where((c) => !c.isLocked)
                      .toList();
                  if (unlocked.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(32),
                      child: Text(
                        'No unlocked cards available to list.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 16,
                        ),
                      ),
                    );
                  }
                  return GridView.builder(
                    shrinkWrap: true,
                    physics:
                        const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 0.65,
                    ),
                    itemCount: unlocked.length,
                    itemBuilder: (context, index) {
                      final card = unlocked[index];
                      final template =
                          templates[card.cardTemplateId];
                      return _SelectableCardTile(
                        card: card,
                        template: template,
                        onTap: () => setState(
                            () => _selectedCard = card),
                      );
                    },
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _listCard() async {
    if (_selectedCard == null || _price == null) return;

    setState(() => _isLoading = true);
    try {
      await ref
          .read(marketplaceActionsProvider)
          .listCard(_selectedCard!.id, _price!);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Card listed on marketplace!')),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to list card: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
}

class _SelectedCardPreview extends StatelessWidget {
  final CardModel card;
  final CardTemplateModel? template;
  final VoidCallback onClear;

  const _SelectedCardPreview({
    required this.card,
    required this.template,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final rarityColor = AppColors.rarityColor(card.rarity);
    final name = template?.name ?? 'Unknown';
    final imageUrl = template?.imageUrl ?? '';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: rarityColor, width: 2),
      ),
      child: Row(
        children: [
          Container(
            height: 80,
            width: 60,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
            ),
            clipBehavior: Clip.antiAlias,
            child: imageUrl.isNotEmpty
                ? CachedNetworkImage(
                    imageUrl: imageUrl,
                    fit: BoxFit.cover,
                  )
                : Container(
                    color: rarityColor.withValues(alpha: 0.1),
                    child:
                        Icon(Icons.style, color: rarityColor),
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    )),
                const SizedBox(height: 4),
                Text(card.rarity.toUpperCase(),
                    style: TextStyle(
                      color: rarityColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    )),
                Row(
                  children: [
                    const Icon(Icons.flash_on,
                        color: AppColors.secondary, size: 14),
                    Text(card.power.round().toString(),
                        style: const TextStyle(
                          color: AppColors.secondary,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        )),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onClear,
            icon: const Icon(Icons.close,
                color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _SelectableCardTile extends StatelessWidget {
  final CardModel card;
  final CardTemplateModel? template;
  final VoidCallback onTap;

  const _SelectableCardTile({
    required this.card,
    required this.template,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final rarityColor = AppColors.rarityColor(card.rarity);
    final name = template?.name ?? 'Unknown';
    final imageUrl = template?.imageUrl ?? '';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: rarityColor, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: imageUrl.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(
                        color: rarityColor.withValues(
                            alpha: 0.1),
                        child: const Center(
                          child: CircularProgressIndicator(
                              strokeWidth: 2),
                        ),
                      ),
                      errorWidget: (_, __, ___) => Container(
                        color: rarityColor.withValues(
                            alpha: 0.1),
                        child: Icon(
                            Icons.image_not_supported,
                            color: AppColors.textSecondary),
                      ),
                    )
                  : Container(
                      color:
                          rarityColor.withValues(alpha: 0.1),
                      child: Icon(Icons.style,
                          color: rarityColor, size: 32),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: 6, vertical: 4),
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      )),
                  Row(
                    children: [
                      const Icon(Icons.flash_on,
                          color: AppColors.secondary,
                          size: 12),
                      Text(card.power.round().toString(),
                          style: const TextStyle(
                            color: AppColors.secondary,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          )),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
