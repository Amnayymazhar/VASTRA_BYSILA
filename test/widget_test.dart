import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vastra_bysila/app.dart';

import 'support/test_providers.dart';

void main() {
  testWidgets('VastraApp renders splash screen and transitions to onboarding', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      ProviderScope(
        overrides: testRepositoryOverrides,
        child: const VastraApp(),
      ),
    );
    expect(find.text('vastra'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 2));
    expect(find.text('Skip'), findsOneWidget);
  });
}
