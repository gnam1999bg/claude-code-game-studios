import 'package:cloud_firestore/cloud_firestore.dart';

class ListingModel {
  final String id;
  final String cardId;
  final String cardTemplateId;
  final String cardName;
  final String cardRarity;
  final double cardPower;
  final String cardImageUrl;
  final String sellerId;
  final String sellerName;
  final int price;
  final int fee;
  final String status;
  final DateTime listedAt;
  final DateTime? soldAt;
  final String? buyerId;

  const ListingModel({
    required this.id,
    required this.cardId,
    required this.cardTemplateId,
    required this.cardName,
    required this.cardRarity,
    required this.cardPower,
    required this.cardImageUrl,
    required this.sellerId,
    required this.sellerName,
    required this.price,
    required this.fee,
    required this.status,
    required this.listedAt,
    this.soldAt,
    this.buyerId,
  });

  factory ListingModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data()!;
    return ListingModel(
      id: doc.id,
      cardId: data['cardId'] as String? ?? '',
      cardTemplateId: data['cardTemplateId'] as String? ?? '',
      cardName: data['cardName'] as String? ?? 'Unknown',
      cardRarity: data['cardRarity'] as String? ?? 'common',
      cardPower: (data['cardPower'] as num?)?.toDouble() ?? 0.0,
      cardImageUrl: data['cardImageUrl'] as String? ?? '',
      sellerId: data['sellerId'] as String? ?? '',
      sellerName: data['sellerName'] as String? ?? 'Unknown',
      price: data['price'] as int? ?? 0,
      fee: data['fee'] as int? ?? 0,
      status: data['status'] as String? ?? 'active',
      listedAt:
          (data['listedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      soldAt: (data['soldAt'] as Timestamp?)?.toDate(),
      buyerId: data['buyerId'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'cardId': cardId,
      'cardTemplateId': cardTemplateId,
      'cardName': cardName,
      'cardRarity': cardRarity,
      'cardPower': cardPower,
      'cardImageUrl': cardImageUrl,
      'sellerId': sellerId,
      'sellerName': sellerName,
      'price': price,
      'fee': fee,
      'status': status,
      'listedAt': Timestamp.fromDate(listedAt),
      'soldAt': soldAt != null ? Timestamp.fromDate(soldAt!) : null,
      'buyerId': buyerId,
    };
  }
}
