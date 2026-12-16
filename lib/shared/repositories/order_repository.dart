import 'package:vastra_bysila/shared/models/order.dart';
import 'package:vastra_bysila/shared/models/order_status.dart';

/// Data operations for creating, viewing, and updating customer orders.
abstract class OrderRepository {
  Future<List<CustomOrder>> getOrders();
  Future<List<CustomOrder>> getOrdersForCustomer(String customerId);
  Future<CustomOrder?> getOrderById(String id);
  Future<CustomOrder> createOrder(CustomOrder order);
  Future<List<CustomOrder>> createOrders(List<CustomOrder> orders);
  Future<CustomOrder> updateOrder(CustomOrder order);
  Future<CustomOrder> updateOrderStatus(String id, OrderStatus status);
}
