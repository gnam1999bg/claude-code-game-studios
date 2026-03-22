import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../shared/models/listing_model.dart';
import 'create_listing_screen.dart';
import 'marketplace_provider.dart';

class MyListingsScreen extends ConsumerWidget {
  const MyListingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listingsAsync = ref.watch(myListingsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Listings'),
      ),
      body: listingsAsync.when(
        loading: () =>
            const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Text('Error: $e',
              style: const TextStyle(color: AppColors.error)),
        ),
        data: (listings) {
          if (listings.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'You have no listings yet.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 16,
                  ),
                ),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: listings.length,
            itemBuilder: (context, index) {
              return _MyListingTile(
                  listing: listings[index]);
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
                builder: (_) =>
                    const CreateListingScreen()),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('List a Card'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.black,
      ),
    );
  }
}

class _MyListingTile extends ConsumerStatefulWidget {
  final ListingModel listing;

  const _MyListingTile({required this.listing});

  @override
  ConsumerState<_MyListingTile> createState() =>
      _MyListingTileState();
}

class _MyListingTileState
    extends ConsumerState<_MyListingTile> {
  bool _isCancelling = false;

  ListingModel get listing => widget.listing;

  Color get _statusColor {
    switch (listing.status) {
      case 'active':
        return AppColors.success;
      case 'sold':
        return AppColors.primary;
      case 'cancelled':
        return AppColors.textSecondary;
      default:
        return AppColors.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final rarityColor =
        AppColors.rarityColor(listing.cardRarity);

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
            color: rarityColor.withValues(alpha: 0.5)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            // Card image
            Container(
              height: 70,
              width: 52,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: rarityColor),
              ),
              clipBehavior: Clip.antiAlias,
              child: listing.cardImageUrl.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: listing.cardImageUrl,
                      fit: BoxFit.cover,
                    )
                  : Container(
                      color:
                          rarityColor.withValues(alpha: 0.1),
                      child: Icon(Icons.style,
                          color: rarityColor, size: 24),
                    ),
            ),
            const SizedBox(width: 12),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(listing.cardName,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      )),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.monetization_on,
                          color: AppColors.secondary,
                          size: 14),
                      const SizedBox(width: 4),
                      Text('${listing.price} coins',
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 13,
                          )),
                    ],
                  ),
                  const SizedBox(height: 4),
                  // Status badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: _statusColor.withValues(
                          alpha: 0.2),
                      borderRadius:
                          BorderRadius.circular(8),
                    ),
                    child: Text(
                      listing.status.toUpperCase(),
                      style: TextStyle(
                        color: _statusColor,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  // Sold info
                  if (listing.status == 'sold')
                    Padding(
                      padding:
                          const EdgeInsets.only(top: 4),
                      child: Text(
                        'Sold for ${listing.price} coins',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            // Cancel button for active listings
            if (listing.status == 'active')
              _isCancelling
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                          strokeWidth: 2),
                    )
                  : IconButton(
                      onPressed: _cancel,
                      icon: const Icon(
                          Icons.cancel_outlined,
                          color: AppColors.error),
                      tooltip: 'Cancel Listing',
                    ),
          ],
        ),
      ),
    );
  }

  Future<void> _cancel() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Cancel Listing?'),
        content: const Text(
            'Are you sure? The card will be unlocked and returned to your collection.'),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.of(ctx).pop(false),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.of(ctx).pop(true),
            child: const Text('Yes, Cancel',
                style:
                    TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isCancelling = true);
    try {
      await ref
          .read(marketplaceActionsProvider)
          .cancelListing(listing.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Listing cancelled')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Failed to cancel: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isCancelling = false);
      }
    }
  }
}
