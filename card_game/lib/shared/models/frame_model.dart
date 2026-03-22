import 'package:cloud_firestore/cloud_firestore.dart';

class FrameModel {
  final String id;
  final String name;
  final String imageUrl;
  final String type;
  final int priceAmount;
  final String priceCurrency;
  final bool isLimited;

  const FrameModel({
    required this.id,
    required this.name,
    required this.imageUrl,
    required this.type,
    required this.priceAmount,
    required this.priceCurrency,
    required this.isLimited,
  });

  factory FrameModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    final price = data['price'] as Map<String, dynamic>? ?? {};
    return FrameModel(
      id: doc.id,
      name: data['name'] as String? ?? '',
      imageUrl: data['imageUrl'] as String? ?? '',
      type: data['type'] as String? ?? 'border',
      priceAmount: price['amount'] as int? ?? 0,
      priceCurrency: price['currency'] as String? ?? 'diamonds',
      isLimited: data['isLimited'] as bool? ?? false,
    );
  }
}
