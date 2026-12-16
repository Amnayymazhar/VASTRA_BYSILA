import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vastra_bysila/public/catalog/application/catalog_controller.dart';

import 'support/test_providers.dart';

void main() {
  test('home trending uses newest active products across audiences', () async {
    final container = ProviderContainer(overrides: testRepositoryOverrides);
    addTearDown(container.dispose);

    await container.read(catalogProductsProvider.future);
    final products = container.read(homeTrendingProvider).valueOrNull!;

    expect(products.map((product) => product.name), [
      'Studio Hoodie',
      'Studio Jacket',
    ]);
    expect(products.map((product) => product.audience), contains('Men'));
    expect(products.map((product) => product.audience), contains('Women'));
  });
}
