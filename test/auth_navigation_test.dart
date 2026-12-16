import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vastra_bysila/auth/application/auth_controller.dart';
import 'package:vastra_bysila/core/router/app_router.dart';
import 'package:vastra_bysila/core/router/app_routes.dart';
import 'package:vastra_bysila/core/theme/app_theme.dart';
import 'package:vastra_bysila/onboarding/presentation/onboarding_page.dart';
import 'package:vastra_bysila/onboarding/presentation/splash_page.dart';
import 'package:vastra_bysila/shared/models/user.dart';

import 'support/test_providers.dart';

void main() {
  testWidgets('skipping mobile onboarding opens the buyer store', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: AppRoutes.onboarding,
      routes: [
        GoRoute(
          path: AppRoutes.onboarding,
          builder: (_, _) => const OnboardingPage(),
        ),
        GoRoute(
          path: AppRoutes.buyerCatalog,
          builder: (_, _) => const Scaffold(body: Text('buyer storefront')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp.router(
          theme: AppTheme.light(),
          routerConfig: router,
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(find.text('buyer storefront'), findsOneWidget);
    expect(
      (await SharedPreferences.getInstance()).getBool('onboarding_completed'),
      isTrue,
    );
  });

  testWidgets('first app launch shows onboarding before the buyer home', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final router = GoRouter(
      initialLocation: AppRoutes.splash,
      routes: [
        GoRoute(path: AppRoutes.splash, builder: (_, _) => const SplashPage()),
        GoRoute(
          path: AppRoutes.onboarding,
          builder: (_, _) => const Scaffold(body: Text('onboarding screen')),
        ),
        GoRoute(
          path: AppRoutes.buyerCatalog,
          builder: (_, _) => const Scaffold(body: Text('buyer home')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(
            () => _StubAuthController(() async => null),
          ),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light(),
          routerConfig: router,
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.text('onboarding screen'), findsOneWidget);
  });

  testWidgets('later app launches open the buyer home directly', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    final router = GoRouter(
      initialLocation: AppRoutes.splash,
      routes: [
        GoRoute(path: AppRoutes.splash, builder: (_, _) => const SplashPage()),
        GoRoute(
          path: AppRoutes.onboarding,
          builder: (_, _) => const Scaffold(body: Text('onboarding screen')),
        ),
        GoRoute(
          path: AppRoutes.buyerCatalog,
          builder: (_, _) => const Scaffold(body: Text('buyer home')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(
            () => _StubAuthController(() async => null),
          ),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light(),
          routerConfig: router,
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.text('buyer home'), findsOneWidget);
    expect(find.text('onboarding screen'), findsNothing);
  });

  testWidgets('failed login stays on the login screen', (tester) async {
    final container = ProviderContainer(
      overrides: [
        authControllerProvider.overrideWith(_FailedLoginController.new),
      ],
    );
    addTearDown(container.dispose);

    final router = container.read(appRouterProvider);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: AppTheme.light(),
          routerConfig: router,
        ),
      ),
    );
    await container.read(authControllerProvider.future);
    router.go(AppRoutes.login);
    await tester.pump();

    await container
        .read(authControllerProvider.notifier)
        .login(email: 'wrong@example.test', password: 'bad-password');
    await tester.pump();

    expect(router.routeInformationProvider.value.uri.path, AppRoutes.login);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('successful login keeps the router and navigates to splash', (
    tester,
  ) async {
    final container = ProviderContainer(overrides: testRepositoryOverrides);
    addTearDown(container.dispose);

    final router = container.read(appRouterProvider);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: AppTheme.light(),
          routerConfig: router,
        ),
      ),
    );
    await container.read(authControllerProvider.future);
    await tester.pump();

    router.go(AppRoutes.login);
    await tester.pump();
    expect(router.routeInformationProvider.value.uri.path, AppRoutes.login);

    final login = container
        .read(authControllerProvider.notifier)
        .login(email: 'buyer@example.test', password: 'password');
    await tester.pump();
    expect(container.read(appRouterProvider), same(router));
    await login;
    await tester.pump();
    expect(router.routeInformationProvider.value.uri.path, AppRoutes.splash);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('successful signup navigates to splash', (tester) async {
    final container = ProviderContainer(overrides: testRepositoryOverrides);
    addTearDown(container.dispose);

    final router = container.read(appRouterProvider);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: AppTheme.light(),
          routerConfig: router,
        ),
      ),
    );
    await container.read(authControllerProvider.future);
    router.go(AppRoutes.signup);
    await tester.pump();

    await container
        .read(authControllerProvider.notifier)
        .signup(
          name: 'Test Buyer',
          email: 'new@example.test',
          password: 'secure-password',
        );
    await tester.pump();

    expect(container.read(appRouterProvider), same(router));
    expect(router.routeInformationProvider.value.uri.path, AppRoutes.splash);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets(
    'splash waits for auth and routes signed-in users to their home',
    (tester) async {
      SharedPreferences.setMockInitialValues({'onboarding_completed': true});
      final authCompleter = Completer<AppUser?>();
      final router = GoRouter(
        initialLocation: AppRoutes.splash,
        routes: [
          GoRoute(
            path: AppRoutes.splash,
            builder: (_, _) => const SplashPage(),
          ),
          GoRoute(
            path: AppRoutes.onboarding,
            builder: (_, _) => const Scaffold(body: Text('onboarding screen')),
          ),
          GoRoute(
            path: AppRoutes.buyerCatalog,
            builder: (_, _) => const Scaffold(body: Text('buyer home')),
          ),
          GoRoute(
            path: AppRoutes.adminDashboard,
            builder: (_, _) => const Scaffold(body: Text('admin home')),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authControllerProvider.overrideWith(
              () => _StubAuthController(() => authCompleter.future),
            ),
          ],
          child: MaterialApp.router(
            theme: AppTheme.light(),
            routerConfig: router,
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 2));

      expect(find.text('onboarding screen'), findsNothing);

      authCompleter.complete(testBuyer);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();

      expect(find.text('buyer home'), findsOneWidget);
      expect(find.text('onboarding screen'), findsNothing);
    },
  );

  testWidgets('first app launch shows onboarding before signed-in home', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final router = GoRouter(
      initialLocation: AppRoutes.splash,
      routes: [
        GoRoute(path: AppRoutes.splash, builder: (_, _) => const SplashPage()),
        GoRoute(
          path: AppRoutes.onboarding,
          builder: (_, _) => const Scaffold(body: Text('onboarding screen')),
        ),
        GoRoute(
          path: AppRoutes.buyerCatalog,
          builder: (_, _) => const Scaffold(body: Text('buyer home')),
        ),
        GoRoute(
          path: AppRoutes.adminDashboard,
          builder: (_, _) => const Scaffold(body: Text('admin home')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(
            () => _StubAuthController(() async => testBuyer),
          ),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light(),
          routerConfig: router,
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.text('onboarding screen'), findsOneWidget);
  });
}

class _StubAuthController extends AuthController {
  _StubAuthController(this.loadUser);

  final Future<AppUser?> Function() loadUser;

  @override
  Future<AppUser?> build() => loadUser();
}

class _FailedLoginController extends AuthController {
  @override
  Future<AppUser?> build() async => null;

  @override
  Future<AppUser?> login({
    required String email,
    required String password,
  }) async {
    state = AsyncError(StateError('Invalid credentials.'), StackTrace.current);
    return null;
  }
}
