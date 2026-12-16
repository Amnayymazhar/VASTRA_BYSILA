import 'package:flutter/foundation.dart' show DiagnosticLevel;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vastra_bysila/core/theme/app_theme.dart';
import 'package:vastra_bysila/public/product_detail/presentation/product_detail_page.dart';
import 'support/test_providers.dart';

/// Pumps the product detail page at [size] / [textScale], scrolls it to
/// the bottom (revealing the sticky bar and related products) and asserts
/// nothing overflowed. Any RenderFlex overflow fails the test.
Future<void> pumpDetailPage(
  WidgetTester tester, {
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
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: const ProductDetailPage(productId: 'prod-1'),
      ),
    ),
  );

  // Fake repository delays (100-220ms) + entrance animations. No
  // pumpAndSettle: the parallax circles animate forever by design.
  await tester.pump(const Duration(milliseconds: 400));
  final restException = tester.takeException();
  if (restException != null) {
    // ignore: avoid_print
    print((restException as FlutterError)
        .toStringDeep(minLevel: DiagnosticLevel.info));
  }
  expect(restException, isNull, reason: 'overflow at rest');

  // Scroll to the bottom in steps so the sticky bar shows and the
  // related-products section is laid out.
  for (var i = 0; i < 6; i++) {
    await tester.drag(
      find.byType(CustomScrollView),
      const Offset(0, -800),
    );
    await tester.pump(const Duration(milliseconds: 300));
    final exception = tester.takeException();
    if (exception != null) {
      // ignore: avoid_print
      print(exception.toString());
    }
    expect(exception, isNull, reason: 'overflow while scrolled (step $i)');
    if (exception != null) break;
  }

  expect(find.text('Add to Bag'), findsWidgets);
}

void main() {
  group('ProductDetailPage responsive layout', () {
    final cases = <(String, Size, double)>[
      ('standard phone', const Size(390, 844), 1.0),
      ('small phone', const Size(320, 568), 1.0),
      ('fold / extra narrow', const Size(280, 653), 1.5),
      ('small phone, 200% text', const Size(320, 568), 2.0),
      ('large text', const Size(390, 844), 2.0),
      ('landscape phone', const Size(844, 390), 1.3),
      ('tablet', const Size(1024, 1366), 1.0),
    ];

    for (final (name, size, scale) in cases) {
      testWidgets(name, (tester) async {
        addTearDown(tester.view.reset);
        await pumpDetailPage(tester, size: size, textScale: scale);
      });
    }
  });
}
