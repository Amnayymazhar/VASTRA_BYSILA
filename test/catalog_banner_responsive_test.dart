import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vastra_bysila/core/widgets/app_button.dart';
import 'package:vastra_bysila/core/theme/app_theme.dart';
import 'package:vastra_bysila/public/catalog/presentation/catalog_page.dart'
    show CatalogHeroBanner;

void main() {
  final cases = <(String, Size, double, String, double)>[
    ('desktop hero', const Size(1440, 900), 1, 'The Spring Edit', 220),
    ('phone hero', const Size(390, 844), 1, 'Spring Essentials', 160),
    (
      'compact large-text hero',
      const Size(280, 653),
      1.5,
      'Spring Essentials',
      160,
    ),
  ];

  for (final (name, size, textScale, title, maxButtonWidth) in cases) {
    testWidgets('$name remains readable without layout overflow', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.light(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(textScale),
                disableAnimations: true,
              ),
              child: child!,
            ),
            home: const Scaffold(body: CatalogHeroBanner()),
          ),
        ),
      );
      await tester.pump();

      final exception = tester.takeException();
      expect(exception, isNull);
      expect(find.text(title), findsOneWidget);
      expect(
        tester.getSize(find.byType(AppButton).first).width,
        lessThanOrEqualTo(maxButtonWidth),
      );
    });
  }
}
