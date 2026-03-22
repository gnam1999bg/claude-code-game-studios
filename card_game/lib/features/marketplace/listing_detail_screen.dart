import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../shared/models/listing_model.dart';
import '../../shared/providers/firebase_providers.dart';
import 'marketplace_provider.dart';

class ListingDetailScreen extends ConsumerStatefulWidget {
  final ListingModel listing;

  const ListingDetailScreen({super.key, required this.listing});

  @override
  ConsumerState<ListingDetailScreen> createState() =>
      _ListingDetailScreenState();
}

class _ListingDetailScreenState extends ConsumerState<ListingDetailScreen> {
  bool _isLoading = false;

  ListingModel get listing => widget.listing;

  bool get _isOwnListing {
    final user = ref.read(authStateProvider).valueOrNull;
    return user != null && user.uid == listing.sellerId;
  }

  @override
  Widget build(BuildContext context) {
    final rarityColor = AppColors.rarityColor(listing.cardRarity);
    final sellerReceives = listing.price - listing.fee;

    return Scaffold(
      appBar: AppBar(
        title: Text(listing.cardName),
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Card image
                Hero(
                  tag: 'listing_${listing.id}',
                  child: Container(
                    height: 300,
                    width: 220,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: rarityColor, width: 3),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: listing.cardImageUrl.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: listing.cardImageUrl,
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
                  listing.cardName,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),

                // Rarity badge
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: rarityColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: rarityColor, width: 1),
                  ),
                  child: Text(
                    listing.cardRarity.toUpperCase(),
                    style: TextStyle(
                      color: rarityColor,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Power display
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.flash_on,
                        color: AppColors.secondary, size: 28),
                    const SizedBox(width: 4),
                    Text(
                      listing.cardPower.round().toString(),
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: AppColors.secondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Seller info
                Text(
                  'Seller: ${listing.sellerName}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                  ),
                ),

                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Divider(color: AppColors.textSecondary),
                ),

                // Price display
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.monetization_on,
                        color: AppColors.secondary, size: 32),
                    const SizedBox(width: 8),
                    Text(
                      '${listing.price} coins',
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Fee breakdown
                Text(
                  'Platform fee: ${listing.fee} coins (5%)',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
                if (_isOwnListing)
                  Text(
                    "You'll receive: $sellerReceives coins",
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),

                const SizedBox(height: 24),

                // Action button
                if (_isOwnListing)
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed:
                          _isLoading ? null : () => _cancelListing(),
                      icon: const Icon(Icons.cancel,
                          color: AppColors.error),
                      label: const Text(
                        'Cancel Listing',
                        style: TextStyle(color: AppColors.error),
                      ),
                      style: OutlinedButton.styleFrom(
                        side:
                            const BorderSide(color: AppColors.error),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding:
                            const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  )
                else
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed:
                          _isLoading ? null : () => _confirmBuy(),
                      icon: const Icon(Icons.shopping_cart),
                      label: Text(
                          'Buy Now - ${listing.price} coins'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding:
                            const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),

                const SizedBox(height: 24),
              ],
            ),
          ),

          // Loading overlay
          if (_isLoading)
            Positioned.fill(
              child: Container(
                color: Colors.black.withValues(alpha: 0.5),
                child: const Center(
                    child: CircularProgressIndicator()),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _confirmBuy() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Buy Card?'),
        content: Text(
          'Buy ${listing.cardName} for ${listing.price} coins?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Buy',
                style: TextStyle(color: AppColors.primary)),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isLoading = true);
    try {
      await ref
          .read(marketplaceActionsProvider)
          .buyCard(listing.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Card purchased successfully!')),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to buy card: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _cancelListing() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Cancel Listing?'),
        content: const Text(
          'Are you sure you want to cancel this listing? The card will be unlocked.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Yes, Cancel',
                style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isLoading = true);
    try {
      await ref
          .read(marketplaceActionsProvider)
          .cancelListing(listing.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Listing cancelled')),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Failed to cancel listing: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
}
