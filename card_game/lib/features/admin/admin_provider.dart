import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/providers/firebase_providers.dart';
import '../../shared/services/functions_service.dart';

// Pending cards stream (all users)
final pendingCardsStreamProvider =
    StreamProvider<List<Map<String, dynamic>>>((ref) {
  final db = ref.watch(firestoreProvider);
  return db
      .collection('pendingCards')
      .where('status', isEqualTo: 'pending')
      .orderBy('createdAt', descending: false)
      .snapshots()
      .map((snap) => snap.docs.map((doc) {
            final data = doc.data();
            data['id'] = doc.id;
            return data;
          }).toList());
});

// Pending cards count
final pendingCardsCountProvider = Provider<int>((ref) {
  return ref.watch(pendingCardsStreamProvider).valueOrNull?.length ?? 0;
});

// User search query
final userSearchQueryProvider = StateProvider<String>((ref) => '');

// Users search results
final usersSearchProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String>(
        (ref, query) async {
  if (query.trim().isEmpty) return [];
  final db = ref.watch(firestoreProvider);
  final snap = await db
      .collection('users')
      .where('displayName', isGreaterThanOrEqualTo: query)
      .where('displayName', isLessThanOrEqualTo: '$query\uf8ff')
      .limit(20)
      .get();
  return snap.docs.map((doc) {
    final data = doc.data();
    data['id'] = doc.id;
    return data;
  }).toList();
});

// Transaction log stream
final transactionLogProvider = StreamProvider.family<
    List<Map<String, dynamic>>,
    ({DateTime? start, DateTime? end})>((ref, dateRange) {
  final db = ref.watch(firestoreProvider);
  Query<Map<String, dynamic>> query = db
      .collection('marketplace')
      .where('status', isEqualTo: 'sold')
      .orderBy('soldAt', descending: true);

  if (dateRange.start != null) {
    query = query.where('soldAt',
        isGreaterThanOrEqualTo: Timestamp.fromDate(dateRange.start!));
  }
  if (dateRange.end != null) {
    query = query.where('soldAt',
        isLessThanOrEqualTo: Timestamp.fromDate(dateRange.end!));
  }

  return query.limit(100).snapshots().map((snap) => snap.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList());
});

// Default transaction log (no date filter)
final defaultTransactionLogProvider =
    StreamProvider<List<Map<String, dynamic>>>((ref) {
  final db = ref.watch(firestoreProvider);
  return db
      .collection('marketplace')
      .where('status', isEqualTo: 'sold')
      .orderBy('soldAt', descending: true)
      .limit(100)
      .snapshots()
      .map((snap) => snap.docs.map((doc) {
            final data = doc.data();
            data['id'] = doc.id;
            return data;
          }).toList());
});

// Active users count
final activeUsersCountProvider = FutureProvider<int>((ref) async {
  final db = ref.watch(firestoreProvider);
  final snap = await db.collection('users').count().get();
  return snap.count ?? 0;
});

// Total transactions count
final totalTransactionsCountProvider = FutureProvider<int>((ref) async {
  final db = ref.watch(firestoreProvider);
  final snap = await db
      .collection('marketplace')
      .where('status', isEqualTo: 'sold')
      .count()
      .get();
  return snap.count ?? 0;
});

// Admin actions notifier
class AdminActionsNotifier extends StateNotifier<AsyncValue<void>> {
  final FunctionsService _functions;

  AdminActionsNotifier(this._functions) : super(const AsyncData(null));

  Future<void> reviewCard({
    required String cardId,
    required String action,
    String? rarity,
    double? power,
    String? reason,
  }) async {
    state = const AsyncLoading();
    try {
      await _functions.callFunction('reviewCard', {
        'cardId': cardId,
        'action': action,
        if (rarity != null) 'rarity': rarity,
        if (power != null) 'power': power,
        if (reason != null) 'reason': reason,
      });
      state = const AsyncData(null);
    } catch (e) {
      state = AsyncError(e, StackTrace.current);
      rethrow;
    }
  }

  Future<void> banUser(String userId) async {
    state = const AsyncLoading();
    try {
      await _functions.callFunction('banUser', {'userId': userId});
      state = const AsyncData(null);
    } catch (e) {
      state = AsyncError(e, StackTrace.current);
      rethrow;
    }
  }

  Future<void> unbanUser(String userId) async {
    state = const AsyncLoading();
    try {
      await _functions.callFunction('unbanUser', {'userId': userId});
      state = const AsyncData(null);
    } catch (e) {
      state = AsyncError(e, StackTrace.current);
      rethrow;
    }
  }
}

final adminActionsProvider =
    StateNotifierProvider<AdminActionsNotifier, AsyncValue<void>>((ref) {
  return AdminActionsNotifier(ref.watch(functionsServiceProvider));
});
