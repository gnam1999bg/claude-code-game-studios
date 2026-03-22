import 'package:cloud_firestore/cloud_firestore.dart';

class PaginatedResult<T> {
  final List<T> items;
  final bool hasMore;
  final DocumentSnapshot? lastDocument;

  const PaginatedResult({
    required this.items,
    required this.hasMore,
    this.lastDocument,
  });
}

class PaginatedQuery {
  static Future<PaginatedResult<T>> loadPage<T>({
    required Query<Map<String, dynamic>> query,
    required int pageSize,
    required T Function(DocumentSnapshot<Map<String, dynamic>> doc) fromDoc,
    DocumentSnapshot? lastDocument,
  }) async {
    Query<Map<String, dynamic>> paginatedQuery = query.limit(pageSize + 1);

    if (lastDocument != null) {
      paginatedQuery = paginatedQuery.startAfterDocument(lastDocument);
    }

    final snapshot = await paginatedQuery.get();
    final docs = snapshot.docs;
    final hasMore = docs.length > pageSize;

    final effectiveDocs = hasMore ? docs.sublist(0, pageSize) : docs;
    final items = effectiveDocs.map((doc) => fromDoc(doc)).toList();

    return PaginatedResult<T>(
      items: items,
      hasMore: hasMore,
      lastDocument: effectiveDocs.isNotEmpty ? effectiveDocs.last : null,
    );
  }
}
