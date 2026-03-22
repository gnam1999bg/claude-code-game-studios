import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../shared/models/listing_model.dart';
import 'listing_detail_screen.dart';
import 'marketplace_provider.dart';
import 'my_listings_screen.dart';

class MarketplaceScreen extends ConsumerStatefulWidget {
  const MarketplaceScreen({super.key});

  @override
  ConsumerState<MarketplaceScreen> createState() => _MarketplaceScreenState();
}

class _MarketplaceScreenState extends ConsumerState<MarketplaceScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rarityFilter = ref.watch(marketplaceRarityFilterProvider);
    final sortBy = ref.watch(marketplaceSortProvider);
    final searchQuery = ref.watch(marketplaceSearchQueryProvider);

    final bool showSearch = searchQuery.isNotEmpty;
    final listingsAsync = showSearch
        ? ref.watch(marketplaceSearchResultsProvider)
        : ref.watch(marketplaceListingsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Marketplace'),
        actions: [
          IconButton(
            icon: const Icon(Icons.list_alt),
            tooltip: 'My Listings',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const MyListingsScreen()),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by card name...',
                hintStyle: const TextStyle(color: AppColors.textSecondary),
                prefixIcon:
                    const Icon(Icons.search, color: AppColors.textSecondary),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear,
                            color: AppColors.textSecondary),
                        onPressed: () {
                          _searchController.clear();
                          ref
                              .read(marketplaceSearchQueryProvider.notifier)
                              .state = '';
                        },
                      )
                    : null,
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              style: const TextStyle(color: AppColors.textPrimary),
              onSubmitted: (value) {
                ref.read(marketplaceSearchQueryProvider.notifier).state =
                    value.trim();
              },
              onChanged: (value) {
                setState(() {});
                if (value.isEmpty) {
                  ref.read(marketplaceSearchQueryProvider.notifier).state = '';
                }
              },
            ),
          ),

          // Rarity filter tabs
          if (!showSearch)
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                children: MarketplaceRarityFilter.values.map((filter) {
                  final isSelected = rarityFilter == filter;
                  final label = filter == MarketplaceRarityFilter.all
                      ? 'All'
                      : filter.name[0].toUpperCase() +
                          filter.name.substring(1);
                  final color = filter == MarketplaceRarityFilter.all
                      ? AppColors.primary
                      : AppColors.rarityColor(filter.name);
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      selected: isSelected,
                      label: Text(label),
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.black : color,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                      backgroundColor: AppColors.surface,
                      selectedColor: color,
                      side: BorderSide(color: color),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      showCheckmark: false,
                      onSelected: (_) {
                        ref
                            .read(marketplaceRarityFilterProvider.notifier)
                            .state = filter;
                      },
                    ),
                  );
                }).toList(),
              ),
            ),

          // Sort dropdown
          if (!showSearch)
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                children: [
                  const Text(
                    'Sort by:',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(width: 8),
                  DropdownButton<MarketplaceSortBy>(
                    value: sortBy,
                    dropdownColor: AppColors.surface,
                    underline: const SizedBox.shrink(),
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13,
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: MarketplaceSortBy.recent,
                        child: Text('Recent'),
                      ),
                      DropdownMenuItem(
                        value: MarketplaceSortBy.priceAsc,
                        child: Text('Price: Low to High'),
                      ),
                      DropdownMenuItem(
                        value: MarketplaceSortBy.priceDesc,
                        child: Text('Price: High to Low'),
                      ),
                      DropdownMenuItem(
                        value: MarketplaceSortBy.power,
                        child: Text('Power'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        ref.read(marketplaceSortProvider.notifier).state =
                            value;
                      }
                    },
                  ),
                ],
              ),
            ),

          // Listings grid
          Expanded(
            child: listingsAsync.when(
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
                        'No listings found',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  );
                }
                return LayoutBuilder(
                  builder: (context, constraints) {
                    final columns =
                        constraints.maxWidth >= 600 ? 4 : 2;
                    return GridView.builder(
                      padding: const EdgeInsets.all(12),
                      gridDelegate:
                          SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: 0.58,
                      ),
                      itemCount: listings.length,
                      itemBuilder: (context, index) {
                        return _ListingTile(
                            listing: listings[index]);
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
                builder: (_) => const MyListingsScreen()),
          );
        },
        icon: const Icon(Icons.storefront),
        label: const Text('My Listings'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.black,
      ),
    );
  }
}

class _ListingTile extends StatelessWidget {
  final ListingModel listing;

  const _ListingTile({required this.listing});

  @override
  Widget build(BuildContext context) {
    final rarityColor = AppColors.rarityColor(listing.cardRarity);

    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) =>
                ListingDetailScreen(listing: listing),
          ),
        );
      },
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
              child: Hero(
                tag: 'listing_${listing.id}',
                child: listing.cardImageUrl.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: listing.cardImageUrl,
                        fit: BoxFit.cover,
                        placeholder: (_, __) => Container(
                          color:
                              rarityColor.withValues(alpha: 0.1),
                          child: const Center(
                            child: CircularProgressIndicator(
                                strokeWidth: 2),
                          ),
                        ),
                        errorWidget: (_, __, ___) => Container(
                          color:
                              rarityColor.withValues(alpha: 0.1),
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
            Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: 6, vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    listing.cardName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(
                      color: rarityColor.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      listing.cardRarity.toUpperCase(),
                      style: TextStyle(
                        color: rarityColor,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      const Icon(Icons.flash_on,
                          color: AppColors.secondary, size: 12),
                      const SizedBox(width: 2),
                      Text(
                        listing.cardPower.round().toString(),
                        style: const TextStyle(
                          color: AppColors.secondary,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      const Icon(Icons.monetization_on,
                          color: AppColors.secondary, size: 12),
                      const SizedBox(width: 2),
                      Expanded(
                        child: Text(
                          '${listing.price}',
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 1),
                  Text(
                    listing.sellerName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 10,
                    ),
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
