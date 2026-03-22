import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../shared/models/card_model.dart';
import '../../../shared/models/card_template_model.dart';

class CardTile extends StatelessWidget {
  final CardModel card;
  final CardTemplateModel? template;
  final VoidCallback onTap;

  const CardTile({
    super.key,
    required this.card,
    required this.template,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final rarityColor = AppColors.rarityColor(card.rarity);
    final name = template?.name ?? 'Unknown';
    final imageUrl = template?.imageUrl ?? '';
    final hasFrame = card.frameId != null && card.frameId!.isNotEmpty;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: hasFrame ? AppColors.legendary : rarityColor,
            width: hasFrame ? 3 : 2,
          ),
          boxShadow: hasFrame
              ? [
                  BoxShadow(
                    color: AppColors.legendary.withValues(alpha: 0.3),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
                ]
              : null,
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Card art
                Expanded(
                  child: Hero(
                    tag: 'card_${card.id}',
                    child: imageUrl.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: imageUrl,
                            fit: BoxFit.cover,
                            placeholder: (_, __) => Container(
                              color: rarityColor.withValues(alpha: 0.1),
                              child: const Center(
                                child: CircularProgressIndicator(
                                    strokeWidth: 2),
                              ),
                            ),
                            errorWidget: (_, __, ___) => Container(
                              color: rarityColor.withValues(alpha: 0.1),
                              child: Icon(Icons.image_not_supported,
                                  color: AppColors.textSecondary),
                            ),
                          )
                        : Container(
                            color: rarityColor.withValues(alpha: 0.1),
                            child: Icon(Icons.style,
                                color: rarityColor, size: 32),
                          ),
                  ),
                ),
                // Card info
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(Icons.flash_on,
                              color: AppColors.secondary, size: 14),
                          const SizedBox(width: 2),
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
                    ],
                  ),
                ),
              ],
            ),
            // Frame indicator
            if (hasFrame)
              Positioned(
                top: 4,
                left: 4,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.6),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.crop_square,
                      color: AppColors.legendary, size: 14),
                ),
              ),
            // Lock overlay
            if (card.isLocked)
              Positioned(
                top: 4,
                right: 4,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.6),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.lock, color: Colors.white, size: 14),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
