import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/product_model.dart';

class CatalogRepository {
  final FirebaseFirestore _firestore;

  CatalogRepository(this._firestore);

  Stream<List<ProductModel>> watchProducts() {
    return _firestore
        .collection('products')
        .where('isAvailable', isEqualTo: true)
        .orderBy('category')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => ProductModel.fromMap(doc.data(), doc.id))
              .toList(),
        );
  }

  Future<ProductModel?> getProduct(String id) async {
    final doc = await _firestore.collection('products').doc(id).get();
    if (!doc.exists) return null;
    return ProductModel.fromMap(doc.data()!, doc.id);
  }
}

final catalogRepositoryProvider = Provider<CatalogRepository>((ref) {
  // reusing firestoreProvider from supportService or standardizing later
  return CatalogRepository(FirebaseFirestore.instance);
});

final productsProvider = StreamProvider<List<ProductModel>>((ref) {
  return ref.watch(catalogRepositoryProvider).watchProducts();
});
