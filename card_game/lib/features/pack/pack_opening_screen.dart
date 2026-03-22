import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import 'pack_provider.dart';
import 'widgets/card_reveal.dart';

class PackOpeningScreen extends ConsumerStatefulWidget {
  const PackOpeningScreen({super.key, required this.packId});
  final String packId;

  @override
  ConsumerState<PackOpeningScreen> createState() => _PackOpeningScreenState();
}

class _PackOpeningScreenState extends ConsumerState<PackOpeningScreen>
    with TickerProviderStateMixin {
  late final AnimationController _shakeController;
  late final Animation<double> _shakeAnimation;
  late final AnimationController _breakController;
  late final Animation<double> _breakAnimation;

  _Phase _phase = _Phase.waiting;
  int _revealedCount = 0;

  @override
  void initState() {
    super.initState();

    // Subtle shake animation for "tap to open"
    _shakeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    )..repeat(reverse: true);
    _shakeAnimation = Tween<double>(begin: -3, end: 3).animate(
      CurvedAnimation(parent: _shakeController, curve: Curves.easeInOut),
    );

    // Pack break animation
    _breakController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _breakAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _breakController, curve: Curves.easeIn),
    );
  }

  @override
  void dispose() {
    _shakeController.dispose();
    _breakController.dispose();
    ref.read(packOpeningProvider.notifier).reset();
    super.dispose();
  }

  void _onTapOpen() {
    if (_phase != _Phase.waiting) return;
    setState(() => _phase = _Phase.opening);

    ref.read(packOpeningProvider.notifier).openPack(widget.packId);
  }

  void _onPackResult(PackOpeningState state) {
    if (state.error != null && _phase == _Phase.opening) {
      setState(() => _phase = _Phase.waiting);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(state.error!),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (state.openedCards.isNotEmpty && _phase == _Phase.opening) {
      _breakController.forward().then((_) {
        _shakeController.stop();
        setState(() {
          _phase = _Phase.revealing;
          _revealedCount = 0;
        });
        _revealCardsSequentially();
      });
    }
  }

  void _revealCardsSequentially() async {
    final cards = ref.read(packOpeningProvider).openedCards;
    for (var i = 0; i < cards.length; i++) {
      if (!mounted) return;
      await Future.delayed(const Duration(milliseconds: 400));
      if (!mounted) return;
      setState(() => _revealedCount = i + 1);
    }
    // Wait for last card animation then show results
    await Future.delayed(const Duration(milliseconds: 800));
    if (mounted) {
      setState(() => _phase = _Phase.results);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<PackOpeningState>(packOpeningProvider, (prev, next) {
      _onPackResult(next);
    });

    final state = ref.watch(packOpeningProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: switch (_phase) {
          _Phase.waiting || _Phase.opening => _buildWaitingPhase(state),
          _Phase.revealing => _buildRevealPhase(state),
          _Phase.results => _buildResultsPhase(state),
        },
      ),
    );
  }

  Widget _buildWaitingPhase(PackOpeningState state) {
    return GestureDetector(
      onTap: _onTapOpen,
      behavior: HitTestBehavior.opaque,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _shakeAnimation,
              builder: (context, child) {
                final breakScale =
                    _breakController.isAnimating ? _breakAnimation.value : 1.0;
                return Transform.translate(
                  offset: Offset(
                    _phase == _Phase.waiting ? _shakeAnimation.value : 0,
                    0,
                  ),
                  child: Transform.scale(
                    scale: breakScale,
                    child: Opacity(
                      opacity: breakScale,
                      child: child,
                    ),
                  ),
                );
              },
              child: Container(
                width: 180,
                height: 240,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.primary, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.3),
                      blurRadius: 20,
                      spreadRadius: 4,
                    ),
                  ],
                ),
                child: const Center(
                  child: Icon(
                    Icons.card_giftcard,
                    size: 64,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            if (_phase == _Phase.waiting)
              const Text(
                'TAP TO OPEN',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 2,
                ),
              ),
            if (_phase == _Phase.opening)
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildRevealPhase(PackOpeningState state) {
    final cards = state.openedCards;
    return Center(
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 12,
        runSpacing: 12,
        children: [
          for (var i = 0; i < cards.length; i++)
            if (i < _revealedCount)
              CardReveal(
                card: cards[i],
                autoFlip: true,
                flipDelay: Duration.zero,
              )
            else
              // Placeholder for unrevealed
              Opacity(
                opacity: 0.3,
                child: Container(
                  width: 140,
                  height: 200,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.textSecondary.withValues(alpha: 0.2),
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }

  Widget _buildResultsPhase(PackOpeningState state) {
    final cards = state.openedCards;
    return Column(
      children: [
        const SizedBox(height: 16),
        const Text(
          'Your Cards',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              childAspectRatio: 0.65,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemCount: cards.length,
            itemBuilder: (context, index) {
              final card = cards[index];
              final sellPrice = quickSellPrices[card.rarity] ?? 50;
              return Column(
                children: [
                  Expanded(
                    child: CardReveal(
                      card: card,
                      autoFlip: true,
                    ),
                  ),
                  const SizedBox(height: 4),
                  // Individual quick sell button
                  SizedBox(
                    height: 24,
                    child: TextButton(
                      onPressed: () {
                        // TODO: call sellCard cloud function
                      },
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.monetization_on,
                            size: 12,
                            color: AppColors.secondary,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            '$sellPrice',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        // Bottom action buttons
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    // TODO: quick sell all commons
                  },
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.textSecondary),
                    foregroundColor: AppColors.textSecondary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('Quick Sell Commons'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('Keep All'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

enum _Phase { waiting, opening, revealing, results }
