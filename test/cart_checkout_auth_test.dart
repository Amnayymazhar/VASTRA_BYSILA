import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vastra_bysila/auth/application/auth_controller.dart';
import 'package:vastra_bysila/core/router/app_routes.dart';
import 'package:vastra_bysila/core/theme/app_theme.dart';
import 'package:vastra_bysila/public/cart/application/cart_controller.dart';
import 'package:vastra_bysila/public/cart/presentation/cart_page.dart';
import 'package:vastra_bysila/shared/models/order.dart';

import 'support/test_providers.dart';

void main() {
  testWidgets('checkout saves the address and includes it on the new order', (
    tester,
  ) async {
    final submittedOrders = <CustomOrder>[];
    final container = ProviderContainer(
      overrides: testRepositoryOverridesFor(
        signedInUser: testBuyer,
        onCreateOrders: submittedOrders.addAll,
      ),
    );
    addTearDown(container.dispose);
    container
        .read(cartProvider.notifier)
        .addProduct(product: testProducts.first, size: 'M', quantity: 1);
    await container.read(authControllerProvider.future);

    final router = GoRouter(
      initialLocation: AppRoutes.buyerBag,
      routes: [
        GoRoute(path: AppRoutes.buyerBag, builder: (_, _) => const CartPage()),
        GoRoute(
          path: AppRoutes.buyerOrders,
          builder: (_, _) => const Scaffold(body: Text('Orders')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: AppTheme.light(),
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Submit order request'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Delivery address'), findsOneWidget);

    Future<void> enterAddressField(String field, String value) async {
      await tester.enterText(
        find.byKey(ValueKey('delivery-address-$field')),
        value,
      );
    }

    await enterAddressField('phone', '+923001234567');
    await enterAddressField('addressLine1', '12 Main Street');
    await enterAddressField('city', 'Lahore');
    await enterAddressField('state', 'Punjab');
    await enterAddressField('postalCode', '54000');
    await enterAddressField('country', 'Pakistan');
    await tester.tap(find.text('Save and continue'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(submittedOrders, hasLength(1));
    expect(
      submittedOrders.single.deliveryAddress?.addressLine1,
      '12 Main Street',
    );
    expect(
      container
          .read(authControllerProvider)
          .valueOrNull
          ?.savedDeliveryAddress
          ?.addressLine1,
      '12 Main Street',
    );
  });

  testWidgets('guest checkout keeps the bag as the post-auth destination', (
    tester,
  ) async {
    final container = ProviderContainer(overrides: testRepositoryOverrides);
    addTearDown(container.dispose);
    container
        .read(cartProvider.notifier)
        .addProduct(product: testProducts.first, size: 'M', quantity: 1);
    await container.read(authControllerProvider.future);

    final router = GoRouter(
      initialLocation: AppRoutes.buyerBag,
      routes: [
        GoRoute(path: AppRoutes.buyerBag, builder: (_, _) => const CartPage()),
        GoRoute(
          path: AppRoutes.login,
          builder: (_, state) => Scaffold(
            body: Text(state.uri.queryParameters['returnTo'] ?? 'no return'),
          ),
        ),
        GoRoute(
          path: AppRoutes.signup,
          builder: (_, state) => Scaffold(
            body: Text(state.uri.queryParameters['returnTo'] ?? 'no return'),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: AppTheme.light(),
          routerConfig: router,
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Submit order request'));
    await tester.pump();

    expect(find.text('Create account'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(router.routeInformationProvider.value.uri.path, AppRoutes.login);
    expect(
      router.routeInformationProvider.value.uri.queryParameters['returnTo'],
      '${AppRoutes.buyerBag}?checkout=1',
    );
  });
}
