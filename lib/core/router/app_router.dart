import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/presentation/auth_controller.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/customers/presentation/customer_list_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/orders/presentation/daily_order_list_screen.dart';
import '../../features/orders/presentation/quick_order_screen.dart';
import '../../features/packing/presentation/packing_checklist_screen.dart';
import '../../features/packing/presentation/packing_customer_list_screen.dart';
import '../../features/sheet_export/presentation/shopping_history_screen.dart';
import '../../shared/widgets/app_bottom_nav.dart';
import 'route_names.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');
final _shellNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'shell');

final appRouterProvider = Provider<GoRouter>((ref) {
  final authNotifier = ref.watch(authStateProvider.notifier);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: RouteNames.dashboard,
    redirect: (BuildContext context, GoRouterState state) {
      final isAuthenticated = authNotifier.isAuthenticated;
      final isLoggingIn = state.matchedLocation == RouteNames.login;

      if (!isAuthenticated && !isLoggingIn) {
        return RouteNames.login;
      }
      if (isAuthenticated && isLoggingIn) {
        return RouteNames.dashboard;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: RouteNames.login,
        builder: (context, state) => const LoginScreen(),
      ),
      ShellRoute(
        navigatorKey: _shellNavigatorKey,
        builder: (context, state, child) {
          return AppBottomNavScaffold(child: child);
        },
        routes: [
          GoRoute(
            path: RouteNames.dashboard,
            builder: (context, state) => const DashboardScreen(),
          ),
          GoRoute(
            path: RouteNames.orders,
            builder: (context, state) => const DailyOrderListScreen(),
          ),
          GoRoute(
            path: RouteNames.quickOrder,
            builder: (context, state) => const QuickOrderScreen(),
          ),
          GoRoute(
            path: RouteNames.packing,
            builder: (context, state) => const PackingCustomerListScreen(),
          ),
        ],
      ),
      GoRoute(
        path: RouteNames.packingDetail,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final tripId = state.pathParameters['tripId'] ?? '';
          final customerId = state.pathParameters['customerId'] ?? '';
          return PackingChecklistScreen(tripId: tripId, customerId: customerId);
        },
      ),
      GoRoute(
        path: RouteNames.customers,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const CustomerListScreen(),
      ),
      GoRoute(
        path: RouteNames.shoppingHistory,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const ShoppingHistoryScreen(),
      ),
    ],
  );
});
