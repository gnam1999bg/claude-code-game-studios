import 'package:cloud_firestore/cloud_firestore.dart';

class TradeOfferModel {
  final String id;
  final String senderId;
  final String senderName;
  final String receiverId;
  final String receiverName;
  final List<String> senderCardIds;
  final List<String> receiverCardIds;
  final String status;
  final DateTime createdAt;
  final DateTime expiresAt;

  const TradeOfferModel({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.receiverId,
    required this.receiverName,
    required this.senderCardIds,
    required this.receiverCardIds,
    required this.status,
    required this.createdAt,
    required this.expiresAt,
  });

  factory TradeOfferModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data()!;
    return TradeOfferModel(
      id: doc.id,
      senderId: data['senderId'] as String? ?? '',
      senderName: data['senderName'] as String? ?? 'Unknown',
      receiverId: data['receiverId'] as String? ?? '',
      receiverName: data['receiverName'] as String? ?? 'Unknown',
      senderCardIds: List<String>.from(data['senderCardIds'] as List? ?? []),
      receiverCardIds:
          List<String>.from(data['receiverCardIds'] as List? ?? []),
      status: data['status'] as String? ?? 'pending',
      createdAt:
          (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      expiresAt:
          (data['expiresAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  bool get isExpired => DateTime.now().isAfter(expiresAt);
}
