import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import 'battle_provider.dart';

class BattleScreen extends ConsumerStatefulWidget {
  final BattleResult result;

  const BattleScreen({super.key, required this.result});

  @override
  ConsumerState<BattleScreen> createState() => _BattleScreenState();
}

class _BattleScreenState extends ConsumerState<BattleScreen>
    with TickerProviderStateMixin {
  int _currentRound = -1;
  bool _showFinalResult = false;
  late AnimationController _slideController;
  late AnimationController _clashController;
  late Animation<Offset> _p1SlideAnim;
  late Animation<Offset> _p2SlideAnim;
  late Animation<double> _clashScaleAnim;

  @override
  void initState() {
    super.initState();
    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _clashController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _p1SlideAnim = Tween<Offset>(
      begin: const Offset(-2, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOutBack,
    ));

    _p2SlideAnim = Tween<Offset>(
      begin: const Offset(2, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOutBack,
    ));

    _clashScaleAnim = Tween<double>(begin: 0, end: 1.5).animate(
      CurvedAnimation(parent: _clashController, curve: Curves.elasticOut),
    );

    if (widget.result.status == 'completed' && widget.result.rounds.isNotEmpty) {
      _startBattleAnimation();
    } else {
      _showFinalResult = true;
    }
  }

  Future<void> _startBattleAnimation() async {
    for (int i = 0; i < widget.result.rounds.length; i++) {
      if (!mounted) return;
      _slideController.reset();
      _clashController.reset();

      setState(() => _currentRound = i);

      await _slideController.forward();
      await Future.delayed(const Duration(milliseconds: 200));
      await _clashController.forward();
      await Future.delayed(const Duration(milliseconds: 800));
    }

    if (mounted) {
      setState(() => _showFinalResult = true);
    }
  }

  @override
  void dispose() {
    _slideController.dispose();
    _clashController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final result = widget.result;

    if (result.status == 'matching') {
      return Scaffold(
        appBar: AppBar(title: const Text('Battle')),
        body: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: AppColors.primary),
              SizedBox(height: 16),
              Text(
                'Searching for opponent...',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'You will be matched when an opponent is found.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Battle')),
      body: Column(
        children: [
          // Round indicator
          if (_currentRound >= 0 && !_showFinalResult)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Round ${_currentRound + 1} of ${result.rounds.length}',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          // Battle animation area
          if (_currentRound >= 0 &&
              _currentRound < result.rounds.length &&
              !_showFinalResult)
            Expanded(
              child: _buildRoundAnimation(result.rounds[_currentRound]),
            ),
          // Final results
          if (_showFinalResult) Expanded(child: _buildResults(result)),
        ],
      ),
    );
  }

  Widget _buildRoundAnimation(Map<String, dynamic> round) {
    final p1Power = (round['p1EffectivePower'] as num?)?.toDouble() ?? 0;
    final p2Power = (round['p2EffectivePower'] as num?)?.toDouble() ?? 0;
    final winner = round['winner'] as String? ?? 'draw';
    final p1Card = round['p1Card'] as Map<String, dynamic>?;
    final p2Card = round['p2Card'] as Map<String, dynamic>?;
    final p1Category = p1Card?['category'] as String? ?? '';
    final p2Category = p2Card?['category'] as String? ?? '';

    // Determine type advantage
    const typeAdvantage = {
      'monster': 'spell',
      'spell': 'hero',
      'hero': 'monster',
    };
    final p1HasAdvantage = typeAdvantage[p1Category] == p2Category;
    final p2HasAdvantage = typeAdvantage[p2Category] == p1Category;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Type advantage indicator
          if (p1HasAdvantage || p2HasAdvantage)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: AppColors.secondary.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                p1HasAdvantage
                    ? 'Player 1 has type advantage! (+30%)'
                    : 'Opponent has type advantage! (+30%)',
                style: const TextStyle(
                  color: AppColors.secondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Player 1 card
              SlideTransition(
                position: _p1SlideAnim,
                child: _BattleCard(
                  label: 'You',
                  power: p1Power,
                  category: p1Category,
                  isWinner: winner == 'player1',
                  hasAdvantage: p1HasAdvantage,
                ),
              ),
              // Clash effect
              ScaleTransition(
                scale: _clashScaleAnim,
                child: const Icon(
                  Icons.flash_on,
                  color: AppColors.secondary,
                  size: 48,
                ),
              ),
              // Player 2 card
              SlideTransition(
                position: _p2SlideAnim,
                child: _BattleCard(
                  label: 'Opponent',
                  power: p2Power,
                  category: p2Category,
                  isWinner: winner == 'player2',
                  hasAdvantage: p2HasAdvantage,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          // Round result
          AnimatedBuilder(
            animation: _clashController,
            builder: (context, child) {
              if (_clashController.value < 0.5) return const SizedBox.shrink();
              return Text(
                winner == 'player1'
                    ? 'You win this round!'
                    : winner == 'player2'
                        ? 'Opponent wins this round!'
                        : 'Draw!',
                style: TextStyle(
                  color: winner == 'player1'
                      ? AppColors.success
                      : winner == 'player2'
                          ? AppColors.error
                          : AppColors.textSecondary,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildResults(BattleResult result) {
    final isWinner = result.winnerId != null;
    final myRewards = result.rewards[result.winnerId] as Map<String, dynamic>?;

    int p1Wins = 0;
    int p2Wins = 0;
    for (final round in result.rounds) {
      final winner = round['winner'] as String? ?? '';
      if (winner == 'player1') p1Wins++;
      if (winner == 'player2') p2Wins++;
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          // Winner banner
          Icon(
            p1Wins > p2Wins ? Icons.emoji_events : Icons.sentiment_dissatisfied,
            color: p1Wins > p2Wins ? AppColors.secondary : AppColors.textSecondary,
            size: 64,
          ),
          const SizedBox(height: 12),
          Text(
            p1Wins > p2Wins ? 'Victory!' : p2Wins > p1Wins ? 'Defeat' : 'Draw',
            style: TextStyle(
              color: p1Wins > p2Wins ? AppColors.secondary : AppColors.textSecondary,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$p1Wins - $p2Wins',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 20,
            ),
          ),
          const SizedBox(height: 24),
          // Round breakdown
          ...result.rounds.asMap().entries.map((entry) {
            final i = entry.key;
            final round = entry.value;
            final winner = round['winner'] as String? ?? 'draw';
            final p1Power = (round['p1EffectivePower'] as num?)?.toDouble() ?? 0;
            final p2Power = (round['p2EffectivePower'] as num?)?.toDouble() ?? 0;

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: winner == 'player1'
                      ? AppColors.success.withValues(alpha: 0.5)
                      : winner == 'player2'
                          ? AppColors.error.withValues(alpha: 0.5)
                          : AppColors.textSecondary.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  Text(
                    'R${i + 1}',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${p1Power.round()}',
                    style: TextStyle(
                      color: winner == 'player1'
                          ? AppColors.success
                          : AppColors.textPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      'vs',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                  Text(
                    '${p2Power.round()}',
                    style: TextStyle(
                      color: winner == 'player2'
                          ? AppColors.error
                          : AppColors.textPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    winner == 'player1'
                        ? Icons.check_circle
                        : winner == 'player2'
                            ? Icons.cancel
                            : Icons.remove_circle_outline,
                    color: winner == 'player1'
                        ? AppColors.success
                        : winner == 'player2'
                            ? AppColors.error
                            : AppColors.textSecondary,
                    size: 20,
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 24),
          // Rewards
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.secondary.withValues(alpha: 0.3)),
            ),
            child: Column(
              children: [
                const Text(
                  'Rewards',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.monetization_on,
                        color: AppColors.secondary, size: 20),
                    const SizedBox(width: 4),
                    Text(
                      p1Wins > p2Wins ? '+100 coins' : '+20 coins',
                      style: const TextStyle(
                        color: AppColors.secondary,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Icon(Icons.military_tech,
                        color: AppColors.primary, size: 20),
                    const SizedBox(width: 4),
                    Text(
                      p1Wins > p2Wins ? '+10 rank points' : '+2 rank points',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 48),
            ),
            child: const Text(
              'Back to Deck Select',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}

class _BattleCard extends StatelessWidget {
  final String label;
  final double power;
  final String category;
  final bool isWinner;
  final bool hasAdvantage;

  const _BattleCard({
    required this.label,
    required this.power,
    required this.category,
    required this.isWinner,
    required this.hasAdvantage,
  });

  IconData get _categoryIcon {
    switch (category) {
      case 'monster':
        return Icons.pets;
      case 'spell':
        return Icons.auto_fix_high;
      case 'hero':
        return Icons.shield;
      default:
        return Icons.style;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 120,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isWinner
            ? AppColors.success.withValues(alpha: 0.15)
            : AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isWinner ? AppColors.success : AppColors.textSecondary,
          width: isWinner ? 2 : 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 8),
          Icon(_categoryIcon, color: AppColors.primary, size: 32),
          if (category.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              category,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 11,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.flash_on, color: AppColors.secondary, size: 16),
              Text(
                power.round().toString(),
                style: const TextStyle(
                  color: AppColors.secondary,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (hasAdvantage)
                const Text(
                  ' +30%',
                  style: TextStyle(
                    color: AppColors.success,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
