import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vastra_bysila/admin/dashboard/presentation/admin_dashboard_page.dart';
import 'package:vastra_bysila/admin/order_form/presentation/admin_order_form_page.dart';
import 'package:vastra_bysila/admin/orders/presentation/admin_order_detail_page.dart';
import 'package:vastra_bysila/admin/orders/presentation/admin_orders_page.dart';
import 'package:vastra_bysila/admin/products/presentation/admin_products_page.dart';
import 'package:vastra_bysila/admin/settings/presentation/admin_settings_page.dart';
import 'package:vastra_bysila/core/theme/app_theme.dart';
import 'support/test_providers.dart';

Future<void> _pumpPage(
  WidgetTester tester, {
  required Widget page,
  required Size size,
  required double textScale,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;

  await tester.pumpWidget(
    ProviderScope(
      overrides: testRepositoryOverrides,
      child: MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
            disableAnimations: true,
          ),
          child: child!,
        ),
        home: page,
      ),
    ),
  );

  await tester.pump(const Duration(milliseconds: 400));
  final exception = tester.takeException();
  expect(exception, isNull, reason: 'Unexpected layout overflow or error');
}

void main() {
  final viewports = <(String, Size, double)>[
    ('standard phone', const Size(390, 844), 1.0),
    ('small phone', const Size(320, 568), 1.0),
    ('fold / extra narrow', const Size(280, 653), 1.5),
    ('small phone, 200% text', const Size(320, 568), 2.0),
    ('large text', const Size(390, 844), 2.0),
    ('landscape phone', const Size(844, 390), 1.3),
    ('tablet', const Size(1024, 1366), 1.0),
    ('desktop', const Size(1440, 900), 1.0),
  ];

  final pages = <(String, Widget Function())>[
    ('AdminDashboardPage', () => const AdminDashboardPage()),
    ('AdminOrdersPage', () => const AdminOrdersPage()),
    ('AdminOrderDetailPage', () => const AdminOrderDetailPage(orderId: 'ORD-1041')),
    ('AdminOrderFormPage', () => const AdminOrderFormPage()),
    ('AdminProductsPage', () => const AdminProductsPage()),
    ('AdminSettingsPage', () => const AdminSettingsPage()),
  ];

  for (final (pageName, builder) in pages) {
    group('$pageName responsive layout', () {
      for (final (vpName, size, scale) in viewports) {
        testWidgets(vpName, (tester) async {
          addTearDown(tester.view.reset);
          await _pumpPage(
            tester,
            page: builder(),
            size: size,
            textScale: scale,
          );
        });
      }
    });
  }
}
