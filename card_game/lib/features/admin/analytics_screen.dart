import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../shared/providers/firebase_providers.dart';

/// Fetches analytics data for the last N days.
final analyticsProvider =
    StreamProvider.family<List<Map<String, dynamic>>, int>((ref, days) {
  final db = ref.watch(firestoreProvider);
  final cutoff =
      DateTime.now().subtract(Duration(days: days)).toIso8601String().split('T')[0];

  return db
      .collection('analytics')
      .where('date', '>=', cutoff)
      .orderBy('date', descending: false)
      .snapshots()
      .map((snap) => snap.docs.map((doc) => doc.data()).toList());
});

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  int _selectedDays = 7;

  @override
  Widget build(BuildContext context) {
    final analyticsAsync = ref.watch(analyticsProvider(_selectedDays));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Analytics'),
        backgroundColor: AppColors.background,
        elevation: 0,
      ),
      body: Column(
        children: [
          // Date range selector
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                _DateRangeChip(
                  label: '7D',
                  selected: _selectedDays == 7,
                  onTap: () => setState(() => _selectedDays = 7),
                ),
                const SizedBox(width: 8),
                _DateRangeChip(
                  label: '14D',
                  selected: _selectedDays == 14,
                  onTap: () => setState(() => _selectedDays = 14),
                ),
                const SizedBox(width: 8),
                _DateRangeChip(
                  label: '30D',
                  selected: _selectedDays == 30,
                  onTap: () => setState(() => _selectedDays = 30),
                ),
              ],
            ),
          ),
          Expanded(
            child: analyticsAsync.when(
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(
                child: Text(
                  'Failed to load analytics.\n$e',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ),
              data: (data) => _AnalyticsBody(data: data),
            ),
          ),
        ],
      ),
    );
  }
}

class _DateRangeChip extends StatelessWidget {
  const _DateRangeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary
              : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.black : AppColors.textSecondary,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

class _AnalyticsBody extends StatelessWidget {
  const _AnalyticsBody({required this.data});
  final List<Map<String, dynamic>> data;

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return const Center(
        child: Text(
          'No analytics data yet.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 16),
        ),
      );
    }

    // Compute totals from the latest entry
    final latest = data.last;
    final totalDau = data.fold<int>(0, (sum, d) => sum + ((d['dau'] as int?) ?? 0));
    final avgDau = (totalDau / data.length).round();
    final totalRevenue =
        data.fold<num>(0, (sum, d) => sum + ((d['revenue'] as num?) ?? 0));
    final totalPacks =
        data.fold<int>(0, (sum, d) => sum + ((d['packsOpened'] as int?) ?? 0));
    final totalBattles =
        data.fold<int>(0, (sum, d) => sum + ((d['battlesPlayed'] as int?) ?? 0));
    final totalMarket = data.fold<int>(
        0, (sum, d) => sum + ((d['marketTransactions'] as int?) ?? 0));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Stat cards
        Row(
          children: [
            Expanded(
              child: _StatCard(
                title: 'Avg DAU',
                value: '$avgDau',
                icon: Icons.people,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                title: 'Revenue',
                value: '\$${totalRevenue.toStringAsFixed(0)}',
                icon: Icons.attach_money,
                color: AppColors.success,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                title: 'Packs',
                value: '$totalPacks',
                icon: Icons.backpack,
                color: AppColors.accent,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                title: 'Battles',
                value: '$totalBattles',
                icon: Icons.sports_mma,
                color: AppColors.secondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _StatCard(
          title: 'Market Transactions',
          value: '$totalMarket',
          icon: Icons.storefront,
          color: AppColors.primary,
        ),
        const SizedBox(height: 24),

        // DAU chart
        const Text(
          'Daily Active Users',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 180,
          child: _BarChart(
            values: data.map((d) => ((d['dau'] as int?) ?? 0).toDouble()).toList(),
            labels: data.map((d) => (d['date'] as String?)?.substring(5) ?? '').toList(),
            barColor: AppColors.primary,
          ),
        ),
        const SizedBox(height: 24),

        // Market transactions chart
        const Text(
          'Market Transactions',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 180,
          child: _BarChart(
            values: data
                .map((d) =>
                    ((d['marketTransactions'] as int?) ?? 0).toDouble())
                .toList(),
            labels: data.map((d) => (d['date'] as String?)?.substring(5) ?? '').toList(),
            barColor: AppColors.accent,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

/// Simple bar chart using CustomPaint.
class _BarChart extends StatelessWidget {
  const _BarChart({
    required this.values,
    required this.labels,
    required this.barColor,
  });

  final List<double> values;
  final List<String> labels;
  final Color barColor;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _BarChartPainter(
        values: values,
        labels: labels,
        barColor: barColor,
        textColor: AppColors.textSecondary,
      ),
      size: Size.infinite,
    );
  }
}

class _BarChartPainter extends CustomPainter {
  _BarChartPainter({
    required this.values,
    required this.labels,
    required this.barColor,
    required this.textColor,
  });

  final List<double> values;
  final List<String> labels;
  final Color barColor;
  final Color textColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    final maxValue = values.reduce(math.max);
    if (maxValue == 0) return;

    final barPaint = Paint()..color = barColor;
    final bgPaint = Paint()..color = barColor.withValues(alpha: 0.1);

    final bottomPadding = 24.0;
    final chartHeight = size.height - bottomPadding;
    final barWidth = (size.width / values.length) * 0.6;
    final gap = (size.width / values.length) * 0.4;

    for (int i = 0; i < values.length; i++) {
      final barHeight = (values[i] / maxValue) * chartHeight;
      final x = i * (barWidth + gap) + gap / 2;

      // Background bar
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, 0, barWidth, chartHeight),
          const Radius.circular(4),
        ),
        bgPaint,
      );

      // Value bar
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, chartHeight - barHeight, barWidth, barHeight),
          const Radius.circular(4),
        ),
        barPaint,
      );

      // Label
      if (i % (values.length > 14 ? 3 : 1) == 0) {
        final textSpan = TextSpan(
          text: labels[i],
          style: TextStyle(color: textColor, fontSize: 10),
        );
        final tp = TextPainter(
          text: textSpan,
          textDirection: TextDirection.ltr,
        );
        tp.layout();
        tp.paint(
          canvas,
          Offset(x + barWidth / 2 - tp.width / 2, chartHeight + 4),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BarChartPainter old) {
    return old.values != values || old.barColor != barColor;
  }
}
