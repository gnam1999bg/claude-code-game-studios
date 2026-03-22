import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../shared/services/notification_service.dart';
import '../home/home_provider.dart';

class NotificationSettingsScreen extends ConsumerStatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  ConsumerState<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends ConsumerState<NotificationSettingsScreen> {
  late Map<String, bool> _settings;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _settings = {
      'cardSold': true,
      'tradeOffer': true,
      'eventStart': true,
      'weeklyLeaderboard': true,
      'dailyReminder': true,
    };
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(userStreamProvider).valueOrNull;
    if (user != null && !_saving) {
      _settings = Map<String, bool>.from(user.notificationSettings);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notification Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildToggle(
            'Card Sold',
            'Get notified when your card sells on the marketplace',
            Icons.sell,
            'cardSold',
          ),
          _buildToggle(
            'Trade Offers',
            'Get notified when someone wants to trade',
            Icons.swap_horiz,
            'tradeOffer',
          ),
          _buildToggle(
            'Event Start',
            'Get notified when new events begin',
            Icons.event,
            'eventStart',
          ),
          _buildToggle(
            'Weekly Leaderboard',
            'Get your weekly leaderboard results',
            Icons.leaderboard,
            'weeklyLeaderboard',
          ),
          _buildToggle(
            'Daily Reminder',
            'Reminder to claim your daily reward',
            Icons.calendar_today,
            'dailyReminder',
          ),
        ],
      ),
    );
  }

  Widget _buildToggle(
    String title,
    String subtitle,
    IconData icon,
    String key,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.primary, size: 20),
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
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: _settings[key] ?? true,
            activeColor: AppColors.primary,
            onChanged: (value) => _onToggle(key, value),
          ),
        ],
      ),
    );
  }

  Future<void> _onToggle(String key, bool value) async {
    setState(() {
      _saving = true;
      _settings[key] = value;
    });

    try {
      await ref
          .read(notificationServiceProvider)
          .updateSettings({key: value});
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update: $e')),
        );
        setState(() {
          _settings[key] = !value;
        });
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }
}
