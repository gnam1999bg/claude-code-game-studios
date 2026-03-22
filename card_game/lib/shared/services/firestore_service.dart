import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/card_model.dart';
import '../models/card_template_model.dart';
import '../models/item_model.dart';
import '../models/pack_model.dart';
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

  Future<List<ItemModel>> getItems() async {
    final snap = await _db
        .collection('items')
        .where('isActive', isEqualTo: true)
        .get();
    return snap.docs.map((doc) => ItemModel.fromFirestore(doc)).toList();
  }
}
