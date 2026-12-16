import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vastra_bysila/public/cart/application/cart_controller.dart';
import 'package:vastra_bysila/shared/models/product.dart';

void main() {
  const product = Product(
    id: 'tee-1',
    name: 'Everyday Tee',
    category: 'Tops',
    audience: 'Unisex',
    description: 'A cotton tee.',
    basePrice: 25,
    silhouette: GarmentSilhouette.tee,
    availableSizes: ['S', 'M', 'L'],
    leadTimeDays: 5,
  );

  test(
    'combines matching product and size while keeping other sizes separate',
    () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final cart = container.read(cartProvider.notifier);

      cart.addProduct(product: product, size: 'M', quantity: 2);
      cart.addProduct(product: product, size: 'M', quantity: 1);
      cart.addProduct(product: product, size: 'L', quantity: 1);

      expect(container.read(cartProvider), hasLength(2));
      expect(container.read(cartProvider)[0].quantity, 3);
      expect(container.read(cartProvider)[1].size, 'L');
    },
  );

  test('updates quantities, removes lines, and caps quantities at 99', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final cart = container.read(cartProvider.notifier);

    cart.addProduct(product: product, size: 'M', quantity: 99);
    cart.addProduct(product: product, size: 'M', quantity: 1);
    expect(container.read(cartProvider).single.quantity, 99);

    cart.updateQuantity(productId: product.id, size: 'M', quantity: 3);
    expect(container.read(cartProvider).single.quantity, 3);

    cart.updateQuantity(productId: product.id, size: 'M', quantity: 0);
    expect(container.read(cartProvider), isEmpty);
  });

  test('refreshes product details without changing selected size or quantity', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final cart = container.read(cartProvider.notifier);
    cart.addProduct(product: product, size: 'M', quantity: 2);
    final updatedProduct = product.copyWith(
      name: 'Updated Tee',
      basePrice: 30,
    );

    cart.replaceProducts({product.id: updatedProduct});

    final item = container.read(cartProvider).single;
    expect(item.product.name, 'Updated Tee');
    expect(item.total, 60);
    expect(item.size, 'M');
    expect(item.quantity, 2);
  });
}
