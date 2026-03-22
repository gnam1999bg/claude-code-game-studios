import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../shared/models/pack_model.dart';

class PackCard extends StatefulWidget {
  const PackCard({
    super.key,
    required this.pack,
    required this.onOpen,
  });

  final PackModel pack;
  final VoidCallback onOpen;

  @override
  State<PackCard> createState() => _PackCardState();
}

class _PackCardState extends State<PackCard> {
  Timer? _countdownTimer;
  Duration _remaining = Duration.zero;

  bool get _isEvent => widget.pack.type == 'event';

  @override
  void initState() {
    super.initState();
    if (_isEvent && widget.pack.availableUntil != null) {
      _updateRemaining();
      _countdownTimer =
          Timer.periodic(const Duration(seconds: 1), (_) => _updateRemaining());
    }
  }

  void _updateRemaining() {
    final until = widget.pack.availableUntil;
    if (until == null) return;
    final diff = until.difference(DateTime.now());
    setState(() {
      _remaining = diff.isNegative ? Duration.zero : diff;
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    if (d.inDays > 0) return '${d.inDays}d ${d.inHours.remainder(24)}h';
    if (d.inHours > 0) return '${d.inHours}h ${d.inMinutes.remainder(60)}m';
    return '${d.inMinutes}m ${d.inSeconds.remainder(60)}s';
  }

  @override
  Widget build(BuildContext context) {
    final isEvent = _isEvent;
    final borderColor = isEvent ? AppColors.secondary : AppColors.surface;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor, width: isEvent ? 2 : 1),
        boxShadow: isEvent
            ? [
                BoxShadow(
                  color: AppColors.secondary.withValues(alpha: 0.3),
                  blurRadius: 12,
                  spreadRadius: 1,
                )
              ]
            : null,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Name + type badge
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.pack.name,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                _TypeBadge(type: widget.pack.type),
              ],
            ),
            const SizedBox(height: 8),
            // Cards per pack
            Text(
              '${widget.pack.cardsPerPack} cards',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 8),
            // Countdown for event packs
            if (isEvent && widget.pack.availableUntil != null) ...[
              Row(
                children: [
                  const Icon(Icons.timer, size: 14, color: AppColors.secondary),
                  const SizedBox(width: 4),
                  Text(
                    _formatDuration(_remaining),
                    style: const TextStyle(
                      color: AppColors.secondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
            const Spacer(),
            // Price + open button
            Row(
              children: [
                _PriceDisplay(price: widget.pack.price),
                const Spacer(),
                SizedBox(
                  height: 36,
                  child: ElevatedButton(
                    onPressed: widget.onOpen,
                    child: const Text('Open'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeBadge extends StatelessWidget {
  const _TypeBadge({required this.type});
  final String type;

  @override
  Widget build(BuildContext context) {
    Color bg;
    switch (type) {
      case 'event':
        bg = AppColors.secondary;
        break;
      case 'premium':
        bg = AppColors.accent;
        break;
      default:
        bg = AppColors.textSecondary;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: bg, width: 1),
      ),
      child: Text(
        type[0].toUpperCase() + type.substring(1),
        style: TextStyle(color: bg, fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _PriceDisplay extends StatelessWidget {
  const _PriceDisplay({required this.price});
  final Map<String, dynamic> price;

  @override
  Widget build(BuildContext context) {
    final amount = price['amount'] as int? ?? 0;
    final currency = price['currency'] as String? ?? 'coins';
    final isCoins = currency == 'coins';

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          isCoins ? Icons.monetization_on : Icons.diamond,
          size: 18,
          color: isCoins ? AppColors.secondary : AppColors.accent,
        ),
        const SizedBox(width: 4),
        Text(
          amount.toString(),
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 15,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
