import 'package:cloud_firestore/cloud_firestore.dart';

class PackModel {
  final String id;
  final String name;
  final String type;
  final Map<String, dynamic> price;
  final int cardsPerPack;
  final Map<String, double> dropRates;
  final DateTime? availableFrom;
  final DateTime? availableUntil;
  final bool isActive;
  final List<String> templatePool;

  const PackModel({
    required this.id,
    required this.name,
    required this.type,
    required this.price,
    required this.cardsPerPack,
    required this.dropRates,
    this.availableFrom,
    this.availableUntil,
    required this.isActive,
    required this.templatePool,
  });

  factory PackModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return PackModel(
      id: doc.id,
      name: data['name'] as String? ?? '',
      type: data['type'] as String? ?? 'standard',
      price: Map<String, dynamic>.from(
        (data['price'] as Map<String, dynamic>?) ??
            {'amount': 0, 'currency': 'coins'},
      ),
      cardsPerPack: data['cardsPerPack'] as int? ?? 5,
      dropRates: Map<String, double>.from(
        (data['dropRates'] as Map<String, dynamic>?)?.map(
              (key, value) => MapEntry(key, (value as num).toDouble()),
            ) ??
            {
              'common': 0.70,
              'vip': 0.20,
              'diamond': 0.09,
              'legendary': 0.01,
            },
      ),
      availableFrom: (data['availableFrom'] as Timestamp?)?.toDate(),
      availableUntil: (data['availableUntil'] as Timestamp?)?.toDate(),
      isActive: data['isActive'] as bool? ?? true,
      templatePool: List<String>.from(data['templatePool'] as List? ?? []),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'type': type,
      'price': price,
      'cardsPerPack': cardsPerPack,
      'dropRates': dropRates,
      'availableFrom': availableFrom != null
          ? Timestamp.fromDate(availableFrom!)
          : null,
      'availableUntil': availableUntil != null
          ? Timestamp.fromDate(availableUntil!)
          : null,
      'isActive': isActive,
      'templatePool': templatePool,
    };
  }

  PackModel copyWith({
    String? id,
    String? name,
    String? type,
    Map<String, dynamic>? price,
    int? cardsPerPack,
    Map<String, double>? dropRates,
    DateTime? availableFrom,
    DateTime? availableUntil,
    bool? isActive,
    List<String>? templatePool,
  }) {
    return PackModel(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      price: price ?? this.price,
      cardsPerPack: cardsPerPack ?? this.cardsPerPack,
      dropRates: dropRates ?? this.dropRates,
      availableFrom: availableFrom ?? this.availableFrom,
      availableUntil: availableUntil ?? this.availableUntil,
      isActive: isActive ?? this.isActive,
      templatePool: templatePool ?? this.templatePool,
    );
  }
}
