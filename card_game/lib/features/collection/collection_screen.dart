import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import 'card_detail_screen.dart';
import 'collection_provider.dart';
import 'widgets/card_tile.dart';

class CollectionScreen extends ConsumerStatefulWidget {
  const CollectionScreen({super.key});

  @override
  ConsumerState<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends ConsumerState<CollectionScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref.read(paginatedCollectionProvider.notifier).loadMore();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cards = ref.watch(filteredAndSortedCardsProvider);
    final templates = ref.watch(cardTemplatesProvider).valueOrNull ?? {};
    final ownedCount = ref.watch(ownedTemplateCountProvider);
    final totalCount = ref.watch(totalTemplateCountProvider);
    final selectedRarity = ref.watch(selectedRarityProvider);
    final sortBy = ref.watch(sortByProvider);
    final paginatedState = ref.watch(paginatedCollectionProvider);
    final isLoading = paginatedState.isLoading;
    final isLoadingMore = paginatedState.isLoadingMore;

    return Scaffold(
      appBar: AppBar(
        title: Text('My Collection ($ownedCount/$totalCount)'),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.go('/more/create-card'),
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add_photo_alternate, color: Colors.black),
      ),
      body: Column(
        children: [
          // Filter tabs
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              children: RarityFilter.values.map((filter) {
                final isSelected = selectedRarity == filter;
                final label = filter == RarityFilter.all
                    ? 'All'
                    : filter.name[0].toUpperCase() + filter.name.substring(1);
                final color = filter == RarityFilter.all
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
                      ref.read(selectedRarityProvider.notifier).state = filter;
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          // Sort dropdown
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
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
                DropdownButton<CardSortBy>(
                  value: sortBy,
                  dropdownColor: AppColors.surface,
                  underline: const SizedBox.shrink(),
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: CardSortBy.power,
                      child: Text('Power'),
                    ),
                    DropdownMenuItem(
                      value: CardSortBy.rarity,
                      child: Text('Rarity'),
                    ),
                    DropdownMenuItem(
                      value: CardSortBy.recent,
                      child: Text('Recent'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      ref.read(sortByProvider.notifier).state = value;
                    }
                  },
                ),
              ],
            ),
          ),
          // Card grid
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : cards.isEmpty
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(32),
                          child: Text(
                            'No cards yet! Open some packs to start collecting.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      )
                    : LayoutBuilder(
                        builder: (context, constraints) {
                          final columns =
                              constraints.maxWidth >= 600 ? 5 : 3;
                          return CustomScrollView(
                            controller: _scrollController,
                            slivers: [
                              SliverPadding(
                                padding: const EdgeInsets.all(12),
                                sliver: SliverGrid(
                                  gridDelegate:
                                      SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: columns,
                                    mainAxisSpacing: 10,
                                    crossAxisSpacing: 10,
                                    childAspectRatio: 0.65,
                                  ),
                                  delegate: SliverChildBuilderDelegate(
                                    (context, index) {
                                      final card = cards[index];
                                      final template =
                                          templates[card.cardTemplateId];
                                      return CardTile(
                                        card: card,
                                        template: template,
                                        onTap: () {
                                          Navigator.of(context).push(
                                            MaterialPageRoute(
                                              builder: (_) => CardDetailScreen(
                                                card: card,
                                                template: template,
                                              ),
                                            ),
                                          );
                                        },
                                      );
                                    },
                                    childCount: cards.length,
                                  ),
                                ),
                              ),
                              if (isLoadingMore)
                                const SliverToBoxAdapter(
                                  child: Padding(
                                    padding: EdgeInsets.all(16),
                                    child: Center(
                                      child: CircularProgressIndicator(),
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
