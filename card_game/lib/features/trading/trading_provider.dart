import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/models/trade_model.dart';
import '../../shared/providers/firebase_providers.dart';
import '../../shared/services/firestore_service.dart';
import '../../shared/services/functions_service.dart';

// Pending trades stream for current user
final pendingTradesProvider = StreamProvider<List<TradeOfferModel>>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return Stream.value([]);
  return ref.watch(firestoreServiceProvider).getPendingTradesStream(user.uid);
});

// Trading actions
final tradingActionsProvider = Provider<TradingActions>((ref) {
  return TradingActions(ref.watch(functionsServiceProvider));
});

class TradingActions {
  final FunctionsService _functions;

  TradingActions(this._functions);

  Future<String> createOffer(
    String receiverId,
    List<String> myCardIds,
    List<String> theirCardIds,
  ) {
    return _functions.createTradeOffer(receiverId, myCardIds, theirCardIds);
  }

  Future<void> respond(String offerId, bool accept) {
    return _functions.respondToTrade(offerId, accept);
  }

  Future<void> cancel(String offerId) {
    return _functions.cancelTrade(offerId);
  }
}
