/// Route paths kept in one place so navigation stays consistent.
class AppRoutes {
  const AppRoutes._();

  static const String splash = '/splash';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String signup = '/signup';

  static const String buyerCatalog = '/buyer/catalog';
  static const String buyerExplore = '/buyer/explore';
  static const String buyerFavorites = '/buyer/favorites';
  static const String buyerBag = '/buyer/bag';
  static const String buyerProductDetail = '/buyer/catalog/:id';
  static const String buyerCustomOrder = '/buyer/order/:id';
  static const String buyerOrderSuccess = '/buyer/order-success/:orderId';
  static const String buyerOrders = '/buyer/orders';
  static const String buyerOrderDetail = '/buyer/orders/:orderId';
  static const String buyerProfile = '/buyer/profile';

  static const String adminDashboard = '/admin/dashboard';
  static const String adminOrders = '/admin/orders';
  static const String adminOrderDetail = '/admin/orders/:orderId';
  static const String adminOrderForm = '/admin/order-form';
  static const String adminProducts = '/admin/products';
  static const String adminSettings = '/admin/settings';
}
