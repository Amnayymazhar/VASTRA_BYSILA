import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vastra_bysila/admin/shell/admin_shell.dart';
import 'package:vastra_bysila/core/router/app_routes.dart';
import 'package:vastra_bysila/core/theme/app_theme.dart';
import 'package:vastra_bysila/core/widgets/floating_pill_nav.dart';

GoRouter _createRouter(String initialLocation) {
  Widget page(String title) => Scaffold(body: Center(child: Text(title)));

  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AdminShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.adminDashboard,
                builder: (_, _) => page('Dashboard page'),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.adminOrders,
                builder: (_, _) => page('Orders page'),
                routes: [
                  GoRoute(
                    path: ':orderId',
                    builder: (_, state) =>
                        page('Order ${state.pathParameters['orderId']}'),
                  ),
                ],
              ),
              GoRoute(
                path: AppRoutes.adminOrderForm,
                builder: (_, _) => page('Order form page'),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.adminProducts,
                builder: (_, _) => page('Products page'),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.adminSettings,
                builder: (_, _) => page('Settings page'),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

void main() {
  for (final location in [
    AppRoutes.adminDashboard,
    AppRoutes.adminOrders,
    AppRoutes.adminProducts,
    AppRoutes.adminSettings,
  ]) {
    testWidgets('shows admin navigation at $location', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final router = _createRouter(location);
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.light(), routerConfig: router),
      );
      await tester.pumpAndSettle();

      expect(find.byType(FloatingPillNav), findsOneWidget);
    });
  }

  for (final location in [
    '${AppRoutes.adminOrders}/ORD-1041',
    AppRoutes.adminOrderForm,
  ]) {
    testWidgets('hides admin navigation at $location', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final router = _createRouter(location);
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.light(), routerConfig: router),
      );
      await tester.pumpAndSettle();

      expect(find.byType(FloatingPillNav), findsNothing);
    });
  }
}
