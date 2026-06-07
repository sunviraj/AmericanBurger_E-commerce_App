import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/authentication/domain/auth_repository.dart';
import '../../features/authentication/presentation/login_screen.dart';
import '../../features/catalog/presentation/home_screen.dart';
import '../../features/cart_checkout/presentation/cart_screen.dart';
import '../../features/cart_checkout/presentation/checkout_screen.dart';
import '../../features/support/presentation/chat_screen.dart';
import '../../features/orders/presentation/order_tracking_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/admin/presentation/admin_dashboard_screen.dart';
import '../../features/admin/presentation/admin_login_screen.dart';
import '../../features/admin/presentation/manage_products_screen.dart';
import '../../features/admin/presentation/manage_employees_screen.dart';
import '../../features/admin/presentation/manage_customers_screen.dart';
import '../../features/admin/providers/admin_auth_provider.dart';
import 'package:flutter/foundation.dart';

class _RouterNotifier extends ChangeNotifier {
  _RouterNotifier(this.ref) {
    ref.listen(authStateProvider, (_, __) => notifyListeners());
    ref.listen(isAdminAuthProvider, (_, __) => notifyListeners());
  }
  final Ref ref;
}

final goRouterProvider = Provider<GoRouter>((ref) {
  final notifier = _RouterNotifier(ref);

  return GoRouter(
    initialLocation: '/',
    refreshListenable: notifier,
    redirect: (context, state) {
      final authState = ref.read(authStateProvider);
      final isAdminAuth = ref.read(isAdminAuthProvider);
      
      final isAuthenticated = authState.value != null;
      final currentPath = state.uri.path;
      
      final isLoggingIn = currentPath == '/login';
      final isAdminLoggingIn = currentPath == '/admin';
      final isAdminRoute = currentPath.startsWith('/admin_');

      print('Router Redirect -> path: $currentPath, auth: $isAuthenticated, admin: $isAdminAuth');

      // 1. Loading state - do nothing
      if (authState.isLoading) {
        return null;
      }

      // 2. Admin Auth Routing
      if (isAdminAuth != AdminRole.none) {
        // If they are an admin, they should never be on regular login or customer home implicitly,
        // but if they are trying to access admin login or somehow got sent to login, put them in dashboard
        if (isAdminLoggingIn || isLoggingIn) {
             return '/admin_dashboard';
        }
        // Allow access to all other routes including customer routes if they want, or restrict to admin
        return null;
      }

      if (isAdminLoggingIn) {
        // They are trying to log in as admin. Let them stay there.
        return null;
      }

      if (isAdminRoute && isAdminAuth == AdminRole.none) {
        // Trying to access admin dashboard without admin auth
        return '/admin';
      }

      // 3. Customer Routing
      if (!isAuthenticated && !isLoggingIn) {
        // Unauthenticated and trying to access customer routes
        return '/login';
      }

      if (isAuthenticated && isLoggingIn) {
        // Authenticated customer trying to access login
        return '/';
      }

      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
      GoRoute(path: '/cart', builder: (context, state) => const CartScreen()),
      GoRoute(
        path: '/checkout',
        builder: (context, state) => const CheckoutScreen(),
      ),
      GoRoute(
        path: '/chat/:ticketId',
        builder: (context, state) =>
            ChatScreen(ticketId: state.pathParameters['ticketId']!),
      ),
      GoRoute(
        path: '/tracking',
        builder: (context, state) => const OrderTrackingScreen(),
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: '/admin',
        builder: (context, state) => const AdminLoginScreen(),
      ),
      GoRoute(
        path: '/admin_dashboard',
        builder: (context, state) => const AdminDashboardScreen(),
      ),
      GoRoute(
        path: '/admin_products',
        builder: (context, state) => const ManageProductsScreen(),
      ),
      GoRoute(
        path: '/admin_customers',
        builder: (context, state) => const ManageCustomersScreen(),
      ),
      GoRoute(
        path: '/admin_employees',
        builder: (context, state) => const ManageEmployeesScreen(),
      ),
    ],
  );
});
