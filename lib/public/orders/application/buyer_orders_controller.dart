import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vastra_bysila/auth/application/auth_controller.dart';
import 'package:vastra_bysila/shared/models/order.dart';
import 'package:vastra_bysila/shared/providers/repository_providers.dart';

/// Loads orders for the signed-in buyer, or an empty list when signed out.
final buyerOrdersProvider = FutureProvider<List<CustomOrder>>((ref) async {
  final user = ref.watch(authControllerProvider).valueOrNull;
  if (user == null) return [];
  return ref.read(orderRepositoryProvider).getOrdersForCustomer(user.id);
});

/// Loads one order by its document ID for the buyer's detail screen.
final buyerOrderDetailProvider =
    FutureProvider.family<CustomOrder?, String>((ref, id) async {
  return ref.read(orderRepositoryProvider).getOrderById(id);
});
