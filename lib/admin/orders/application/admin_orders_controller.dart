import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vastra_bysila/admin/dashboard/application/admin_dashboard_controller.dart';
import 'package:vastra_bysila/shared/models/order.dart';
import 'package:vastra_bysila/shared/models/order_status.dart';
import 'package:vastra_bysila/shared/providers/repository_providers.dart';

/// Holds the optional status selected in the admin order filters.
final adminOrderFilterProvider = StateProvider<OrderStatus?>((ref) => null);

/// Applies the current status filter while preserving loading and error states.
final adminFilteredOrdersProvider = Provider<AsyncValue<List<CustomOrder>>>((ref) {
  final ordersAsync = ref.watch(adminAllOrdersProvider);
  final filter = ref.watch(adminOrderFilterProvider);

  return ordersAsync.whenData((orders) {
    if (filter == null) return orders;
    return orders.where((o) => o.status == filter).toList();
  });
});

final adminOrderDetailProvider =
    FutureProvider.family<CustomOrder?, String>((ref, id) async {
  return ref.read(orderRepositoryProvider).getOrderById(id);
});
