import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../shared/models/pack_model.dart';
import '../home/home_provider.dart';
import 'pack_opening_screen.dart';
import 'pack_provider.dart';
import 'widgets/pack_card.dart';

class PackStoreScreen extends ConsumerWidget {
  const PackStoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final packsAsync = ref.watch(packsStreamProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Pack Store',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: packsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Text(
            'Failed to load packs',
            style: TextStyle(color: AppColors.error),
          ),
        ),
        data: (packs) {
          final user = ref.watch(userStreamProvider).valueOrNull;
          final pityCounter = user?.packPityCounter ?? 0;
          return _PackStoreBody(packs: packs, pityCounter: pityCounter);
        },
      ),
    );
  }
}

class _PackStoreBody extends StatelessWidget {
  const _PackStoreBody({required this.packs, required this.pityCounter});
  final List<PackModel> packs;
  final int pityCounter;

  @override
  Widget build(BuildContext context) {
    final eventPacks = packs.where((p) => p.type == 'event').toList();
    final standardPacks =
        packs.where((p) => p.type != 'event').toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Pity progress bar
        _PityProgressBar(counter: pityCounter),
        const SizedBox(height: 16),
        // Event packs highlighted at top
        if (eventPacks.isNotEmpty) ...[
          const Text(
            'Limited Event',
            style: TextStyle(
              color: AppColors.secondary,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          for (final pack in eventPacks) ...[
            SizedBox(
              height: 180,
              child: PackCard(
                pack: pack,
                onOpen: () => _openPack(context, pack),
              ),
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 16),
        ],
        // Standard + Premium grid
        if (standardPacks.isNotEmpty) ...[
          const Text(
            'Packs',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 0.85,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemCount: standardPacks.length,
            itemBuilder: (context, index) {
              final pack = standardPacks[index];
              return PackCard(
                pack: pack,
                onOpen: () => _openPack(context, pack),
              );
            },
          ),
        ],
        const SizedBox(height: 24),
        // Expandable drop rates
        const _DropRatesSection(),
      ],
    );
  }

  void _openPack(BuildContext context, PackModel pack) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PackOpeningScreen(packId: pack.id),
      ),
    );
  }
}

class _PityProgressBar extends StatelessWidget {
  const _PityProgressBar({required this.counter});
  final int counter;

  @override
  Widget build(BuildContext context) {
    final progress = (counter / 100).clamp(0.0, 1.0);
    final isClose = counter >= 90;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isClose
              ? AppColors.legendary.withValues(alpha: 0.5)
              : AppColors.textSecondary.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.auto_awesome,
                color: isClose ? AppColors.legendary : AppColors.textSecondary,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                'Legendary Pity: $counter/100',
                style: TextStyle(
                  color: isClose ? AppColors.legendary : AppColors.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              if (isClose)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.legendary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Boosted!',
                    style: TextStyle(
                      color: AppColors.legendary,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: AppColors.primary.withValues(alpha: 0.1),
              valueColor: AlwaysStoppedAnimation(
                isClose ? AppColors.legendary : AppColors.primary,
              ),
              minHeight: 8,
            ),
          ),
          if (isClose) ...[
            const SizedBox(height: 6),
            Text(
              counter >= 100
                  ? 'Next pack guarantees a Legendary!'
                  : 'Legendary rate boosted! ${100 - counter} packs to guarantee.',
              style: const TextStyle(
                color: AppColors.legendary,
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DropRatesSection extends StatefulWidget {
  const _DropRatesSection();

  @override
  State<_DropRatesSection> createState() => _DropRatesSectionState();
}

class _DropRatesSectionState extends State<_DropRatesSection> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () => setState(() => _expanded = !_expanded),
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                const Icon(Icons.info_outline,
                    size: 18, color: AppColors.textSecondary),
                const SizedBox(width: 8),
                const Text(
                  'Drop Rates',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                Icon(
                  _expanded
                      ? Icons.keyboard_arrow_up
                      : Icons.keyboard_arrow_down,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
        if (_expanded)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _rateRow('Standard Pack', {
                  'Common': '70%',
                  'VIP': '20%',
                  'Diamond': '9%',
                  'Legendary': '1%',
                }),
                const SizedBox(height: 12),
                _rateRow('Premium Pack', {
                  'Common': '50%',
                  'VIP': '30%',
                  'Diamond': '15%',
                  'Legendary': '5%',
                }),
                const SizedBox(height: 12),
                _rateRow('Event Pack', {
                  'Common': '40%',
                  'VIP': '35%',
                  'Diamond': '20%',
                  'Legendary': '5%',
                }),
              ],
            ),
          ),
      ],
    );
  }

  Widget _rateRow(String packName, Map<String, String> rates) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          packName,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 12,
          runSpacing: 4,
          children: rates.entries.map((e) {
            final color = AppColors.rarityColor(e.key.toLowerCase());
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  '${e.key}: ${e.value}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ],
    );
  }
}
