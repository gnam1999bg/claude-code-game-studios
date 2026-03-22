import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../upgrade_provider.dart';

class UpgradeAnimationOverlay extends StatefulWidget {
  final UpgradeResultType resultType;
  final String? newRarity;
  final VoidCallback onComplete;

  const UpgradeAnimationOverlay({
    super.key,
    required this.resultType,
    this.newRarity,
    required this.onComplete,
  });

  @override
  State<UpgradeAnimationOverlay> createState() =>
      _UpgradeAnimationOverlayState();
}

class _UpgradeAnimationOverlayState extends State<UpgradeAnimationOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _mainController;
  late final AnimationController _particleController;

  // Shared
  late final Animation<double> _overlayFade;

  // Success animations
  late final Animation<double> _glowScale;
  late final Animation<double> _textScale;
  late final Animation<double> _particleSpread;

  // Fail animations
  late final Animation<double> _shakeX;
  late final Animation<double> _flashOpacity;

  // Downgrade animations
  late final Animation<double> _fallY;
  late final Animation<double> _crackOpacity;

  // Protected animations
  late final Animation<double> _shieldScale;
  late final Animation<double> _shieldOpacity;

  @override
  void initState() {
    super.initState();

    final duration = _getDuration();
    _mainController = AnimationController(vsync: this, duration: duration);
    _particleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _overlayFade = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0, 0.2, curve: Curves.easeIn),
      ),
    );

    _setupAnimations();

    _mainController.forward().then((_) {
      Future.delayed(const Duration(milliseconds: 300), widget.onComplete);
    });

    if (widget.resultType == UpgradeResultType.success) {
      _particleController.repeat();
    }
  }

  Duration _getDuration() {
    switch (widget.resultType) {
      case UpgradeResultType.success:
        return const Duration(milliseconds: 1500);
      case UpgradeResultType.fail:
        return const Duration(milliseconds: 1000);
      case UpgradeResultType.downgrade:
        return const Duration(milliseconds: 1200);
      case UpgradeResultType.protected:
        return const Duration(milliseconds: 1500);
    }
  }

  void _setupAnimations() {
    // Success
    _glowScale = Tween<double>(begin: 0.5, end: 1.5).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.1, 0.6, curve: Curves.easeOutBack),
      ),
    );
    _textScale = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.4, 0.8, curve: Curves.elasticOut),
      ),
    );
    _particleSpread = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.2, 0.8, curve: Curves.easeOut),
      ),
    );

    // Fail (shake)
    _shakeX = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0, end: 15), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 15, end: -15), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -15, end: 12), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 12, end: -12), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -12, end: 8), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 8, end: -8), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -8, end: 0), weight: 1),
    ]).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.1, 0.7),
      ),
    );
    _flashOpacity = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0, end: 0.4), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 0.4, end: 0), weight: 2),
    ]).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.05, 0.5),
      ),
    );

    // Downgrade
    _fallY = Tween<double>(begin: 0, end: 30).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.3, 0.8, curve: Curves.easeInQuad),
      ),
    );
    _crackOpacity = Tween<double>(begin: 0, end: 0.6).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.1, 0.5, curve: Curves.easeIn),
      ),
    );

    // Protected
    _shieldScale = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.4, 0.7, curve: Curves.elasticOut),
      ),
    );
    _shieldOpacity = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.35, 0.55, curve: Curves.easeIn),
      ),
    );
  }

  @override
  void dispose() {
    _mainController.dispose();
    _particleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_mainController, _particleController]),
      builder: (context, _) {
        return GestureDetector(
          onTap: () {
            _mainController.stop();
            _particleController.stop();
            widget.onComplete();
          },
          child: Container(
            color: Colors.black.withValues(alpha: _overlayFade.value * 0.7),
            child: Center(
              child: _buildContent(),
            ),
          ),
        );
      },
    );
  }

  Widget _buildContent() {
    switch (widget.resultType) {
      case UpgradeResultType.success:
        return _buildSuccess();
      case UpgradeResultType.fail:
        return _buildFail();
      case UpgradeResultType.downgrade:
        return _buildDowngrade();
      case UpgradeResultType.protected:
        return _buildProtected();
    }
  }

  Widget _buildSuccess() {
    final rarityColor = widget.newRarity != null
        ? AppColors.rarityColor(widget.newRarity!)
        : AppColors.legendary;

    return Stack(
      alignment: Alignment.center,
      children: [
        // Glow ring
        Transform.scale(
          scale: _glowScale.value,
          child: Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: rarityColor.withValues(alpha: 0.6),
                  blurRadius: 60 * _glowScale.value,
                  spreadRadius: 20 * _glowScale.value,
                ),
              ],
            ),
          ),
        ),
        // Particles
        ..._buildParticles(rarityColor),
        // Rarity text animating up
        Transform.translate(
          offset: Offset(0, 20 * (1 - _textScale.value)),
          child: Transform.scale(
            scale: _textScale.value,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'SUCCESS!',
                  style: TextStyle(
                    color: rarityColor,
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 4,
                    shadows: [
                      Shadow(
                        color: rarityColor.withValues(alpha: 0.8),
                        blurRadius: 20,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                if (widget.newRarity != null)
                  Text(
                    widget.newRarity!.toUpperCase(),
                    style: TextStyle(
                      color: rarityColor,
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 2,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _buildParticles(Color color) {
    final particles = <Widget>[];
    final random = math.Random(42);
    for (int i = 0; i < 12; i++) {
      final angle = (i / 12) * 2 * math.pi;
      final distance = 80 + random.nextDouble() * 60;
      final size = 4.0 + random.nextDouble() * 6;
      particles.add(
        Transform.translate(
          offset: Offset(
            math.cos(angle) * distance * _particleSpread.value,
            math.sin(angle) * distance * _particleSpread.value,
          ),
          child: Opacity(
            opacity: (1 - _particleSpread.value).clamp(0.0, 1.0),
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.6),
                    blurRadius: 8,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return particles;
  }

  Widget _buildFail() {
    return Transform.translate(
      offset: Offset(_shakeX.value, 0),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Red flash
          Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.error.withValues(alpha: _flashOpacity.value),
            ),
          ),
          // Text
          Transform.scale(
            scale: _textScale.value,
            child: Text(
              'FAILED',
              style: TextStyle(
                color: AppColors.error,
                fontSize: 36,
                fontWeight: FontWeight.bold,
                letterSpacing: 4,
                shadows: [
                  Shadow(
                    color: AppColors.error.withValues(alpha: 0.8),
                    blurRadius: 20,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDowngrade() {
    return Transform.translate(
      offset: Offset(_shakeX.value, _fallY.value),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Crack effect overlay
          Opacity(
            opacity: _crackOpacity.value,
            child: CustomPaint(
              size: const Size(200, 200),
              painter: _CrackPainter(),
            ),
          ),
          // Red flash
          Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.error.withValues(alpha: _flashOpacity.value),
            ),
          ),
          // Text
          Transform.scale(
            scale: _textScale.value,
            child: Text(
              'DOWNGRADED!',
              style: TextStyle(
                color: AppColors.error,
                fontSize: 32,
                fontWeight: FontWeight.bold,
                letterSpacing: 3,
                shadows: [
                  Shadow(
                    color: AppColors.error.withValues(alpha: 0.8),
                    blurRadius: 20,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProtected() {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Initial shake + red flash (reuses fail start)
        Transform.translate(
          offset: Offset(_shakeX.value, 0),
          child: Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.error.withValues(alpha: _flashOpacity.value),
            ),
          ),
        ),
        // Golden shield
        Opacity(
          opacity: _shieldOpacity.value,
          child: Transform.scale(
            scale: _shieldScale.value,
            child: Icon(
              Icons.shield,
              size: 100,
              color: AppColors.legendary,
              shadows: [
                Shadow(
                  color: AppColors.legendary.withValues(alpha: 0.8),
                  blurRadius: 30,
                ),
              ],
            ),
          ),
        ),
        // Text
        Transform.scale(
          scale: _textScale.value,
          child: Padding(
            padding: const EdgeInsets.only(top: 130),
            child: Text(
              'PROTECTED!',
              style: TextStyle(
                color: AppColors.legendary,
                fontSize: 32,
                fontWeight: FontWeight.bold,
                letterSpacing: 3,
                shadows: [
                  Shadow(
                    color: AppColors.legendary.withValues(alpha: 0.8),
                    blurRadius: 20,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CrackPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF333333)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final cx = size.width / 2;
    final cy = size.height / 2;

    // Main crack lines radiating from center
    final paths = [
      [Offset(cx, cy), Offset(cx - 30, cy - 50), Offset(cx - 45, cy - 80)],
      [Offset(cx, cy), Offset(cx + 25, cy - 40), Offset(cx + 50, cy - 70)],
      [Offset(cx, cy), Offset(cx + 35, cy + 30), Offset(cx + 55, cy + 60)],
      [Offset(cx, cy), Offset(cx - 20, cy + 45), Offset(cx - 40, cy + 75)],
    ];

    for (final points in paths) {
      final path = Path()..moveTo(points[0].dx, points[0].dy);
      for (int i = 1; i < points.length; i++) {
        path.lineTo(points[i].dx, points[i].dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
