import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vastra_bysila/shared/models/order.dart';
import 'package:vastra_bysila/shared/models/order_status.dart';
import 'package:vastra_bysila/shared/providers/repository_providers.dart';

/// The order totals and counts displayed across the admin dashboard.
class DashboardSummary {
  const DashboardSummary({
    required this.totalRequestedValue,
    required this.estimatedCost,
    required this.potentialProfit,
    required this.pendingCount,
    required this.inProgressCount,
    required this.deliveredCount,
    required this.dueThisWeek,
  });

  final double totalRequestedValue;
  final double estimatedCost;
  final double potentialProfit;
  final int pendingCount;
  final int inProgressCount;
  final int deliveredCount;
  final List<CustomOrder> dueThisWeek;
}

final adminAllOrdersProvider = FutureProvider<List<CustomOrder>>((ref) async {
  return ref.read(orderRepositoryProvider).getOrders();
});

final adminDashboardProvider = Provider<AsyncValue<DashboardSummary>>((ref) {
  final ordersAsync = ref.watch(adminAllOrdersProvider);
  return ordersAsync.whenData((orders) {
    double requestedValue = 0;
    double cost = 0;
    int pending = 0;
    int inProgress = 0;
    int delivered = 0;
    final dueThisWeek = <CustomOrder>[];

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final weekEnd = today.add(const Duration(days: 7));

    // Derive dashboard figures from the same order list to keep them in sync.
    for (final o in orders) {
      if (o.status != OrderStatus.cancelled) {
        requestedValue += o.sellingPrice;
        cost += o.cost;
      }
      switch (o.status) {
        case OrderStatus.pending:
          pending++;
        case OrderStatus.inProgress:
        case OrderStatus.qualityCheck:
          inProgress++;
        case OrderStatus.delivered:
          delivered++;
        case OrderStatus.cancelled:
          break;
      }
      if (!o.status.isTerminal &&
          !o.deliveryDate.isBefore(today) &&
          !o.deliveryDate.isAfter(weekEnd)) {
        dueThisWeek.add(o);
      }
    }

    return DashboardSummary(
      totalRequestedValue: requestedValue,
      estimatedCost: cost,
      potentialProfit: requestedValue - cost,
      pendingCount: pending,
      inProgressCount: inProgress,
      deliveredCount: delivered,
      dueThisWeek: dueThisWeek,
    );
  });
});
