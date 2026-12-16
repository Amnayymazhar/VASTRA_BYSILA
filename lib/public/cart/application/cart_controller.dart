import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vastra_bysila/shared/models/product.dart';

/// One product-and-size combination currently held in the buyer's bag.
class CartItem {
  const CartItem({
    required this.product,
    required this.size,
    required this.quantity,
  });

  final Product product;
  final String size;
  final int quantity;

  double get total => product.basePrice * quantity;

  CartItem copyWith({int? quantity}) {
    return CartItem(
      product: product,
      size: size,
      quantity: quantity ?? this.quantity,
    );
  }
}

class CartController extends Notifier<List<CartItem>> {
  @override
  List<CartItem> build() => const [];

  void addProduct({
    required Product product,
    required String size,
    required int quantity,
  }) {
    if (quantity < 1) {
      throw ArgumentError.value(quantity, 'quantity', 'must be positive');
    }

    final index = state.indexWhere(
      (item) => item.product.id == product.id && item.size == size,
    );
    // The same garment in different sizes stays as separate cart lines.
    if (index < 0) {
      state = [
        ...state,
        CartItem(
          product: product,
          size: size,
          quantity: quantity.clamp(1, 99).toInt(),
        ),
      ];
      return;
    }

    final updated = [...state];
    updated[index] = updated[index].copyWith(
      quantity: (updated[index].quantity + quantity).clamp(1, 99).toInt(),
    );
    state = updated;
  }

  void updateQuantity({
    required String productId,
    required String size,
    required int quantity,
  }) {
    final index = state.indexWhere(
      (item) => item.product.id == productId && item.size == size,
    );
    if (index < 0) return;

    if (quantity < 1) {
      removeProduct(productId: productId, size: size);
      return;
    }

    final updated = [...state];
    updated[index] = updated[index].copyWith(
      quantity: quantity.clamp(1, 99).toInt(),
    );
    state = updated;
  }

  void removeProduct({required String productId, required String size}) {
    state = state
        .where(
          (item) => item.product.id != productId || item.size != size,
        )
        .toList(growable: false);
  }

  void replaceProducts(Map<String, Product> products) {
    state = [
      for (final item in state)
        CartItem(
          product: products[item.product.id] ?? item.product,
          size: item.size,
          quantity: item.quantity,
        ),
    ];
  }

  void clear() => state = const [];
}

final cartProvider = NotifierProvider<CartController, List<CartItem>>(
  CartController.new,
);
