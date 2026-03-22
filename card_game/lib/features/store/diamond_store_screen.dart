import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import 'store_provider.dart';
import 'widgets/diamond_package_card.dart';

class DiamondStoreScreen extends ConsumerStatefulWidget {
  const DiamondStoreScreen({super.key});

  @override
  ConsumerState<DiamondStoreScreen> createState() => _DiamondStoreScreenState();
}

class _DiamondStoreScreenState extends ConsumerState<DiamondStoreScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _rainController;
  bool _showHistory = false;

  @override
  void initState() {
    super.initState();
    _rainController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
  }

  @override
  void dispose() {
    _rainController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final purchaseState = ref.watch(purchaseProvider);

    ref.listen<PurchaseState>(purchaseProvider, (prev, next) {
      if (next.status == PurchaseStatus.success) {
        _rainController.forward(from: 0);
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.diamond, color: AppColors.secondary),
            SizedBox(width: 8),
            Text('Diamond Store'),
          ],
        ),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.only(top: 16, bottom: 32),
            children: [
              // Package cards
              ...diamondProducts.map((product) => DiamondPackageCard(
                    product: product,
                    isPurchasing:
                        purchaseState.status == PurchaseStatus.purchasing,
                    onBuy: () => ref
                        .read(purchaseProvider.notifier)
                        .purchaseDiamonds(product.productId),
                  )),
              const SizedBox(height: 24),
              // Error message
              if (purchaseState.status == PurchaseStatus.error &&
                  purchaseState.error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.error),
                    ),
                    child: Text(
                      purchaseState.error!,
                      style: const TextStyle(color: AppColors.error),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              // Purchase history
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: InkWell(
                  onTap: () => setState(() => _showHistory = !_showHistory),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      children: [
                        const Icon(Icons.history,
                            color: AppColors.textSecondary, size: 20),
                        const SizedBox(width: 8),
                        const Text(
                          'Purchase History',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                        const Spacer(),
                        Icon(
                          _showHistory
                              ? Icons.expand_less
                              : Icons.expand_more,
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (_showHistory)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    'No purchases yet.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ),
            ],
          ),
          // Success overlay with diamond rain
          if (purchaseState.status == PurchaseStatus.success)
            _SuccessOverlay(
              diamonds: purchaseState.diamondsGranted ?? 0,
              controller: _rainController,
              onDismiss: () => ref.read(purchaseProvider.notifier).reset(),
            ),
        ],
      ),
    );
  }
}

class _SuccessOverlay extends AnimatedWidget {
  final int diamonds;
  final VoidCallback onDismiss;

  const _SuccessOverlay({
    required this.diamonds,
    required AnimationController controller,
    required this.onDismiss,
  }) : super(listenable: controller);

  @override
  Widget build(BuildContext context) {
    final animation = listenable as AnimationController;
    final size = MediaQuery.of(context).size;
    final random = Random(42);

    return GestureDetector(
      onTap: onDismiss,
      child: Container(
        color: Colors.black.withValues(alpha: 0.7),
        child: Stack(
          children: [
            // Diamond rain particles
            ...List.generate(20, (i) {
              final x = random.nextDouble() * size.width;
              final delay = random.nextDouble() * 0.5;
              final fallProgress =
                  ((animation.value - delay).clamp(0.0, 1.0)) * size.height;
              return Positioned(
                left: x,
                top: fallProgress - 40,
                child: Opacity(
                  opacity: (1 - animation.value).clamp(0.3, 1.0),
                  child: const Icon(
                    Icons.diamond,
                    color: AppColors.secondary,
                    size: 24,
                  ),
                ),
              );
            }),
            // Center text
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.diamond, color: AppColors.secondary, size: 64),
                  const SizedBox(height: 16),
                  Text(
                    '$diamonds Diamonds Added!',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: AppColors.secondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Tap to continue',
                    style: TextStyle(color: AppColors.textSecondary),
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
