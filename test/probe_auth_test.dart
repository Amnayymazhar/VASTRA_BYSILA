import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vastra_bysila/auth/presentation/login_page.dart';
import 'package:vastra_bysila/auth/presentation/signup_page.dart';
import 'package:vastra_bysila/core/theme/app_theme.dart';
import 'support/test_providers.dart';

Widget _wrap(Widget child) => ProviderScope(
  overrides: testRepositoryOverrides,
  child: MaterialApp(theme: AppTheme.light(), home: child),
);

void main() {
  testWidgets('probe login layout + shake', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_wrap(const LoginPage()));
    // Step frame-by-frame through entrance animations (like a real run)
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      final e = tester.takeException();
      if (e != null) {
        // ignore: avoid_print
        print('LOGIN frame $i exception: $e');
      }
    }
    // Tap Sign in with empty fields -> validation error + shake
    await tester.ensureVisible(find.text('Sign in'));
    await tester.tap(find.text('Sign in'));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      final e = tester.takeException();
      if (e != null) {
        // ignore: avoid_print
        print('LOGIN shake frame $i exception: $e');
      }
    }
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('probe signup layout + shake', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_wrap(const SignupPage()));
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      final e = tester.takeException();
      if (e != null) {
        // ignore: avoid_print
        print('SIGNUP frame $i exception: $e');
      }
    }
    await tester.ensureVisible(find.text('Create account'));
    await tester.tap(find.text('Create account'));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      final e = tester.takeException();
      if (e != null) {
        // ignore: avoid_print
        print('SIGNUP shake frame $i exception: $e');
      }
    }
    expect(tester.takeException(), isNull);
  });
}
