import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vastra_bysila/admin/products/presentation/admin_products_page.dart';
import 'package:vastra_bysila/core/theme/app_theme.dart';
import 'package:vastra_bysila/public/catalog/application/catalog_controller.dart';
import 'package:vastra_bysila/public/catalog/presentation/explore_page.dart';
import 'package:vastra_bysila/public/orders/application/buyer_orders_controller.dart';
import 'package:vastra_bysila/shared/models/product.dart';

Widget _testApp(Widget page, List<Override> overrides) {
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp(
      theme: AppTheme.light(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: child!,
      ),
      home: page,
    ),
  );
}

Future<void> _pullToRefresh(WidgetTester tester) async {
  final scrollable = find.descendant(
    of: find.byType(RefreshIndicator),
    matching: find.byType(ListView),
  );
  await tester.drag(scrollable.first, const Offset(0, 400));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('explore refresh reloads catalog, categories, and order badge', (
    tester,
  ) async {
    var productLoads = 0;
    var categoryLoads = 0;
    var orderLoads = 0;

    await tester.pumpWidget(
      _testApp(const ExplorePage(), [
        catalogProductsProvider.overrideWith((ref) async {
          productLoads++;
          return <Product>[];
        }),
        catalogCategoriesProvider.overrideWith((ref) async {
          categoryLoads++;
          return <String>[];
        }),
        buyerOrdersProvider.overrideWith((ref) async {
          orderLoads++;
          return [];
        }),
      ]),
    );
    await tester.pumpAndSettle();

    await _pullToRefresh(tester);

    expect(productLoads, greaterThanOrEqualTo(2));
    expect(categoryLoads, greaterThanOrEqualTo(2));
    expect(orderLoads, greaterThanOrEqualTo(2));
  });

  testWidgets('admin products refresh works when the list is empty', (
    tester,
  ) async {
    var adminProductLoads = 0;
    var catalogProductLoads = 0;

    await tester.pumpWidget(
      _testApp(const AdminProductsPage(), [
        adminProductsProvider.overrideWith((ref) async {
          adminProductLoads++;
          return <Product>[];
        }),
        catalogProductsProvider.overrideWith((ref) async {
          catalogProductLoads++;
          return <Product>[];
        }),
      ]),
    );
    await tester.pumpAndSettle();

    await _pullToRefresh(tester);

    expect(adminProductLoads, greaterThanOrEqualTo(2));
    expect(catalogProductLoads, 1);
  });
}
