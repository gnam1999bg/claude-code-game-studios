import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../shared/providers/user_provider.dart';

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(userProvider);
    final isAdmin = userAsync.valueOrNull?.role == 'admin';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('More'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          _MoreMenuItem(
            icon: Icons.person,
            label: 'Profile',
            onTap: () => context.go('/more/profile'),
          ),
          _MoreMenuItem(
            icon: Icons.add_photo_alternate,
            label: 'Create Card',
            onTap: () => context.go('/more/create-card'),
          ),
          _MoreMenuItem(
            icon: Icons.event,
            label: 'Events',
            onTap: () => context.go('/more/events'),
          ),
          _MoreMenuItem(
            icon: Icons.leaderboard,
            label: 'Leaderboard',
            onTap: () => context.go('/more/leaderboard'),
          ),
          _MoreMenuItem(
            icon: Icons.diamond,
            label: 'Diamond Store',
            onTap: () => context.go('/more/store'),
          ),
          _MoreMenuItem(
            icon: Icons.emoji_events,
            label: 'Achievements',
            onTap: () => context.go('/more/achievements'),
          ),
          _MoreMenuItem(
            icon: Icons.card_giftcard,
            label: 'Battle Pass',
            onTap: () => context.go('/more/battle-pass'),
          ),
          _MoreMenuItem(
            icon: Icons.people,
            label: 'Referrals',
            onTap: () => context.go('/more/referral'),
          ),
          _MoreMenuItem(
            icon: Icons.notifications,
            label: 'Notification Settings',
            onTap: () {
              // Placeholder for now
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Coming soon')),
              );
            },
          ),
          if (isAdmin)
            _MoreMenuItem(
              icon: Icons.admin_panel_settings,
              label: 'Admin Panel',
              onTap: () => context.go('/more/admin'),
            ),
        ],
      ),
    );
  }
}

class _MoreMenuItem extends StatelessWidget {
  const _MoreMenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: AppColors.primary, size: 22),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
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
