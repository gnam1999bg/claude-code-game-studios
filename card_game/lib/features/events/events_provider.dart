import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/models/event_model.dart';
import '../../shared/providers/firebase_providers.dart';
import '../../shared/services/firestore_service.dart';
import '../../shared/services/functions_service.dart';

// Active events stream
final activeEventsStreamProvider = StreamProvider<List<EventModel>>((ref) {
  return ref.watch(firestoreServiceProvider).getActiveEventsStream();
});

// Participant data for a specific event
final eventParticipantProvider =
    StreamProvider.family<EventParticipantModel?, String>((ref, eventId) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return Stream.value(null);
  return ref
      .watch(firestoreServiceProvider)
      .getEventParticipantStream(eventId, user.uid);
});

// Join event action
final joinEventProvider =
    FutureProvider.family<void, String>((ref, eventId) async {
  await ref.read(functionsServiceProvider).joinEvent(eventId);
});

// Claim reward action
class ClaimRewardParams {
  final String eventId;
  final int threshold;
  const ClaimRewardParams({required this.eventId, required this.threshold});
}

final claimEventRewardProvider =
    FutureProvider.family<Map<String, dynamic>, ClaimRewardParams>(
        (ref, params) async {
  return ref
      .read(functionsServiceProvider)
      .claimEventReward(params.eventId, params.threshold);
});
