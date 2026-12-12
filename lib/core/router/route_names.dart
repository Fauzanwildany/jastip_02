/// App route name constants for type-safe GoRouter navigation.
class RouteNames {
  RouteNames._();

  static const String login = '/login';
  static const String dashboard = '/dashboard';
  static const String trips = '/trips';
  static const String tripDetail = '/trips/:id';
  static const String quickOrder = '/quick-order';
  static const String orders = '/orders';
  static const String packing = '/packing';
  static const String packingDetail = '/packing/:tripId/:customerId';
  static const String customers = '/customers';
  static const String shoppingHistory = '/shopping-history';
}
