import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/models/pending_card_model.dart';
import '../../shared/providers/firebase_providers.dart';
import '../../shared/services/firestore_service.dart';
import '../../shared/services/functions_service.dart';

// Stream of user's pending cards (all statuses)
final userSubmissionsStreamProvider =
    StreamProvider<List<PendingCardModel>>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return Stream.value([]);
  return ref.watch(firestoreServiceProvider).getPendingCardsStream(user.uid);
});

// Filter state for submissions tab
enum SubmissionFilter { all, pending, approved, rejected }

final submissionFilterProvider = StateProvider<SubmissionFilter>((ref) {
  return SubmissionFilter.all;
});

// Filtered submissions
final filteredSubmissionsProvider = Provider<List<PendingCardModel>>((ref) {
  final submissions =
      ref.watch(userSubmissionsStreamProvider).valueOrNull ?? [];
  final filter = ref.watch(submissionFilterProvider);

  if (filter == SubmissionFilter.all) return submissions;
  return submissions.where((s) => s.status == filter.name).toList();
});

// Create card action state
class CreateCardState {
  final bool isLoading;
  final String? error;
  final String? createdCardId;

  const CreateCardState({
    this.isLoading = false,
    this.error,
    this.createdCardId,
  });

  CreateCardState copyWith({
    bool? isLoading,
    String? error,
    String? createdCardId,
  }) {
    return CreateCardState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      createdCardId: createdCardId,
    );
  }
}

class CreateCardNotifier extends StateNotifier<CreateCardState> {
  final FunctionsService _functionsService;

  CreateCardNotifier(this._functionsService)
      : super(const CreateCardState());

  Future<bool> createCard({
    required String name,
    required String description,
    required String imageBase64,
  }) async {
    state = const CreateCardState(isLoading: true);
    try {
      final cardId = await _functionsService.createCard(
        name: name,
        description: description,
        imageBase64: imageBase64,
      );
      state = CreateCardState(createdCardId: cardId);
      return true;
    } on FunctionsException catch (e) {
      state = CreateCardState(error: e.message);
      return false;
    } catch (e) {
      state = CreateCardState(error: 'Something went wrong. Please try again.');
      return false;
    }
  }

  void reset() {
    state = const CreateCardState();
  }
}

final createCardProvider =
    StateNotifierProvider<CreateCardNotifier, CreateCardState>((ref) {
  return CreateCardNotifier(ref.watch(functionsServiceProvider));
});
