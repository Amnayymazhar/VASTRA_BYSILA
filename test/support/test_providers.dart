import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vastra_bysila/shared/models/order.dart';
import 'package:vastra_bysila/shared/models/order_status.dart';
import 'package:vastra_bysila/shared/models/product.dart';
import 'package:vastra_bysila/shared/models/delivery_address.dart';
import 'package:vastra_bysila/shared/models/user.dart';
import 'package:vastra_bysila/shared/providers/repository_providers.dart';
import 'package:vastra_bysila/shared/repositories/auth_repository.dart';
import 'package:vastra_bysila/shared/repositories/order_repository.dart';
import 'package:vastra_bysila/shared/repositories/product_repository.dart';

const testBuyer = AppUser(
  id: 'test-buyer',
  name: 'Test Buyer',
  email: 'buyer@example.test',
  role: UserRole.buyer,
);

final testProducts = [
  Product(
    id: 'prod-1',
    name: 'Studio Jacket',
    category: 'Outerwear',
    audience: 'Women',
    description: 'A test garment for widget tests.',
    basePrice: 100,
    silhouette: GarmentSilhouette.jacket,
    availableSizes: ['S', 'M', 'L'],
    leadTimeDays: 5,
    imageAsset: 'assets/images/4_565dc26e-eb81-4683-92ed-aadf2d579fe6.png',
    createdAt: DateTime.utc(2026, 1, 1),
  ),
  Product(
    id: 'prod-2',
    name: 'Studio Hoodie',
    category: 'Outerwear',
    audience: 'Men',
    description: 'A second test garment.',
    basePrice: 75,
    silhouette: GarmentSilhouette.hoodie,
    availableSizes: ['S', 'M', 'L'],
    leadTimeDays: 7,
    imageAsset: 'assets/images/Solid_Charmeuse_Navy_Blue_Saree_2.jpg',
    createdAt: DateTime.utc(2026, 2, 1),
  ),
];

CustomOrder get _testOrder => CustomOrder(
  id: 'ORD-1041',
  customerId: testBuyer.id,
  customerName: testBuyer.name,
  customerHandle: testBuyer.email,
  source: OrderSource.app,
  productId: testProducts.first.id,
  productName: testProducts.first.name,
  silhouette: testProducts.first.silhouette,
  size: 'M',
  quantity: 1,
  notes: '',
  status: OrderStatus.pending,
  createdAt: DateTime.utc(2026, 1, 1),
  deliveryDate: DateTime.utc(2026, 1, 6),
  cost: 60,
  profitPercent: 66.67,
);

List<Override> testRepositoryOverridesFor({
  AppUser? signedInUser,
  void Function(List<CustomOrder> orders)? onCreateOrders,
}) => [
  authRepositoryProvider.overrideWithValue(
    _TestAuthRepository(signedInUser: signedInUser),
  ),
  productRepositoryProvider.overrideWithValue(_TestProductRepository()),
  orderRepositoryProvider.overrideWithValue(
    _TestOrderRepository(onCreateOrders: onCreateOrders),
  ),
];

final testRepositoryOverrides = testRepositoryOverridesFor();

class _TestAuthRepository implements AuthRepository {
  _TestAuthRepository({this.signedInUser});

  final AppUser? signedInUser;

  @override
  Future<AppUser?> getCurrentUser() async => signedInUser;

  @override
  Future<AppUser> login({required String email, required String password}) async =>
      testBuyer;

  @override
  Future<void> logout() async {}

  @override
  Future<void> resetPassword(String email) async {}

  @override
  Future<AppUser> signup({
    required String name,
    required String email,
    required String password,
  }) async => testBuyer;

  @override
  Future<AppUser> updateProfile({
    required String name,
    required String phone,
  }) async => testBuyer.copyWith(name: name, phone: phone);

  @override
  Future<AppUser> saveDeliveryAddress(DeliveryAddress address) async =>
      testBuyer.copyWith(savedDeliveryAddress: address);

  @override
  Future<AppUser> updateStorageProvider(StorageProvider storageProvider) async =>
      testBuyer.copyWith(storageProvider: storageProvider);

  @override
  Stream<AppUser?> watchCurrentUser() => Stream.value(signedInUser);
}

class _TestProductRepository implements ProductRepository {
  @override
  Future<List<String>> getCategories() async =>
      testProducts.map((product) => product.category).toSet().toList();

  @override
  Future<List<String>> getManagedCategories() async => ['Admin-created'];

  @override
  Future<void> createCategory(String name) async {}

  @override
  Future<Product?> getProductById(String id) async {
    for (final product in testProducts) {
      if (product.id == id) return product;
    }
    return null;
  }

  @override
  Future<List<Product>> getProducts({bool includeInactive = false}) async =>
      testProducts
          .where((product) => includeInactive || product.isActive)
          .toList();

  @override
  Future<Product> saveProduct(Product product) async => product;

  @override
  Future<void> deleteProduct(String id) async {}
}

class _TestOrderRepository implements OrderRepository {
  _TestOrderRepository({this.onCreateOrders});

  final void Function(List<CustomOrder> orders)? onCreateOrders;
  final List<CustomOrder> _orders = [_testOrder];

  @override
  Future<List<CustomOrder>> createOrders(List<CustomOrder> orders) async {
    _orders.addAll(orders);
    onCreateOrders?.call(orders);
    return orders;
  }

  @override
  Future<CustomOrder> createOrder(CustomOrder order) async {
    _orders.add(order);
    return order;
  }

  @override
  Future<List<CustomOrder>> getOrders() async => List.of(_orders);

  @override
  Future<List<CustomOrder>> getOrdersForCustomer(String customerId) async =>
      _orders.where((order) => order.customerId == customerId).toList();

  @override
  Future<CustomOrder?> getOrderById(String id) async {
    for (final order in _orders) {
      if (order.id == id) return order;
    }
    return null;
  }

  @override
  Future<CustomOrder> updateOrder(CustomOrder order) async => order;

  @override
  Future<CustomOrder> updateOrderStatus(
    String id,
    OrderStatus status,
  ) async => _testOrder.copyWith(status: status);
}
