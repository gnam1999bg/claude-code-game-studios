import 'package:flutter/material.dart';

class CurrencyBar extends StatelessWidget {
  const CurrencyBar({
    super.key,
    required this.coins,
    required this.diamonds,
  });

  final int coins;
  final int diamonds;

  static const _goldColor = Color(0xFFFFD54F);
  static const _purpleColor = Color(0xFFE040FB);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _CurrencyChip(
          icon: Icons.monetization_on,
          iconColor: _goldColor,
          amount: coins,
        ),
        const SizedBox(width: 12),
        _CurrencyChip(
          icon: Icons.diamond,
          iconColor: _purpleColor,
          amount: diamonds,
        ),
      ],
    );
  }
}

class _CurrencyChip extends StatelessWidget {
  const _CurrencyChip({
    required this.icon,
    required this.iconColor,
    required this.amount,
  });

  final IconData icon;
  final Color iconColor;
  final int amount;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: iconColor, size: 20),
        const SizedBox(width: 4),
        Text(
          _formatAmount(amount),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  String _formatAmount(int value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}M';
    } else if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(1)}K';
    }
    return value.toString();
  }
}
