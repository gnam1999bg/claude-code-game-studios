import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../shared/models/trade_model.dart';
import '../../shared/providers/firebase_providers.dart';
import 'create_trade_screen.dart';
import 'trading_provider.dart';

class TradingScreen extends ConsumerWidget {
  const TradingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tradesAsync = ref.watch(pendingTradesProvider);
    final currentUser = ref.watch(authStateProvider).valueOrNull;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Trading'),
      ),
      body: tradesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Text('Error: $e',
              style: const TextStyle(color: AppColors.error)),
        ),
        data: (trades) {
          if (trades.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'No pending trades.\nTap + to create a new trade offer.',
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
            itemCount: trades.length,
            itemBuilder: (context, index) {
              return _TradeOfferTile(
                trade: trades[index],
                currentUserId: currentUser?.uid ?? '',
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const CreateTradeScreen()),
          );
        },
        icon: const Icon(Icons.swap_horiz),
        label: const Text('New Trade'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.black,
      ),
    );
  }
}

class _TradeOfferTile extends ConsumerWidget {
  final TradeOfferModel trade;
  final String currentUserId;

  const _TradeOfferTile({
    required this.trade,
    required this.currentUserId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSender = trade.senderId == currentUserId;
    final otherName = isSender ? trade.receiverName : trade.senderName;
    final isExpired = trade.isExpired;

    return Card(
      color: AppColors.surface,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isSender ? Icons.arrow_forward : Icons.arrow_back,
                  color: isSender ? AppColors.primary : AppColors.secondary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isSender ? 'Sent to $otherName' : 'From $otherName',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (isExpired)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'EXPIRED',
                      style: TextStyle(
                        color: AppColors.error,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Offering: ${trade.senderCardIds.length} card(s)',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
            Text(
              'Requesting: ${trade.receiverCardIds.length} card(s)',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 8),

            // Actions
            if (!isExpired)
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (isSender)
                    TextButton(
                      onPressed: () => _cancel(context, ref),
                      child: const Text('Cancel',
                          style: TextStyle(color: AppColors.error)),
                    ),
                  if (!isSender) ...[
                    TextButton(
                      onPressed: () => _respond(context, ref, false),
                      child: const Text('Reject',
                          style: TextStyle(color: AppColors.error)),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: () => _respond(context, ref, true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.black,
                      ),
                      child: const Text('Accept'),
                    ),
                  ],
                ],
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _respond(
      BuildContext context, WidgetRef ref, bool accept) async {
    try {
      await ref.read(tradingActionsProvider).respond(trade.id, accept);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(accept ? 'Trade accepted!' : 'Trade rejected.')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed: $e')),
        );
      }
    }
  }

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(tradingActionsProvider).cancel(trade.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Trade cancelled.')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed: $e')),
        );
      }
    }
  }
}
