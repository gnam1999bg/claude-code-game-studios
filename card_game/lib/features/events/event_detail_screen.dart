import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../shared/models/event_model.dart';
import '../../shared/services/functions_service.dart';
import 'events_provider.dart';

class EventDetailScreen extends ConsumerStatefulWidget {
  final EventModel event;

  const EventDetailScreen({super.key, required this.event});

  @override
  ConsumerState<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends ConsumerState<EventDetailScreen> {
  Timer? _countdownTimer;
  Duration _timeRemaining = Duration.zero;
  bool _joining = false;
  final Set<int> _claiming = {};

  @override
  void initState() {
    super.initState();
    _updateCountdown();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _updateCountdown();
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _updateCountdown() {
    setState(() {
      _timeRemaining = widget.event.endAt.difference(DateTime.now());
    });
  }

  String _formatCountdown(Duration d) {
    if (d.isNegative) return 'Event ended';
    final days = d.inDays;
    final hours = d.inHours % 24;
    final minutes = d.inMinutes % 60;
    final seconds = d.inSeconds % 60;
    if (days > 0) return 'Ends in ${days}d ${hours}h ${minutes}m';
    if (hours > 0) return 'Ends in ${hours}h ${minutes}m ${seconds}s';
    return 'Ends in ${minutes}m ${seconds}s';
  }

  Future<void> _joinEvent() async {
    setState(() => _joining = true);
    try {
      await ref.read(functionsServiceProvider).joinEvent(widget.event.id);
      ref.invalidate(eventParticipantProvider(widget.event.id));
    } on FunctionsException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _joining = false);
    }
  }

  Future<void> _claimReward(int threshold) async {
    setState(() => _claiming.add(threshold));
    try {
      await ref
          .read(functionsServiceProvider)
          .claimEventReward(widget.event.id, threshold);
      ref.invalidate(eventParticipantProvider(widget.event.id));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Reward claimed!'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } on FunctionsException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _claiming.remove(threshold));
    }
  }

  @override
  Widget build(BuildContext context) {
    final event = widget.event;
    final participantAsync = ref.watch(eventParticipantProvider(event.id));

    return Scaffold(
      appBar: AppBar(title: Text(event.name)),
      body: ListView(
        children: [
          // Banner
          if (event.bannerImageUrl != null)
            Image.network(
              event.bannerImageUrl!,
              height: 180,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                height: 180,
                color: AppColors.primary.withValues(alpha: 0.1),
                child: const Center(
                  child: Icon(Icons.event, color: AppColors.primary, size: 64),
                ),
              ),
            )
          else
            Container(
              height: 120,
              color: AppColors.primary.withValues(alpha: 0.1),
              child: const Center(
                child: Icon(Icons.event, color: AppColors.primary, size: 64),
              ),
            ),
          // Event info
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.name,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  event.description,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 14),
                // Countdown
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: AppColors.secondary.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.timer,
                          color: AppColors.secondary, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        _formatCountdown(_timeRemaining),
                        style: const TextStyle(
                          color: AppColors.secondary,
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                // Join / Progress section
                participantAsync.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Text(
                    'Error loading participation: $e',
                    style: const TextStyle(color: AppColors.error),
                  ),
                  data: (participant) {
                    if (participant == null) {
                      return Center(
                        child: SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _joining ? null : _joinEvent,
                            icon: _joining
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2),
                                  )
                                : const Icon(Icons.add),
                            label: Text(
                                _joining ? 'Joining...' : 'Join Event'),
                          ),
                        ),
                      );
                    }
                    final maxThreshold = event.rewards.isNotEmpty
                        ? event.rewards
                            .map((r) => r.threshold)
                            .reduce((a, b) => a > b ? a : b)
                        : 100;
                    final progressFraction =
                        participant.progress / maxThreshold;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Your Progress',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: progressFraction.clamp(0.0, 1.0),
                                  backgroundColor:
                                      AppColors.primary.withValues(alpha: 0.1),
                                  valueColor: const AlwaysStoppedAnimation(
                                      AppColors.primary),
                                  minHeight: 10,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              '${participant.progress}/$maxThreshold',
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'Rewards',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ...event.rewards.map((reward) {
                          final reached =
                              participant.progress >= reward.threshold;
                          final claimed = participant.rewardsClaimed
                              .contains(reward.threshold);
                          final isClaiming =
                              _claiming.contains(reward.threshold);

                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: reached
                                  ? AppColors.success.withValues(alpha: 0.1)
                                  : AppColors.surface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: reached
                                    ? AppColors.success.withValues(alpha: 0.3)
                                    : AppColors.surface,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: reached
                                        ? AppColors.success
                                            .withValues(alpha: 0.2)
                                        : AppColors.primary
                                            .withValues(alpha: 0.1),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: reached
                                        ? const Icon(Icons.check,
                                            color: AppColors.success, size: 20)
                                        : Text(
                                            '${reward.threshold}',
                                            style: const TextStyle(
                                              color: AppColors.primary,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 12,
                                            ),
                                          ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Reach ${reward.threshold}',
                                        style: const TextStyle(
                                          color: AppColors.textPrimary,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 14,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _rewardDescription(reward),
                                        style: const TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (reached && !claimed)
                                  ElevatedButton(
                                    onPressed: isClaiming
                                        ? null
                                        : () =>
                                            _claimReward(reward.threshold),
                                    style: ElevatedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14, vertical: 8),
                                      textStyle:
                                          const TextStyle(fontSize: 13),
                                    ),
                                    child: isClaiming
                                        ? const SizedBox(
                                            width: 16,
                                            height: 16,
                                            child:
                                                CircularProgressIndicator(
                                                    strokeWidth: 2),
                                          )
                                        : const Text('Claim'),
                                  )
                                else if (claimed)
                                  const Text(
                                    'Claimed',
                                    style: TextStyle(
                                      color: AppColors.success,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                              ],
                            ),
                          );
                        }),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _rewardDescription(EventReward reward) {
    final parts = <String>[];
    if (reward.coins != null && reward.coins! > 0) {
      parts.add('${reward.coins} coins');
    }
    if (reward.diamonds != null && reward.diamonds! > 0) {
      parts.add('${reward.diamonds} diamonds');
    }
    if (reward.cardTemplateId != null) {
      parts.add('Exclusive card');
    }
    if (reward.description != null) {
      parts.add(reward.description!);
    }
    return parts.isNotEmpty ? parts.join(' + ') : 'Reward';
  }
}
