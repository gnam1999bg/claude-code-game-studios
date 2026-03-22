import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/models/guild_model.dart';
import '../../shared/providers/firebase_providers.dart';
import '../../shared/services/firestore_service.dart';
import '../../shared/services/functions_service.dart';

// All guilds stream (sorted by power)
final guildsListProvider = StreamProvider<List<GuildModel>>((ref) {
  return ref.watch(firestoreServiceProvider).getGuildsStream();
});

// Specific guild stream by ID
final guildByIdProvider =
    StreamProvider.family<GuildModel?, String>((ref, guildId) {
  return ref.watch(firestoreServiceProvider).getGuildStream(guildId);
});

// Guild chat stream
final guildChatProvider =
    StreamProvider.family<List<GuildMessageModel>, String>((ref, guildId) {
  return ref.watch(firestoreServiceProvider).getGuildChatStream(guildId);
});

// Guild search query
final guildSearchQueryProvider = StateProvider<String>((ref) => '');

// Guild search results
final guildSearchResultsProvider =
    FutureProvider<List<GuildModel>>((ref) async {
  final query = ref.watch(guildSearchQueryProvider);
  if (query.isEmpty) return [];
  return ref.watch(firestoreServiceProvider).searchGuilds(query);
});

// Guild actions
final guildActionsProvider = Provider<GuildActions>((ref) {
  return GuildActions(ref.watch(functionsServiceProvider));
});

class GuildActions {
  final FunctionsService _functions;

  GuildActions(this._functions);

  Future<String> createGuild(String name, String description) {
    return _functions.createGuild(name, description);
  }

  Future<void> joinGuild(String guildId) {
    return _functions.joinGuild(guildId);
  }

  Future<void> leaveGuild() {
    return _functions.leaveGuild();
  }

  Future<String> sendMessage(String message) {
    return _functions.sendGuildMessage(message);
  }

  Future<void> kickMember(String userId) {
    return _functions.kickMember(userId);
  }
}
