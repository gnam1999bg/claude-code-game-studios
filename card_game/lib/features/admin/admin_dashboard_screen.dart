import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import 'admin_provider.dart';
import 'analytics_screen.dart';
import 'card_review_screen.dart';
import 'user_management_screen.dart';
import 'transaction_log_screen.dart';

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pendingCount = ref.watch(pendingCardsCountProvider);
    final activeUsers = ref.watch(activeUsersCountProvider);
    final totalTransactions = ref.watch(totalTransactionsCountProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Admin Panel'),
        backgroundColor: AppColors.background,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Stats cards row
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  title: 'Pending Reviews',
                  value: '$pendingCount',
                  icon: Icons.rate_review,
                  color: AppColors.secondary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  title: 'Active Users',
                  value: activeUsers.when(
                    data: (count) => '$count',
                    loading: () => '...',
                    error: (_, __) => '-',
                  ),
                  icon: Icons.people,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _StatCard(
            title: 'Total Transactions',
            value: totalTransactions.when(
              data: (count) => '$count',
              loading: () => '...',
              error: (_, __) => '-',
            ),
            icon: Icons.receipt_long,
            color: AppColors.accent,
          ),
          const SizedBox(height: 24),

          // Quick links
          const Text(
            'Management',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          _QuickLinkTile(
            title: 'Card Review Queue',
            subtitle: '$pendingCount cards waiting for review',
            icon: Icons.rate_review,
            color: AppColors.secondary,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const CardReviewScreen(),
              ),
            ),
          ),
          const SizedBox(height: 8),
          _QuickLinkTile(
            title: 'User Management',
            subtitle: 'Search, view, and manage users',
            icon: Icons.people,
            color: AppColors.primary,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const UserManagementScreen(),
              ),
            ),
          ),
          const SizedBox(height: 8),
          _QuickLinkTile(
            title: 'Transaction Log',
            subtitle: 'View marketplace transactions',
            icon: Icons.receipt_long,
            color: AppColors.accent,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const TransactionLogScreen(),
              ),
            ),
          ),
          const SizedBox(height: 8),
          _QuickLinkTile(
            title: 'Analytics',
            subtitle: 'DAU, revenue, engagement metrics',
            icon: Icons.analytics,
            color: AppColors.success,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const AnalyticsScreen(),
              ),
            ),
          ),
        ],
      ),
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
        border: Border.all(
          color: color.withValues(alpha: 0.3),
        ),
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

class _QuickLinkTile extends StatelessWidget {
  const _QuickLinkTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
