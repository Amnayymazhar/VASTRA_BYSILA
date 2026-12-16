import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vastra_bysila/admin/products/presentation/admin_products_page.dart';
import 'package:vastra_bysila/core/theme/app_theme.dart';

import 'support/test_providers.dart';

void main() {
  testWidgets('product form uses admin categories without audience or type', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: testRepositoryOverrides,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const AdminProductsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add garment'));
    await tester.pumpAndSettle();

    expect(find.text('Audience'), findsNothing);
    expect(find.text('Garment type'), findsNothing);
    await tester.tap(find.byType(DropdownButtonFormField<String>).last);
    await tester.pumpAndSettle();
    expect(find.text('Admin-created'), findsOneWidget);
  });
}
