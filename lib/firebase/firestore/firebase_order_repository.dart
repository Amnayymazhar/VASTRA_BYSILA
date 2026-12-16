import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:vastra_bysila/firebase/firestore/firestore_mappers.dart';
import 'package:vastra_bysila/shared/models/order.dart';
import 'package:vastra_bysila/shared/models/order_status.dart';
import 'package:vastra_bysila/shared/repositories/order_repository.dart';

/// Stores orders in Firestore and keeps their status changes consistent.
class FirebaseOrderRepository implements OrderRepository {
  FirebaseOrderRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _orders =>
      _firestore.collection('orders');

  @override
  Future<List<CustomOrder>> getOrders() async {
    final snapshot = await _orders.orderBy('createdAt', descending: true).get();
    return snapshot.docs
        .map((document) => orderFromFirestore(document.id, document.data()))
        .toList();
  }

  @override
  Future<List<CustomOrder>> getOrdersForCustomer(String customerId) async {
    final snapshot = await _orders
        .where('customerId', isEqualTo: customerId)
        .get();
    final orders = snapshot.docs
        .map((document) => orderFromFirestore(document.id, document.data()))
        .toList();
    orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return orders;
  }

  @override
  Future<CustomOrder?> getOrderById(String id) async {
    final snapshot = await _orders.doc(id).get();
    final data = snapshot.data();
    if (!snapshot.exists || data == null) return null;
    return orderFromFirestore(snapshot.id, data);
  }

  @override
  Future<CustomOrder> createOrder(CustomOrder order) async {
    final document = order.id.isEmpty ? _orders.doc() : _orders.doc(order.id);
    await document.set(orderToFirestore(order));
    return order.copyWith(id: document.id);
  }

  @override
  Future<List<CustomOrder>> createOrders(List<CustomOrder> orders) async {
    // Firestore batches are atomic and have a fixed 500-write limit.
    if (orders.length > 500) {
      throw ArgumentError.value(
        orders.length,
        'orders.length',
        'Firestore batches support at most 500 writes.',
      );
    }

    final batch = _firestore.batch();
    final createdOrders = orders.map((order) {
      final document = order.id.isEmpty ? _orders.doc() : _orders.doc(order.id);
      batch.set(document, orderToFirestore(order));
      return order.copyWith(id: document.id);
    }).toList(growable: false);

    await batch.commit();
    return createdOrders;
  }

  @override
  Future<CustomOrder> updateOrder(CustomOrder order) async {
    if (order.id.isEmpty) {
      throw ArgumentError.value(order.id, 'order.id', 'must not be empty');
    }
    await _orders.doc(order.id).update(orderToFirestore(order));
    return order;
  }

  @override
  Future<CustomOrder> updateOrderStatus(
    String id,
    OrderStatus status,
  ) {
    // Read and update together so concurrent status changes cannot overwrite
    // fields using a stale order snapshot.
    return _firestore.runTransaction((transaction) async {
      final document = _orders.doc(id);
      final snapshot = await transaction.get(document);
      final data = snapshot.data();
      if (!snapshot.exists || data == null) {
        throw StateError('Order $id not found');
      }
      final updated = orderFromFirestore(id, data).copyWith(status: status);
      transaction.update(document, orderToFirestore(updated));
      return updated;
    });
  }
}
