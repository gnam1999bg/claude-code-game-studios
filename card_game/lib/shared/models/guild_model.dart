import 'package:cloud_firestore/cloud_firestore.dart';

class GuildModel {
  final String id;
  final String name;
  final String description;
  final String leaderId;
  final List<String> memberIds;
  final int maxMembers;
  final double totalPower;
  final int level;
  final DateTime createdAt;

  const GuildModel({
    required this.id,
    required this.name,
    required this.description,
    required this.leaderId,
    required this.memberIds,
    required this.maxMembers,
    required this.totalPower,
    required this.level,
    required this.createdAt,
  });

  factory GuildModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return GuildModel(
      id: doc.id,
      name: data['name'] as String? ?? '',
      description: data['description'] as String? ?? '',
      leaderId: data['leaderId'] as String? ?? '',
      memberIds: List<String>.from(data['memberIds'] as List? ?? []),
      maxMembers: data['maxMembers'] as int? ?? 30,
      totalPower: (data['totalPower'] as num?)?.toDouble() ?? 0.0,
      level: data['level'] as int? ?? 1,
      createdAt:
          (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

class GuildMessageModel {
  final String id;
  final String senderId;
  final String senderName;
  final String message;
  final DateTime createdAt;

  const GuildMessageModel({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.message,
    required this.createdAt,
  });

  factory GuildMessageModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data()!;
    return GuildMessageModel(
      id: doc.id,
      senderId: data['senderId'] as String? ?? '',
      senderName: data['senderName'] as String? ?? 'Unknown',
      message: data['message'] as String? ?? '',
      createdAt:
          (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
