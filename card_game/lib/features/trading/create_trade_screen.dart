import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../shared/models/card_model.dart';
import '../../shared/services/firestore_service.dart';
import '../collection/collection_provider.dart';
import 'trading_provider.dart';

class CreateTradeScreen extends ConsumerStatefulWidget {
  const CreateTradeScreen({super.key});

  @override
  ConsumerState<CreateTradeScreen> createState() => _CreateTradeScreenState();
}

class _CreateTradeScreenState extends ConsumerState<CreateTradeScreen> {
  final _searchController = TextEditingController();
  List<Map<String, dynamic>> _searchResults = [];
  String? _selectedReceiverId;
  String? _selectedReceiverName;
  final Set<String> _mySelectedCardIds = {};
  final Set<String> _theirSelectedCardIds = {};
  bool _loading = false;
  bool _searching = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final myCards = ref.watch(userCardsStreamProvider).valueOrNull ?? [];
    final unlockedCards = myCards.where((c) => !c.isLocked).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Trade'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Search player
            const Text(
              'Search Player',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Enter player name...',
                hintStyle: const TextStyle(color: AppColors.textSecondary),
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                suffixIcon: IconButton(
                  icon: _searching
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.search,
                          color: AppColors.textSecondary),
                  onPressed: _searchPlayers,
                ),
              ),
              style: const TextStyle(color: AppColors.textPrimary),
              onSubmitted: (_) => _searchPlayers(),
            ),

            // Search results
            if (_searchResults.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(top: 4),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: _searchResults.map((user) {
                    final isSelected = _selectedReceiverId == user['id'];
                    return ListTile(
                      dense: true,
                      selected: isSelected,
                      selectedTileColor:
                          AppColors.primary.withValues(alpha: 0.1),
                      title: Text(
                        user['displayName'] as String,
                        style: TextStyle(
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.textPrimary,
                        ),
                      ),
                      onTap: () {
                        setState(() {
                          _selectedReceiverId = user['id'] as String;
                          _selectedReceiverName =
                              user['displayName'] as String;
                          _searchResults = [];
                        });
                      },
                    );
                  }).toList(),
                ),
              ),

            if (_selectedReceiverName != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Trading with: $_selectedReceiverName',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],

            const SizedBox(height: 24),

            // My cards to offer
            const Text(
              'Your Cards to Offer',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 120,
              child: unlockedCards.isEmpty
                  ? const Center(
                      child: Text('No unlocked cards',
                          style:
                              TextStyle(color: AppColors.textSecondary)),
                    )
                  : ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: unlockedCards.length,
                      itemBuilder: (context, index) {
                        final card = unlockedCards[index];
                        final isSelected =
                            _mySelectedCardIds.contains(card.id);
                        return _CardChip(
                          card: card,
                          isSelected: isSelected,
                          onTap: () {
                            setState(() {
                              if (isSelected) {
                                _mySelectedCardIds.remove(card.id);
                              } else {
                                _mySelectedCardIds.add(card.id);
                              }
                            });
                          },
                        );
                      },
                    ),
            ),

            const SizedBox(height: 16),

            // Cards to request (IDs input for now)
            const Text(
              'Card IDs to Request',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Enter card IDs from the other player (comma-separated)',
              style:
                  TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 8),
            TextField(
              decoration: InputDecoration(
                hintText: 'card_id_1, card_id_2',
                hintStyle: const TextStyle(color: AppColors.textSecondary),
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              style: const TextStyle(color: AppColors.textPrimary),
              onChanged: (value) {
                setState(() {
                  _theirSelectedCardIds.clear();
                  _theirSelectedCardIds.addAll(
                    value
                        .split(',')
                        .map((e) => e.trim())
                        .where((e) => e.isNotEmpty),
                  );
                });
              },
            ),

            const SizedBox(height: 24),

            // Send offer button
            ElevatedButton(
              onPressed: _canSend ? (_loading ? null : _sendOffer) : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.black),
                    )
                  : const Text(
                      'Send Trade Offer',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  bool get _canSend =>
      _selectedReceiverId != null &&
      _mySelectedCardIds.isNotEmpty &&
      _theirSelectedCardIds.isNotEmpty;

  Future<void> _searchPlayers() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;

    setState(() => _searching = true);
    try {
      final results = await ref
          .read(firestoreServiceProvider)
          .searchUsers(query);
      setState(() => _searchResults = results);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Search failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<void> _sendOffer() async {
    setState(() => _loading = true);
    try {
      await ref.read(tradingActionsProvider).createOffer(
            _selectedReceiverId!,
            _mySelectedCardIds.toList(),
            _theirSelectedCardIds.toList(),
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Trade offer sent!')),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}

class _CardChip extends StatelessWidget {
  final CardModel card;
  final bool isSelected;
  final VoidCallback onTap;

  const _CardChip({
    required this.card,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final rarityColor = AppColors.rarityColor(card.rarity);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 80,
        margin: const EdgeInsets.only(right: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.2)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? AppColors.primary : rarityColor,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (isSelected)
              const Icon(Icons.check_circle,
                  color: AppColors.primary, size: 20),
            Icon(Icons.style, color: rarityColor, size: 24),
            const SizedBox(height: 4),
            Text(
              card.rarity.toUpperCase(),
              style: TextStyle(
                color: rarityColor,
                fontSize: 9,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              card.power.round().toString(),
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
