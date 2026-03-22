import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../pack_provider.dart';

class CardReveal extends StatefulWidget {
  const CardReveal({
    super.key,
    required this.card,
    this.autoFlip = false,
    this.flipDelay = Duration.zero,
  });

  final OpenedCard card;
  final bool autoFlip;
  final Duration flipDelay;

  @override
  State<CardReveal> createState() => _CardRevealState();
}

class _CardRevealState extends State<CardReveal>
    with TickerProviderStateMixin {
  late final AnimationController _flipController;
  late final Animation<double> _flipAnimation;
  late final AnimationController _glowController;
  late final Animation<double> _glowAnimation;
  late final AnimationController _scaleController;
  late final Animation<double> _scaleAnimation;

  bool _isFlipped = false;

  @override
  void initState() {
    super.initState();

    // Flip animation
    _flipController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _flipAnimation = Tween<double>(begin: 0, end: math.pi).animate(
      CurvedAnimation(parent: _flipController, curve: Curves.easeInOutBack),
    );

    // Glow pulse animation (for VIP, Diamond, Legendary)
    _glowController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _glowAnimation = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _glowController, curve: Curves.easeInOut),
    );

    // Scale pulse for legendary
    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.easeInOut),
    );

    if (widget.autoFlip) {
      Future.delayed(widget.flipDelay, () {
        if (mounted) flip();
      });
    }
  }

  @override
  void dispose() {
    _flipController.dispose();
    _glowController.dispose();
    _scaleController.dispose();
    super.dispose();
  }

  void flip() {
    if (_isFlipped) return;
    _isFlipped = true;
    _flipController.forward().then((_) {
      _startRarityEffects();
    });
  }

  void _startRarityEffects() {
    final rarity = widget.card.rarity;
    if (rarity == 'vip' || rarity == 'diamond' || rarity == 'legendary') {
      _glowController.repeat(reverse: true);
    }
    if (rarity == 'legendary') {
      _scaleController.repeat(reverse: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _isFlipped ? null : flip,
      child: AnimatedBuilder(
        animation: Listenable.merge([
          _flipAnimation,
          _glowAnimation,
          _scaleAnimation,
        ]),
        builder: (context, child) {
          final angle = _flipAnimation.value;
          final showFront = angle > math.pi / 2;
          final scale =
              widget.card.rarity == 'legendary' && _isFlipped
                  ? _scaleAnimation.value
                  : 1.0;

          return Transform.scale(
            scale: scale,
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.001)
                ..rotateY(angle),
              child: showFront
                  ? Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.identity()..rotateY(math.pi),
                      child: _buildFront(),
                    )
                  : _buildBack(),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBack() {
    return Container(
      width: 140,
      height: 200,
      decoration: BoxDecoration(
        color: const Color(0xFF0A1520),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.textSecondary.withValues(alpha: 0.3)),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.auto_awesome,
              color: AppColors.primary.withValues(alpha: 0.5),
              size: 40,
            ),
            const SizedBox(height: 8),
            Text(
              '?',
              style: TextStyle(
                color: AppColors.textSecondary.withValues(alpha: 0.5),
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFront() {
    final rarityColor = AppColors.rarityColor(widget.card.rarity);
    final glowOpacity =
        _glowController.isAnimating ? _glowAnimation.value : 0.0;

    return Container(
      width: 140,
      height: 200,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: rarityColor, width: 2),
        boxShadow: _buildGlow(rarityColor, glowOpacity),
      ),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            // Card image area
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: widget.card.imageUrl.isNotEmpty
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          widget.card.imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              _buildPlaceholderArt(rarityColor),
                        ),
                      )
                    : _buildPlaceholderArt(rarityColor),
              ),
            ),
            const SizedBox(height: 6),
            // Name
            Text(
              widget.card.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 2),
            // Rarity + power
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  widget.card.rarity.toUpperCase(),
                  style: TextStyle(
                    color: rarityColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.bolt, size: 12, color: AppColors.secondary),
                    Text(
                      widget.card.power.toStringAsFixed(0),
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaceholderArt(Color color) {
    return Center(
      child: Icon(Icons.auto_awesome, color: color.withValues(alpha: 0.6), size: 36),
    );
  }

  List<BoxShadow> _buildGlow(Color color, double opacity) {
    final rarity = widget.card.rarity;
    if (rarity == 'common') return [];

    if (rarity == 'legendary') {
      // Golden glow
      return [
        BoxShadow(
          color: const Color(0xFFFFD54F).withValues(alpha: opacity * 0.6),
          blurRadius: 20,
          spreadRadius: 4,
        ),
        BoxShadow(
          color: const Color(0xFFFFD54F).withValues(alpha: opacity * 0.3),
          blurRadius: 40,
          spreadRadius: 8,
        ),
      ];
    }

    if (rarity == 'diamond') {
      // Purple rays
      return [
        BoxShadow(
          color: const Color(0xFFE040FB).withValues(alpha: opacity * 0.5),
          blurRadius: 16,
          spreadRadius: 3,
        ),
        BoxShadow(
          color: const Color(0xFFE040FB).withValues(alpha: opacity * 0.2),
          blurRadius: 32,
          spreadRadius: 6,
        ),
      ];
    }

    // VIP: blue glow
    return [
      BoxShadow(
        color: const Color(0xFF4FC3F7).withValues(alpha: opacity * 0.4),
        blurRadius: 12,
        spreadRadius: 2,
      ),
    ];
  }
}
