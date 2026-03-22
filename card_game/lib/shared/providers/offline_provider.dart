import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/offline_queue_service.dart';

final connectivityProvider = StreamProvider<bool>((ref) {
  return Connectivity().onConnectivityChanged.map(
        (results) => !results.every((r) => r == ConnectivityResult.none),
      );
});

final offlineQueueProvider =
    StateNotifierProvider<OfflineQueueNotifier, OfflineQueueState>((ref) {
  final queueService = ref.watch(offlineQueueServiceProvider);
  final notifier = OfflineQueueNotifier(queueService);

  ref.listen<AsyncValue<bool>>(connectivityProvider, (previous, next) {
    final wasOffline = previous?.valueOrNull == false;
    final isOnline = next.valueOrNull == true;
    if (wasOffline && isOnline) {
      notifier.processQueue();
    }
  });

  return notifier;
});

class OfflineQueueState {
  final int pendingCount;
  final bool isProcessing;
  final List<String> lastErrors;

  const OfflineQueueState({
    this.pendingCount = 0,
    this.isProcessing = false,
    this.lastErrors = const [],
  });

  OfflineQueueState copyWith({
    int? pendingCount,
    bool? isProcessing,
    List<String>? lastErrors,
  }) {
    return OfflineQueueState(
      pendingCount: pendingCount ?? this.pendingCount,
      isProcessing: isProcessing ?? this.isProcessing,
      lastErrors: lastErrors ?? this.lastErrors,
    );
  }
}

class OfflineQueueNotifier extends StateNotifier<OfflineQueueState> {
  final OfflineQueueService _queueService;

  OfflineQueueNotifier(this._queueService)
      : super(OfflineQueueState(
          pendingCount: _queueService.pendingCount,
        ));

  Future<void> enqueue(String type, Map<String, dynamic> params) async {
    await _queueService.enqueue(type, params);
    state = state.copyWith(pendingCount: _queueService.pendingCount);
  }

  Future<void> processQueue() async {
    if (state.isProcessing) return;
    state = state.copyWith(isProcessing: true);

    final errors = await _queueService.processQueue();

    state = state.copyWith(
      pendingCount: _queueService.pendingCount,
      isProcessing: false,
      lastErrors: errors,
    );
  }
}
