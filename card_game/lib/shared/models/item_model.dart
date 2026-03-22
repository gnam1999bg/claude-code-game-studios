import 'package:cloud_firestore/cloud_firestore.dart';

class ItemModel {
  final String id;
  final String name;
  final String type;
  final Map<String, dynamic> effect;
  final Map<String, dynamic> price;
  final bool isActive;

  const ItemModel({
    required this.id,
    required this.name,
    required this.type,
    required this.effect,
    required this.price,
    required this.isActive,
  });

  factory ItemModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return ItemModel(
      id: doc.id,
      name: data['name'] as String? ?? '',
      type: data['type'] as String? ?? '',
      effect: Map<String, dynamic>.from(data['effect'] as Map? ?? {}),
      price: Map<String, dynamic>.from(
        (data['price'] as Map<String, dynamic>?) ??
            {'amount': 0, 'currency': 'diamonds'},
      ),
      isActive: data['isActive'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'type': type,
      'effect': effect,
      'price': price,
      'isActive': isActive,
    };
  }

  ItemModel copyWith({
    String? id,
    String? name,
    String? type,
    Map<String, dynamic>? effect,
    Map<String, dynamic>? price,
    bool? isActive,
  }) {
    return ItemModel(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      effect: effect ?? this.effect,
      price: price ?? this.price,
      isActive: isActive ?? this.isActive,
    );
  }
}

class InventoryItemModel {
  final String id;
  final String itemId;
  final int quantity;
  final DateTime acquiredAt;

  const InventoryItemModel({
    required this.id,
    required this.itemId,
    required this.quantity,
    required this.acquiredAt,
  });

  factory InventoryItemModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data()!;
    return InventoryItemModel(
      id: doc.id,
      itemId: data['itemId'] as String? ?? '',
      quantity: data['quantity'] as int? ?? 0,
      acquiredAt:
          (data['acquiredAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'itemId': itemId,
      'quantity': quantity,
      'acquiredAt': Timestamp.fromDate(acquiredAt),
    };
  }

  InventoryItemModel copyWith({
    String? id,
    String? itemId,
    int? quantity,
    DateTime? acquiredAt,
  }) {
    return InventoryItemModel(
      id: id ?? this.id,
      itemId: itemId ?? this.itemId,
      quantity: quantity ?? this.quantity,
      acquiredAt: acquiredAt ?? this.acquiredAt,
    );
  }
}
