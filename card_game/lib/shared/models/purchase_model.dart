import 'package:cloud_firestore/cloud_firestore.dart';

class PurchaseModel {
  final String id;
  final String userId;
  final String productId;
  final int diamonds;
  final double price;
  final String platform;
  final String status;
  final DateTime createdAt;

  const PurchaseModel({
    required this.id,
    required this.userId,
    required this.productId,
    required this.diamonds,
    required this.price,
    required this.platform,
    required this.status,
    required this.createdAt,
  });

  factory PurchaseModel.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return PurchaseModel(
      id: doc.id,
      userId: data['userId'] as String? ?? '',
      productId: data['productId'] as String? ?? '',
      diamonds: data['diamonds'] as int? ?? 0,
      price: (data['price'] as num?)?.toDouble() ?? 0.0,
      platform: data['platform'] as String? ?? '',
      status: data['status'] as String? ?? '',
      createdAt:
          (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
