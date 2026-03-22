import 'package:cloud_firestore/cloud_firestore.dart';

class CardTemplateModel {
  final String id;
  final String name;
  final String description;
  final String imageUrl;
  final String baseRarity;
  final double basePower;
  final String category;
  final bool isActive;
  final String? lore;
  final String? origin;
  final String? artist;
  final DateTime createdAt;

  const CardTemplateModel({
    required this.id,
    required this.name,
    required this.description,
    required this.imageUrl,
    required this.baseRarity,
    required this.basePower,
    required this.category,
    required this.isActive,
    this.lore,
    this.origin,
    this.artist,
    required this.createdAt,
  });

  factory CardTemplateModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data()!;
    return CardTemplateModel(
      id: doc.id,
      name: data['name'] as String? ?? '',
      description: data['description'] as String? ?? '',
      imageUrl: data['imageUrl'] as String? ?? '',
      baseRarity: data['baseRarity'] as String? ?? 'common',
      basePower: (data['basePower'] as num?)?.toDouble() ?? 0.0,
      category: data['category'] as String? ?? '',
      isActive: data['isActive'] as bool? ?? true,
      lore: data['lore'] as String?,
      origin: data['origin'] as String?,
      artist: data['artist'] as String?,
      createdAt:
          (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'description': description,
      'imageUrl': imageUrl,
      'baseRarity': baseRarity,
      'basePower': basePower,
      'category': category,
      'isActive': isActive,
      if (lore != null) 'lore': lore,
      if (origin != null) 'origin': origin,
      if (artist != null) 'artist': artist,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  CardTemplateModel copyWith({
    String? id,
    String? name,
    String? description,
    String? imageUrl,
    String? baseRarity,
    double? basePower,
    String? category,
    bool? isActive,
    String? lore,
    String? origin,
    String? artist,
    DateTime? createdAt,
  }) {
    return CardTemplateModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      baseRarity: baseRarity ?? this.baseRarity,
      basePower: basePower ?? this.basePower,
      category: category ?? this.category,
      isActive: isActive ?? this.isActive,
      lore: lore ?? this.lore,
      origin: origin ?? this.origin,
      artist: artist ?? this.artist,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
