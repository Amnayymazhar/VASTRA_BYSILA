import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vastra_bysila/core/theme/app_theme.dart';
import 'package:vastra_bysila/core/widgets/demo_image.dart';
import 'package:vastra_bysila/public/catalog/presentation/catalog_page.dart';

import 'support/test_providers.dart';

void main() {
  testWidgets('home shows latest categories without audience tabs', (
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
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: const CatalogPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Trending Now'), findsOneWidget);
    expect(find.text('Categories'), findsOneWidget);
    expect(find.text('Men'), findsNothing);
    expect(find.text('Women'), findsNothing);
    expect(find.text('Studio Hoodie'), findsWidgets);
    expect(
      tester.getTopLeft(find.text('Categories')).dy,
      lessThan(tester.getTopLeft(find.text('Trending Now')).dy),
    );
    expect(
      tester.getTopLeft(find.byType(CatalogHeroBanner)).dy,
      greaterThan(tester.getBottomLeft(find.byType(TextField).first).dy),
    );

    final categoryImages = tester
        .widgetList<DemoImage>(find.byType(DemoImage))
        .where((image) => image.size == 64);
    expect(
      categoryImages.map((image) => image.imageAsset),
      contains('assets/images/Solid_Charmeuse_Navy_Blue_Saree_2.jpg'),
    );
  });
}
