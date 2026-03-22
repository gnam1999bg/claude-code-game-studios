import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../shared/models/guild_model.dart';
import '../../shared/providers/firebase_providers.dart';
import 'guild_provider.dart';

class GuildDetailScreen extends ConsumerStatefulWidget {
  final String guildId;

  const GuildDetailScreen({super.key, required this.guildId});

  @override
  ConsumerState<GuildDetailScreen> createState() => _GuildDetailScreenState();
}

class _GuildDetailScreenState extends ConsumerState<GuildDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _messageController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final guildAsync = ref.watch(guildByIdProvider(widget.guildId));
    final currentUser = ref.watch(authStateProvider).valueOrNull;

    return guildAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(title: const Text('Guild')),
        body: Center(
          child: Text('Error: $e',
              style: const TextStyle(color: AppColors.error)),
        ),
      ),
      data: (guild) {
        if (guild == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Guild')),
            body: const Center(
              child: Text('Guild not found',
                  style: TextStyle(color: AppColors.textSecondary)),
            ),
          );
        }

        final isLeader = currentUser?.uid == guild.leaderId;
        final isMember = currentUser != null &&
            guild.memberIds.contains(currentUser.uid);

        return Scaffold(
          appBar: AppBar(
            title: Text(guild.name),
            bottom: TabBar(
              controller: _tabController,
              indicatorColor: AppColors.primary,
              labelColor: AppColors.primary,
              unselectedLabelColor: AppColors.textSecondary,
              tabs: const [
                Tab(text: 'Members'),
                Tab(text: 'Chat'),
              ],
            ),
            actions: [
              if (!isMember)
                TextButton(
                  onPressed: () => _joinGuild(guild.id),
                  child: const Text('Join',
                      style: TextStyle(color: AppColors.primary)),
                ),
              if (isMember && !isLeader)
                TextButton(
                  onPressed: _leaveGuild,
                  child: const Text('Leave',
                      style: TextStyle(color: AppColors.error)),
                ),
            ],
          ),
          body: Column(
            children: [
              // Guild info header
              Container(
                padding: const EdgeInsets.all(16),
                color: AppColors.surface,
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor:
                          AppColors.primary.withValues(alpha: 0.2),
                      child: const Icon(Icons.shield,
                          color: AppColors.primary, size: 28),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            guild.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.flash_on,
                                  color: AppColors.secondary, size: 16),
                              Text(
                                ' ${guild.totalPower.round()}',
                                style: const TextStyle(
                                  color: AppColors.secondary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(width: 16),
                              const Icon(Icons.people,
                                  color: AppColors.textSecondary, size: 16),
                              Text(
                                ' ${guild.memberIds.length}/${guild.maxMembers}',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Tab content
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _MembersTab(
                      guild: guild,
                      isLeader: isLeader,
                      currentUserId: currentUser?.uid ?? '',
                    ),
                    _ChatTab(
                      guildId: guild.id,
                      isMember: isMember,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _joinGuild(String guildId) async {
    try {
      await ref.read(guildActionsProvider).joinGuild(guildId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Joined guild!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to join: $e')),
        );
      }
    }
  }

  Future<void> _leaveGuild() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Leave Guild?'),
        content: const Text('Are you sure you want to leave this guild?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child:
                const Text('Leave', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      try {
        await ref.read(guildActionsProvider).leaveGuild();
        if (mounted) Navigator.of(context).pop();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to leave: $e')),
          );
        }
      }
    }
  }
}

class _MembersTab extends ConsumerWidget {
  final GuildModel guild;
  final bool isLeader;
  final String currentUserId;

  const _MembersTab({
    required this.guild,
    required this.isLeader,
    required this.currentUserId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: guild.memberIds.length,
      itemBuilder: (context, index) {
        final memberId = guild.memberIds[index];
        final isMemberLeader = memberId == guild.leaderId;

        return Card(
          color: AppColors.surface,
          margin: const EdgeInsets.only(bottom: 4),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: isMemberLeader
                  ? AppColors.legendary.withValues(alpha: 0.2)
                  : AppColors.primary.withValues(alpha: 0.2),
              child: Icon(
                isMemberLeader ? Icons.star : Icons.person,
                color:
                    isMemberLeader ? AppColors.legendary : AppColors.primary,
              ),
            ),
            title: Text(
              memberId,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 14,
              ),
            ),
            subtitle: isMemberLeader
                ? const Text('Leader',
                    style: TextStyle(
                        color: AppColors.legendary, fontSize: 12))
                : null,
            trailing: isLeader &&
                    !isMemberLeader &&
                    memberId != currentUserId
                ? IconButton(
                    icon: const Icon(Icons.remove_circle_outline,
                        color: AppColors.error, size: 20),
                    onPressed: () => _kickMember(context, ref, memberId),
                  )
                : null,
          ),
        );
      },
    );
  }

  Future<void> _kickMember(
      BuildContext context, WidgetRef ref, String userId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Kick Member?'),
        content: const Text('Remove this member from the guild?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child:
                const Text('Kick', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      try {
        await ref.read(guildActionsProvider).kickMember(userId);
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to kick: $e')),
          );
        }
      }
    }
  }
}

class _ChatTab extends ConsumerStatefulWidget {
  final String guildId;
  final bool isMember;

  const _ChatTab({required this.guildId, required this.isMember});

  @override
  ConsumerState<_ChatTab> createState() => _ChatTabState();
}

class _ChatTabState extends ConsumerState<_ChatTab> {
  final _messageController = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chatAsync = ref.watch(guildChatProvider(widget.guildId));

    return Column(
      children: [
        Expanded(
          child: chatAsync.when(
            loading: () =>
                const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(
              child: Text('Error: $e',
                  style: const TextStyle(color: AppColors.error)),
            ),
            data: (messages) {
              if (messages.isEmpty) {
                return const Center(
                  child: Text('No messages yet',
                      style: TextStyle(color: AppColors.textSecondary)),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: messages.length,
                itemBuilder: (context, index) {
                  final msg = messages[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          msg.senderName,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            msg.message,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
        if (widget.isMember)
          Container(
            padding: const EdgeInsets.all(8),
            color: AppColors.surface,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: InputDecoration(
                      hintText: 'Type a message...',
                      hintStyle:
                          const TextStyle(color: AppColors.textSecondary),
                      filled: true,
                      fillColor: AppColors.background,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                    ),
                    style: const TextStyle(color: AppColors.textPrimary),
                    maxLength: 500,
                    buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: _sending ? null : _sendMessage,
                  icon: _sending
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send, color: AppColors.primary),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    setState(() => _sending = true);
    try {
      await ref.read(guildActionsProvider).sendMessage(text);
      _messageController.clear();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to send: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }
}
