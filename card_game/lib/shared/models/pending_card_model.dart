import 'package:cloud_firestore/cloud_firestore.dart';

class PendingCardModel {
  final String id;
  final String name;
  final String description;
  final String imageUrl;
  final String creatorId;
  final String creatorName;
  final String status; // "pending", "approved", "rejected"
  final String? rejectionReason;
  final String? rarity;
  final double? power;
  final String? reviewedBy;
  final DateTime? reviewedAt;
  final DateTime createdAt;

  const PendingCardModel({
    required this.id,
    required this.name,
    required this.description,
    required this.imageUrl,
    required this.creatorId,
    required this.creatorName,
    required this.status,
    this.rejectionReason,
    this.rarity,
    this.power,
    this.reviewedBy,
    this.reviewedAt,
    required this.createdAt,
  });

  factory PendingCardModel.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return PendingCardModel(
      id: doc.id,
      name: data['name'] as String? ?? '',
      description: data['description'] as String? ?? '',
      imageUrl: data['imageUrl'] as String? ?? '',
      creatorId: data['creatorId'] as String? ?? '',
      creatorName: data['creatorName'] as String? ?? '',
      status: data['status'] as String? ?? 'pending',
      rejectionReason: data['rejectionReason'] as String?,
      rarity: data['rarity'] as String?,
      power: (data['power'] as num?)?.toDouble(),
      reviewedBy: data['reviewedBy'] as String?,
      reviewedAt: (data['reviewedAt'] as Timestamp?)?.toDate(),
      createdAt:
          (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'description': description,
      'imageUrl': imageUrl,
      'creatorId': creatorId,
      'creatorName': creatorName,
      'status': status,
      'rejectionReason': rejectionReason,
      'rarity': rarity,
      'power': power,
      'reviewedBy': reviewedBy,
      'reviewedAt':
          reviewedAt != null ? Timestamp.fromDate(reviewedAt!) : null,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
