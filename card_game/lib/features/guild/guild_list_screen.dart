import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../shared/models/guild_model.dart';
import 'create_guild_screen.dart';
import 'guild_detail_screen.dart';
import 'guild_provider.dart';

class GuildListScreen extends ConsumerStatefulWidget {
  const GuildListScreen({super.key});

  @override
  ConsumerState<GuildListScreen> createState() => _GuildListScreenState();
}

class _GuildListScreenState extends ConsumerState<GuildListScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final searchQuery = ref.watch(guildSearchQueryProvider);
    final showSearch = searchQuery.isNotEmpty;

    final guildsAsync = showSearch
        ? ref.watch(guildSearchResultsProvider)
        : ref.watch(guildsListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Guilds'),
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search guilds...',
                hintStyle: const TextStyle(color: AppColors.textSecondary),
                prefixIcon:
                    const Icon(Icons.search, color: AppColors.textSecondary),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear,
                            color: AppColors.textSecondary),
                        onPressed: () {
                          _searchController.clear();
                          ref
                              .read(guildSearchQueryProvider.notifier)
                              .state = '';
                        },
                      )
                    : null,
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              style: const TextStyle(color: AppColors.textPrimary),
              onSubmitted: (value) {
                ref.read(guildSearchQueryProvider.notifier).state =
                    value.trim();
              },
              onChanged: (value) {
                setState(() {});
                if (value.isEmpty) {
                  ref.read(guildSearchQueryProvider.notifier).state = '';
                }
              },
            ),
          ),

          // Guilds list
          Expanded(
            child: guildsAsync.when(
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(
                child: Text('Error: $e',
                    style: const TextStyle(color: AppColors.error)),
              ),
              data: (guilds) {
                if (guilds.isEmpty) {
                  return const Center(
                    child: Text(
                      'No guilds found',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 16,
                      ),
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: guilds.length,
                  itemBuilder: (context, index) {
                    return _GuildTile(guild: guilds[index]);
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const CreateGuildScreen()),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Create Guild'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.black,
      ),
    );
  }
}

class _GuildTile extends StatelessWidget {
  final GuildModel guild;

  const _GuildTile({required this.guild});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.surface,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => GuildDetailScreen(guildId: guild.id),
            ),
          );
        },
        leading: CircleAvatar(
          backgroundColor: AppColors.primary.withValues(alpha: 0.2),
          child: const Icon(Icons.shield, color: AppColors.primary),
        ),
        title: Text(
          guild.name,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          '${guild.memberIds.length}/${guild.maxMembers} members',
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.flash_on,
                    color: AppColors.secondary, size: 16),
                Text(
                  guild.totalPower.round().toString(),
                  style: const TextStyle(
                    color: AppColors.secondary,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
            Text(
              'Lv ${guild.level}',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
