import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vastra_bysila/admin/dashboard/presentation/admin_dashboard_page.dart';
import 'package:vastra_bysila/admin/order_form/presentation/admin_order_form_page.dart';
import 'package:vastra_bysila/admin/orders/presentation/admin_order_detail_page.dart';
import 'package:vastra_bysila/admin/orders/presentation/admin_orders_page.dart';
import 'package:vastra_bysila/admin/products/presentation/admin_products_page.dart';
import 'package:vastra_bysila/admin/settings/presentation/admin_settings_page.dart';
import 'package:vastra_bysila/admin/shell/admin_shell.dart';
import 'package:vastra_bysila/auth/application/auth_controller.dart';
import 'package:vastra_bysila/auth/presentation/login_page.dart';
import 'package:vastra_bysila/auth/presentation/signup_page.dart';
import 'package:vastra_bysila/core/motion/app_motion.dart';
import 'package:vastra_bysila/core/router/app_routes.dart';
import 'package:vastra_bysila/onboarding/presentation/onboarding_page.dart';
import 'package:vastra_bysila/onboarding/presentation/splash_page.dart';
import 'package:vastra_bysila/public/catalog/presentation/catalog_page.dart';
import 'package:vastra_bysila/public/catalog/presentation/explore_page.dart';
import 'package:vastra_bysila/public/cart/presentation/cart_page.dart';
import 'package:vastra_bysila/public/custom_order/presentation/custom_order_page.dart';
import 'package:vastra_bysila/public/custom_order/presentation/order_success_page.dart';
import 'package:vastra_bysila/public/favorites/presentation/favorites_page.dart';
import 'package:vastra_bysila/public/orders/presentation/buyer_order_detail_page.dart';
import 'package:vastra_bysila/public/orders/presentation/buyer_orders_page.dart';
import 'package:vastra_bysila/public/product_detail/presentation/product_detail_page.dart';
import 'package:vastra_bysila/public/profile/presentation/buyer_profile_page.dart';
import 'package:vastra_bysila/public/shell/buyer_shell.dart';

CustomTransitionPage<void> _fluidPage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: AppMotion.pageTransition,
    reverseTransitionDuration: AppMotion.medium,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
        return child;
      }
      final curved = CurvedAnimation(
        parent: animation,
        curve: AppMotion.easeOutQuart,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.025),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshListenable = _RouterRefreshListenable();
  final router = GoRouter(
    refreshListenable: refreshListenable,
    initialLocation: AppRoutes.splash,
    redirect: (context, state) {
      final authState = ref.read(authControllerProvider);
      final user = authState.valueOrNull;
      final loc = state.matchedLocation;
      final isPublicAuth =
          loc == AppRoutes.splash ||
          loc == AppRoutes.onboarding ||
          loc == AppRoutes.login ||
          loc == AppRoutes.signup;
      final isBuyerRoute = loc.startsWith('/buyer');
      final isAdminRoute = loc.startsWith('/admin');

      if (kIsWeb) {
        if (authState.isLoading || authState.hasError) {
          if (loc == AppRoutes.splash || loc == AppRoutes.onboarding) {
            return null;
          }
          if (isBuyerRoute || isPublicAuth) {
            return null;
          }
          return AppRoutes.login;
        }

        if (user == null) {
          if (isBuyerRoute || isPublicAuth) {
            return null;
          }
          return isAdminRoute ? AppRoutes.login : AppRoutes.buyerCatalog;
        }

        if (isPublicAuth) {
          if (loc == AppRoutes.splash) return null;
          return _authenticatedDestination(
            user.isAdmin,
            state.uri,
            onWeb: true,
          );
        }
      } else {
        if (authState.isLoading || authState.hasError) {
          return isPublicAuth ? null : AppRoutes.splash;
        }

        if (user == null) {
          if (isAdminRoute) return AppRoutes.login;
          return null;
        }

        if (isPublicAuth) {
          if (loc == AppRoutes.splash) return null;
          return _authenticatedDestination(
            user.isAdmin,
            state.uri,
            onWeb: false,
          );
        }
      }

      if (user.isAdmin && isBuyerRoute) {
        return AppRoutes.adminDashboard;
      }
      if (!user.isAdmin && isAdminRoute) {
        return AppRoutes.buyerCatalog;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        pageBuilder: (_, s) => _fluidPage(s, const SplashPage()),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        pageBuilder: (_, s) => _fluidPage(s, const OnboardingPage()),
      ),
      GoRoute(
        path: AppRoutes.login,
        pageBuilder: (_, s) => _fluidPage(s, const LoginPage()),
      ),
      GoRoute(
        path: AppRoutes.signup,
        pageBuilder: (_, s) => _fluidPage(s, const SignupPage()),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => BuyerShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.buyerCatalog,
                pageBuilder: (_, s) => _fluidPage(s, const CatalogPage()),
              ),
              GoRoute(
                path: AppRoutes.buyerFavorites,
                pageBuilder: (_, s) => _fluidPage(s, const FavoritesPage()),
              ),
              GoRoute(
                path: AppRoutes.buyerCustomOrder,
                pageBuilder: (_, s) => _fluidPage(
                  s,
                  CustomOrderPage(
                    productId: s.pathParameters['id']!,
                    initialSize: s.uri.queryParameters['size'],
                  ),
                ),
              ),
              GoRoute(
                path: AppRoutes.buyerOrderSuccess,
                pageBuilder: (_, s) => _fluidPage(
                  s,
                  OrderSuccessPage(orderId: s.pathParameters['orderId']!),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.buyerExplore,
                pageBuilder: (_, s) => _fluidPage(s, const ExplorePage()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.buyerBag,
                pageBuilder: (_, s) => _fluidPage(
                  s,
                  CartPage(
                    autoCheckout: s.uri.queryParameters['checkout'] == '1',
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.buyerOrders,
                pageBuilder: (_, s) => _fluidPage(s, const BuyerOrdersPage()),
                routes: [
                  GoRoute(
                    path: ':orderId',
                    pageBuilder: (_, s) => _fluidPage(
                      s,
                      BuyerOrderDetailPage(
                        orderId: s.pathParameters['orderId']!,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.buyerProfile,
                pageBuilder: (_, s) => _fluidPage(s, const BuyerProfilePage()),
              ),
            ],
          ),
        ],
      ),
      // Product detail page without bottom navigation (outside shell)
      GoRoute(
        path: AppRoutes.buyerProductDetail,
        pageBuilder: (_, s) => _fluidPage(
          s,
          ProductDetailPage(productId: s.pathParameters['id']!),
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AdminShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.adminDashboard,
                pageBuilder: (_, s) =>
                    _fluidPage(s, const AdminDashboardPage()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.adminOrders,
                pageBuilder: (_, s) => _fluidPage(s, const AdminOrdersPage()),
                routes: [
                  GoRoute(
                    path: ':orderId',
                    pageBuilder: (_, s) => _fluidPage(
                      s,
                      AdminOrderDetailPage(
                        orderId: s.pathParameters['orderId']!,
                      ),
                    ),
                  ),
                ],
              ),
              GoRoute(
                path: AppRoutes.adminOrderForm,
                pageBuilder: (_, s) =>
                    _fluidPage(s, const AdminOrderFormPage()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.adminProducts,
                pageBuilder: (_, s) => _fluidPage(s, const AdminProductsPage()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.adminSettings,
                pageBuilder: (_, s) => _fluidPage(s, const AdminSettingsPage()),
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.listen(authControllerProvider, (_, _) => refreshListenable.notify());
  ref.onDispose(() {
    router.dispose();
    refreshListenable.dispose();
  });
  return router;
});

String _authenticatedDestination(
  bool isAdmin,
  Uri authUri, {
  required bool onWeb,
}) {
  final returnTo = authUri.queryParameters['returnTo'];
  if (!isAdmin && returnTo != null) {
    final target = Uri.tryParse(returnTo);
    if (target != null &&
        target.path == AppRoutes.buyerBag &&
        target.queryParameters['checkout'] == '1') {
      return target.toString();
    }
  }
  if (isAdmin) return AppRoutes.adminDashboard;
  return onWeb ? AppRoutes.buyerCatalog : AppRoutes.splash;
}

class _RouterRefreshListenable extends ChangeNotifier {
  void notify() => notifyListeners();
}
