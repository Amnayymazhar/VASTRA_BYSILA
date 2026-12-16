import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:vastra_bysila/firebase/firestore/firestore_mappers.dart';
import 'package:vastra_bysila/shared/models/product.dart';
import 'package:vastra_bysila/shared/repositories/product_repository.dart';

/// Reads and writes products in the Firestore `products` collection.
class FirebaseProductRepository implements ProductRepository {
  FirebaseProductRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _products =>
      _firestore.collection('products');

  CollectionReference<Map<String, dynamic>> get _categories =>
      _firestore.collection('categories');

  @override
  Future<List<Product>> getProducts({bool includeInactive = false}) async {
    final query = includeInactive
        ? _products
        : _products.where('isActive', isEqualTo: true);
    final snapshot = await query.get();
    final products = snapshot.docs
        .map((document) => productFromFirestore(document.id, document.data()))
        .toList();
    products.sort(compareNewestProducts);
    return products;
  }

  @override
  Future<List<String>> getCategories() async {
    final managedCategoriesFuture = getManagedCategories();
    final productsFuture = getProducts();
    final managedCategories = await managedCategoriesFuture;
    final products = await productsFuture;
    final categories = <String>{
      ...managedCategories,
      ...products.map((product) => product.category),
    };
    return categories.toList()..sort((a, b) => a.compareTo(b));
  }

  @override
  Future<List<String>> getManagedCategories() async {
    final categoryDocuments = await _categories.get();
    final categories = <String>{
      ...categoryDocuments.docs.map((document) {
        final name = document.data()['name'];
        if (name is! String) {
          throw FormatException(
            'Firestore category "${document.id}" must have a string name.',
          );
        }
        return name;
      }),
    };
    return categories.toList()..sort((a, b) => a.compareTo(b));
  }

  @override
  Future<void> createCategory(String name) async {
    final normalizedName = name.trim();
    if (normalizedName.isEmpty || normalizedName.length > 60) {
      throw ArgumentError.value(
        name,
        'name',
        'Category names must contain 1 to 60 characters.',
      );
    }

    final documentId = base64Url
        .encode(utf8.encode(normalizedName.toLowerCase()))
        .replaceAll('=', '');
    final document = _categories.doc(documentId);
    final existing = await document.get();
    if (existing.exists) return;

    await document.set({
      'name': normalizedName,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<Product?> getProductById(String id) async {
    final snapshot = await _products.doc(id).get();
    if (!snapshot.exists) return null;
    final data = snapshot.data();
    if (data == null) return null;
    return productFromFirestore(snapshot.id, data);
  }

  @override
  Future<Product> saveProduct(Product product) async {
    final document = product.id.isEmpty
        ? _products.doc()
        : _products.doc(product.id);
    await createCategory(product.category);
    final existing = await document.get();
    final existingCreatedAt = existing.data()?['createdAt'];
    final createdAt = product.createdAt ??
        (existingCreatedAt is Timestamp ? existingCreatedAt.toDate() : null);
    final data = productToFirestore(
      product.copyWith(createdAt: createdAt),
    );
    data['createdAt'] = createdAt == null
        ? FieldValue.serverTimestamp()
        : Timestamp.fromDate(createdAt);
    await document.set(data);
    return product.copyWith(
      id: document.id,
      createdAt: createdAt ?? DateTime.now(),
    );
  }

  @override
  Future<void> deleteProduct(String id) => _products.doc(id).delete();
}
