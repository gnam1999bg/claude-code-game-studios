import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'functions_service.dart';

final offlineQueueServiceProvider = Provider<OfflineQueueService>((ref) {
  return OfflineQueueService(ref.watch(functionsServiceProvider));
});

class QueuedAction {
  final String type;
  final Map<String, dynamic> params;
  final int timestamp;

  const QueuedAction({
    required this.type,
    required this.params,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
        'type': type,
        'params': params,
        'timestamp': timestamp,
      };

  factory QueuedAction.fromJson(Map<String, dynamic> json) {
    return QueuedAction(
      type: json['type'] as String,
      params: Map<String, dynamic>.from(json['params'] as Map),
      timestamp: json['timestamp'] as int,
    );
  }
}

class OfflineQueueService {
  static const _storageKey = 'offline_action_queue';

  final FunctionsService _functions;
  List<QueuedAction> _queue = [];
  bool _processing = false;

  OfflineQueueService(this._functions);

  bool get hasPendingActions => _queue.isNotEmpty;
  int get pendingCount => _queue.length;
  List<QueuedAction> get pendingActions => List.unmodifiable(_queue);

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_storageKey) ?? [];
    _queue = raw
        .map((s) => QueuedAction.fromJson(
            Map<String, dynamic>.from(jsonDecode(s) as Map)))
        .toList();
  }

  Future<void> enqueueAction(QueuedAction action) async {
    _queue.add(action);
    await _persist();
  }

  Future<void> enqueue(String type, Map<String, dynamic> params) async {
    final action = QueuedAction(
      type: type,
      params: params,
      timestamp: DateTime.now().millisecondsSinceEpoch,
    );
    await enqueueAction(action);
  }

  Future<List<String>> processQueue() async {
    if (_processing || _queue.isEmpty) return [];
    _processing = true;
    final errors = <String>[];

    final actionsToProcess = List<QueuedAction>.from(_queue);
    for (final action in actionsToProcess) {
      try {
        await _executeAction(action);
        _queue.remove(action);
      } on FunctionsException catch (e) {
        // Server rejected — discard and record error
        _queue.remove(action);
        errors.add('${action.type}: ${e.message}');
      } catch (_) {
        // Network or unknown error — keep in queue for retry
        break;
      }
    }

    await _persist();
    _processing = false;
    return errors;
  }

  Future<void> _executeAction(QueuedAction action) async {
    switch (action.type) {
      case 'upgrade':
        await _functions.upgradeCard(
          action.params['cardId'] as String,
          useProtection: action.params['useProtection'] as bool? ?? false,
          useBoost: action.params['useBoost'] as String?,
        );
      case 'sell':
        await _functions.sellCard(action.params['cardId'] as String);
      case 'claimDaily':
        await _functions.claimDailyReward();
      default:
        // Unknown action type — use generic call
        await _functions.callFunction(action.type, action.params);
    }
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = _queue.map((a) => jsonEncode(a.toJson())).toList();
    await prefs.setStringList(_storageKey, raw);
  }

  Future<void> clearQueue() async {
    _queue.clear();
    await _persist();
  }
}
