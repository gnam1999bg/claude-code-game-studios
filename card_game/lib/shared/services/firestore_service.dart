import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/card_model.dart';
import '../models/card_template_model.dart';
import '../models/event_model.dart';
import '../models/frame_model.dart';
import '../models/guild_model.dart';
import '../models/item_model.dart';
import '../models/listing_model.dart';
import '../models/pack_model.dart';
import '../models/pending_card_model.dart';
import '../models/trade_model.dart';
import '../models/user_model.dart';
import '../providers/firebase_providers.dart';

final firestoreServiceProvider = Provider<FirestoreService>((ref) {
  return FirestoreService(ref.watch(firestoreProvider));
});

class FirestoreService {
  final FirebaseFirestore _db;

  FirestoreService(this._db);

  Stream<UserModel> getUserStream(String userId) {
    return _db
        .collection('users')
        .doc(userId)
        .snapshots()
        .where((snap) => snap.exists)
        .map((snap) => UserModel.fromFirestore(snap));
  }

  Stream<List<CardModel>> getCardsStream(String userId) {
    return _db
        .collection('users')
        .doc(userId)
        .collection('cards')
        .orderBy('obtainedAt', descending: true)
        .snapshots()
        .map((snap) =>
            snap.docs.map((doc) => CardModel.fromFirestore(doc)).toList());
  }

  Stream<List<PackModel>> getPacksStream() {
    final now = DateTime.now();
    return _db
        .collection('packs')
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => PackModel.fromFirestore(doc))
            .where((pack) {
              if (pack.availableUntil != null &&
                  pack.availableUntil!.isBefore(now)) {
                return false;
              }
              return true;
            })
            .toList());
  }

  Future<List<CardTemplateModel>> getCardTemplates() async {
    final snap = await _db
        .collection('cardTemplates')
        .where('isActive', isEqualTo: true)
        .get();
    return snap.docs
        .map((doc) => CardTemplateModel.fromFirestore(doc))
        .toList();
  }

  Stream<List<InventoryItemModel>> getInventoryStream(String userId) {
    return _db
        .collection('users')
        .doc(userId)
        .collection('inventory')
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => InventoryItemModel.fromFirestore(doc))
            .toList());
  }

  Stream<List<PendingCardModel>> getPendingCardsStream(String userId) {
    return _db
        .collection('pendingCards')
        .where('creatorId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => PendingCardModel.fromFirestore(doc))
            .toList());
  }

  Stream<List<ListingModel>> getMarketplaceStream({String? rarity, String? sortBy}) {
    Query<Map<String, dynamic>> query = _db
        .collection('marketplace')
        .where('status', isEqualTo: 'active');

    if (rarity != null) {
      query = query.where('cardRarity', isEqualTo: rarity);
    }

    switch (sortBy) {
      case 'price_asc':
        query = query.orderBy('price', descending: false);
      case 'price_desc':
        query = query.orderBy('price', descending: true);
      case 'power':
        query = query.orderBy('cardPower', descending: true);
      case 'recent':
      default:
        query = query.orderBy('listedAt', descending: true);
    }

    return query.snapshots().map((snap) => snap.docs
        .map((doc) => ListingModel.fromFirestore(doc))
        .toList());
  }

  Stream<List<ListingModel>> getMyListingsStream(String userId) {
    return _db
        .collection('marketplace')
        .where('sellerId', isEqualTo: userId)
        .orderBy('listedAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => ListingModel.fromFirestore(doc))
            .toList());
  }

  Future<List<ListingModel>> searchListings(String query) async {
    // Firestore doesn't support full-text search natively.
    // We search by prefix on cardName for basic functionality.
    final upperQuery = query.substring(0, 1).toUpperCase() + query.substring(1);
    final snap = await _db
        .collection('marketplace')
        .where('status', isEqualTo: 'active')
        .where('cardName', isGreaterThanOrEqualTo: query)
        .where('cardName', isLessThanOrEqualTo: '$query\uf8ff')
        .get();

    // Also try capitalized version
    final snap2 = await _db
        .collection('marketplace')
        .where('status', isEqualTo: 'active')
        .where('cardName', isGreaterThanOrEqualTo: upperQuery)
        .where('cardName', isLessThanOrEqualTo: '$upperQuery\uf8ff')
        .get();

    final allDocs = <String, DocumentSnapshot<Map<String, dynamic>>>{};
    for (final doc in [...snap.docs, ...snap2.docs]) {
      allDocs[doc.id] = doc;
    }

    return allDocs.values
        .map((doc) => ListingModel.fromFirestore(doc))
        .toList();
  }

  Stream<List<EventModel>> getActiveEventsStream() {
    return _db
        .collection('events')
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => EventModel.fromFirestore(doc))
            .where((event) => event.endAt.isAfter(DateTime.now()))
            .toList());
  }

  Stream<EventParticipantModel?> getEventParticipantStream(
      String eventId, String userId) {
    return _db
        .collection('events')
        .doc(eventId)
        .collection('participants')
        .doc(userId)
        .snapshots()
        .map((snap) =>
            snap.exists ? EventParticipantModel.fromFirestore(snap) : null);
  }

  Future<List<ItemModel>> getItems() async {
    final snap = await _db
        .collection('items')
        .where('isActive', isEqualTo: true)
        .get();
    return snap.docs.map((doc) => ItemModel.fromFirestore(doc)).toList();
  }

  // --- Guilds ---

  Stream<List<GuildModel>> getGuildsStream() {
    return _db
        .collection('guilds')
        .orderBy('totalPower', descending: true)
        .snapshots()
        .map((snap) =>
            snap.docs.map((doc) => GuildModel.fromFirestore(doc)).toList());
  }

  Stream<GuildModel?> getGuildStream(String guildId) {
    return _db
        .collection('guilds')
        .doc(guildId)
        .snapshots()
        .map((snap) => snap.exists ? GuildModel.fromFirestore(snap) : null);
  }

  Stream<List<GuildMessageModel>> getGuildChatStream(String guildId) {
    return _db
        .collection('guilds')
        .doc(guildId)
        .collection('chat')
        .orderBy('createdAt', descending: false)
        .limitToLast(100)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => GuildMessageModel.fromFirestore(doc))
            .toList());
  }

  Future<List<GuildModel>> searchGuilds(String query) async {
    final snap = await _db
        .collection('guilds')
        .where('name', isGreaterThanOrEqualTo: query)
        .where('name', isLessThanOrEqualTo: '$query\uf8ff')
        .get();
    return snap.docs.map((doc) => GuildModel.fromFirestore(doc)).toList();
  }

  // --- Trading ---

  Stream<List<TradeOfferModel>> getPendingTradesStream(String userId) {
    // Trades where user is sender or receiver and status is pending
    return _db
        .collection('tradeOffers')
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => TradeOfferModel.fromFirestore(doc))
            .where((t) => t.senderId == userId || t.receiverId == userId)
            .toList());
  }

  Future<List<Map<String, dynamic>>> searchUsers(String query) async {
    final snap = await _db
        .collection('users')
        .where('displayName', isGreaterThanOrEqualTo: query)
        .where('displayName', isLessThanOrEqualTo: '$query\uf8ff')
        .limit(20)
        .get();
    return snap.docs.map((doc) {
      final data = doc.data();
      return {
        'id': doc.id,
        'displayName': data['displayName'] as String? ?? 'Unknown',
      };
    }).toList();
  }

  // --- Frames ---

  Stream<List<FrameModel>> getFramesStream() {
    return _db
        .collection('cardFrames')
        .snapshots()
        .map((snap) =>
            snap.docs.map((doc) => FrameModel.fromFirestore(doc)).toList());
  }

  Stream<List<String>> getOwnedFrameIdsStream(String userId) {
    return _db
        .collection('users')
        .doc(userId)
        .collection('ownedFrames')
        .snapshots()
        .map((snap) => snap.docs.map((doc) => doc.id).toList());
  }
}
