import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../shared/models/card_model.dart';
import '../../shared/providers/firebase_providers.dart';
import '../../shared/providers/user_provider.dart';
import '../../shared/services/firestore_service.dart';
import '../auth/auth_provider.dart';

final _cardsProvider = StreamProvider<List<CardModel>>((ref) {
  final authState = ref.watch(authStateProvider);
  return authState.when(
    data: (user) {
      if (user == null) return Stream.value([]);
      return ref.watch(firestoreServiceProvider).getCardsStream(user.uid);
    },
    loading: () => Stream.value([]),
    error: (_, __) => Stream.value([]),
  );
});

const _rarityOrder = ['common', 'vip', 'diamond', 'legendary'];

String _highestRarity(List<CardModel> cards) {
  if (cards.isEmpty) return 'None';
  int highest = 0;
  for (final card in cards) {
    final idx = _rarityOrder.indexOf(card.rarity);
    if (idx > highest) highest = idx;
  }
  return _rarityOrder[highest];
}

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(userProvider);
    final cardsAsync = ref.watch(_cardsProvider);
    final firebaseUser = ref.watch(authStateProvider).valueOrNull;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Profile'),
        centerTitle: true,
      ),
      body: userAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (user) {
          if (user == null) {
            return const Center(child: Text('Not signed in'));
          }

          final cards = cardsAsync.valueOrNull ?? [];
          final totalPower =
              cards.fold<double>(0, (sum, c) => sum + c.power).round();
          final highest = _highestRarity(cards);

          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              children: [
                _buildAvatar(firebaseUser),
                const SizedBox(height: 16),
                Text(
                  user.displayName,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 24),
                const Divider(color: AppColors.textSecondary, height: 1),
                const SizedBox(height: 24),
                _SectionTitle(title: 'Stats'),
                const SizedBox(height: 12),
                _StatRow(label: 'Total Cards', value: '${cards.length}'),
                _StatRow(
                  label: 'Highest Rarity',
                  child: _RarityBadge(rarity: highest),
                ),
                _StatRow(label: 'Total Power', value: '$totalPower'),
                _StatRow(
                  label: 'Daily Reward Streak',
                  value: '${user.dailyRewardStreak} days',
                ),
                const SizedBox(height: 24),
                const Divider(color: AppColors.textSecondary, height: 1),
                const SizedBox(height: 24),
                _SectionTitle(title: 'Currency'),
                const SizedBox(height: 12),
                _CurrencyRow(
                  icon: Icons.monetization_on,
                  iconColor: AppColors.secondary,
                  label: 'Coins',
                  amount: user.coins,
                ),
                const SizedBox(height: 8),
                _CurrencyRow(
                  icon: Icons.diamond,
                  iconColor: AppColors.accent,
                  label: 'Diamonds',
                  amount: user.diamonds,
                ),
                const SizedBox(height: 48),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _confirmSignOut(context, ref),
                    icon: const Icon(Icons.logout, size: 20),
                    label: const Text('Sign Out'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.error,
                      side: const BorderSide(color: AppColors.error),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildAvatar(User? firebaseUser) {
    final photoUrl = firebaseUser?.photoURL;
    return CircleAvatar(
      radius: 48,
      backgroundColor: AppColors.surface,
      backgroundImage: photoUrl != null ? NetworkImage(photoUrl) : null,
      child: photoUrl == null
          ? const Icon(Icons.person, size: 48, color: AppColors.textSecondary)
          : null,
    );
  }

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Sign Out',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(authProvider).signOut();
    }
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  final String label;
  final String? value;
  final Widget? child;
  const _StatRow({required this.label, this.value, this.child});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 15,
              ),
            ),
            child ??
                Text(
                  value ?? '',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _RarityBadge extends StatelessWidget {
  final String rarity;
  const _RarityBadge({required this.rarity});

  @override
  Widget build(BuildContext context) {
    final color = AppColors.rarityColor(rarity.toLowerCase());
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color, width: 1),
      ),
      child: Text(
        rarity[0].toUpperCase() + rarity.substring(1),
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 13,
        ),
      ),
    );
  }
}

class _CurrencyRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final int amount;
  const _CurrencyRow({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.amount,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: iconColor, size: 24),
            const SizedBox(width: 12),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 15,
              ),
            ),
            const Spacer(),
            Text(
              '$amount',
              style: TextStyle(
                color: iconColor,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
