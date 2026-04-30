import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../providers/app_state.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/register_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/properties/presentation/properties_screen.dart';
import '../../features/properties/presentation/property_units_screen.dart';
import '../../features/tenants/presentation/tenants_screen.dart';
import '../../features/tenants/presentation/tenant_profile_screen.dart';
import '../../features/payments/presentation/payments_screen.dart';
import '../../features/payments/presentation/tenant_pay_screen.dart';
import '../../features/billing/presentation/billing_screen.dart';
import '../../features/maintenance/presentation/maintenance_screen.dart';
import '../../features/reports/presentation/reports_screen.dart';
import '../../features/notifications/presentation/notifications_screen.dart';
import '../../features/profile/presentation/my_profile_screen.dart';
import '../../widgets/app_shell.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  // Use a ValueNotifier as refreshListenable so GoRouter is created once
  // and only its redirect logic re-runs when auth changes — not the whole router.
  final notifier = _AuthNotifier(ref.read(authProvider));
  ref.listen<AuthState>(authProvider, (_, next) => notifier.value = next);
  ref.onDispose(notifier.dispose);

  return GoRouter(
    initialLocation: '/login',
    refreshListenable: notifier,
    redirect: (context, state) {
      final authState = notifier.value;
      final isAuthenticated = authState.isAuthenticated;
      final isLoading = authState.isLoading;
      final role = authState.user?.role ?? 'tenant';
      final loc = state.matchedLocation;

      if (isLoading) return _isPublicRoute(loc) ? null : '/loading';
      if (!isAuthenticated && !_isPublicRoute(loc)) return '/login';
      if (isAuthenticated && _isAuthRoute(loc)) return '/dashboard';

      // Role-based route guard
      if (isAuthenticated && !_canAccess(role, loc)) return '/dashboard';

      return null;
    },
    routes: [
      // Auth routes
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      
      // Loading route
      GoRoute(
        path: '/loading',
        builder: (context, state) => const LoadingScreen(),
      ),
      
      ShellRoute(
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          GoRoute(path: '/dashboard',     builder: (_, __) => const DashboardScreen()),
          GoRoute(path: '/properties',    builder: (_, __) => const PropertiesScreen()),
          GoRoute(path: '/properties/:id', builder: (_, s) => PropertyUnitsScreen(propertyId: s.pathParameters['id']!, propertyName: s.extra as String? ?? '')),
          GoRoute(path: '/tenants',       builder: (_, __) => const TenantsScreen()),
          GoRoute(path: '/tenants/:id',  builder: (_, s) => TenantProfileScreen(tenant: s.extra as AppTenant)),
          GoRoute(path: '/payments',      builder: (_, __) => const PaymentsScreen()),
          GoRoute(path: '/pay',           builder: (_, __) => const TenantPayScreen()),
          GoRoute(path: '/billing',       builder: (_, __) => const BillingScreen()),
          GoRoute(path: '/maintenance',   builder: (_, __) => const MaintenanceScreen()),
          GoRoute(path: '/reports',       builder: (_, __) => const ReportsScreen()),
          GoRoute(path: '/notifications', builder: (_, __) => const NotificationsScreen()),
          GoRoute(path: '/profile',       builder: (_, __) => const MyProfileScreen()),
        ],
      ),

      GoRoute(
        path: '/verification',
        builder: (context, state) => const VerificationScreen(),
      ),
    ],
  );
});

bool _isPublicRoute(String location) {
  return ['/login', '/register', '/loading', '/verification'].contains(location);
}

bool _isAuthRoute(String location) {
  return ['/login', '/register'].contains(location);
}

const _tenantRoutes  = ['/dashboard', '/pay', '/payments', '/maintenance', '/notifications', '/profile'];
const _landlordRoutes = ['/dashboard', '/properties', '/tenants', '/billing', '/payments', '/maintenance', '/reports', '/notifications'];

bool _canAccess(String role, String location) {
  if (role == 'admin') return true;
  if (role == 'landlord') return _landlordRoutes.any((r) => location.startsWith(r));
  return _tenantRoutes.any((r) => location.startsWith(r));
}

/// Thin ValueNotifier wrapper so GoRouter.refreshListenable works with AuthState.
class _AuthNotifier extends ValueNotifier<AuthState> {
  _AuthNotifier(super.value);
}

class LoadingScreen extends StatelessWidget {
  const LoadingScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.home_work_rounded, size: 72, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text('NyumbaHub', style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            CircularProgressIndicator(color: theme.colorScheme.primary),
          ],
        ),
      ),
    );
  }
}

class VerificationScreen extends StatelessWidget {
  const VerificationScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Verify Account')),
    body: const Center(child: Text('Please verify your phone and email')),
  );
}