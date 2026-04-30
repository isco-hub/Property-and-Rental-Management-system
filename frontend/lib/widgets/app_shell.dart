import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/providers/auth_provider.dart';
import '../core/providers/app_state.dart';

class AppShell extends ConsumerStatefulWidget {
  final Widget child;
  const AppShell({super.key, required this.child});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(appProvider.notifier).loadAll());
  }

  @override
  Widget build(BuildContext context) => _AppShellView(child: widget.child);
}

class _AppShellView extends ConsumerWidget {
  final Widget child;
  const _AppShellView({required this.child});

  static const _tenantMobileItems = [
    (Icons.dashboard_outlined,    '/dashboard',      'Dashboard'),
    (Icons.payments_outlined,     '/pay',            'Pay Rent'),
    (Icons.history_outlined,      '/payments',       'History'),
    (Icons.build_outlined,        '/maintenance',    'Maintenance'),
    (Icons.person_outline,        '/profile',        'Profile'),
  ];

  static const _staffMobileItems = [
    (Icons.dashboard_outlined,   '/dashboard',  'Dashboard'),
    (Icons.apartment_outlined,   '/properties', 'Properties'),
    (Icons.people_outline,       '/tenants',    'Tenants'),
    (Icons.payments_outlined,    '/payments',   'Payments'),
    (Icons.receipt_long_outlined,'/billing',    'Billing'),
  ];

  int _selectedIndex(String location, String role) {
    final items = role == 'tenant' ? _tenantMobileItems : _staffMobileItems;
    for (var i = 0; i < items.length; i++) {
      if (location.startsWith(items[i].$2)) return i;
    }
    return 0;
  }

  static const _items = [
    (icon: Icons.dashboard_outlined,    activeIcon: Icons.dashboard,        label: 'Dashboard',      path: '/dashboard'),
    (icon: Icons.apartment_outlined,    activeIcon: Icons.apartment,        label: 'Properties',     path: '/properties'),
    (icon: Icons.people_outline,        activeIcon: Icons.people,           label: 'Tenants',        path: '/tenants'),
    (icon: Icons.receipt_long_outlined, activeIcon: Icons.receipt_long,     label: 'Billing',        path: '/billing'),
    (icon: Icons.payments_outlined,     activeIcon: Icons.payments,         label: 'Payments',       path: '/payments'),
    (icon: Icons.build_outlined,        activeIcon: Icons.build,            label: 'Maintenance',    path: '/maintenance'),
    (icon: Icons.bar_chart_outlined,    activeIcon: Icons.bar_chart,        label: 'Reports',        path: '/reports'),
    (icon: Icons.notifications_outlined,activeIcon: Icons.notifications,    label: 'Notifications',  path: '/notifications'),
    (icon: Icons.person_outline,        activeIcon: Icons.person,           label: 'My Profile',     path: '/profile'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = GoRouterState.of(context).uri.toString();
    final theme = Theme.of(context);
    final isWide = MediaQuery.of(context).size.width >= 720;
    final authState = ref.watch(authProvider);
    final user = authState.user;
    final role = authState.role;

    Widget buildSidebar() => Container(
      width: 220,
      color: theme.colorScheme.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
              child: Row(
                children: [
                  Icon(Icons.home_work_rounded, color: theme.colorScheme.primary, size: 28),
                  const SizedBox(width: 10),
                  Text('NyumbaHub',
                      style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.primary)),
                ],
              ),
            ),
          ),

          // User info
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: theme.colorScheme.primaryContainer,
                  child: Text(
                    user != null && user.firstName.isNotEmpty
                        ? user.firstName[0].toUpperCase()
                        : 'U',
                    style: TextStyle(
                        color: theme.colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.bold,
                        fontSize: 13),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    user != null ? '${user.firstName} ${user.lastName}' : 'User',
                    style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1),
          const SizedBox(height: 8),

          // Nav items filtered by role
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: _items.where((item) {
                if (role == 'admin') return true;
                if (role == 'landlord') return item.path != '/admin';
                // tenant: only their own screens
                return ['/dashboard', '/pay', '/payments', '/maintenance', '/notifications', '/profile'].contains(item.path);
              }).map((item) {
                final active = location.startsWith(item.path);
                return _NavItem(
                  icon: active ? item.activeIcon : item.icon,
                  label: item.label,
                  active: active,
                  onTap: () => context.go(item.path),
                );
              }).toList(),
            ),
          ),

          const Divider(height: 1),

          // Upgrade plan
          ListTile(
            leading: const Icon(Icons.workspace_premium_outlined, size: 20, color: Color(0xFF1565C0)),
            title: const Text('Upgrade Plan',
                style: TextStyle(fontSize: 14, color: Color(0xFF1565C0), fontWeight: FontWeight.w600)),
            onTap: () => context.go('/pricing'),
          ),

          // Dark mode toggle
          Consumer(
            builder: (_, ref, __) {
              final mode = ref.watch(themeModeProvider);
              final isDark = mode == ThemeMode.dark ||
                  (mode == ThemeMode.system &&
                      MediaQuery.platformBrightnessOf(context) == Brightness.dark);
              return ListTile(
                leading: Icon(isDark ? Icons.dark_mode : Icons.light_mode, size: 20),
                title: Text(isDark ? 'Dark Mode' : 'Light Mode',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                trailing: Switch.adaptive(
                  value: isDark,
                  onChanged: (v) => ref.read(themeModeProvider.notifier).state =
                      v ? ThemeMode.dark : ThemeMode.light,
                ),
              );
            },
          ),

          // Logout
          ListTile(
            leading: const Icon(Icons.logout, size: 20, color: Colors.redAccent),
            title: const Text('Logout',
                style: TextStyle(fontSize: 14, color: Colors.redAccent, fontWeight: FontWeight.w500)),
            onTap: () async {
              await ref.read(authProvider.notifier).logout();
              if (context.mounted) context.go('/login');
            },
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Text('v1.0.0',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ),
        ],
      ),
    );

    if (isWide) {
      return Scaffold(
        body: Row(
          children: [
            buildSidebar(),
            const VerticalDivider(width: 1),
            Expanded(child: child),
          ],
        ),
      );
    }

    return Scaffold(
      drawer: Drawer(child: buildSidebar()),
      body: Builder(
        builder: (ctx) => Column(
          children: [
            SafeArea(
              bottom: false,
              child: Container(
                height: 56,
                color: theme.colorScheme.surface,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.menu),
                      onPressed: () => Scaffold.of(ctx).openDrawer(),
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.home_work_rounded, color: theme.colorScheme.primary, size: 22),
                    const SizedBox(width: 8),
                    Text('NyumbaHub',
                        style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.primary)),
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            Expanded(child: child),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex(location, role),
        onDestinationSelected: (i) {
          final items = role == 'tenant' ? _tenantMobileItems : _staffMobileItems;
          context.go(items[i].$2);
        },
        labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
        destinations: (role == 'tenant' ? _tenantMobileItems : _staffMobileItems)
            .map((item) => NavigationDestination(icon: Icon(item.$1), label: item.$3))
            .toList(),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _NavItem({required this.icon, required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = active ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant;

    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: active ? theme.colorScheme.primaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Icon(icon, size: 20, color: color),
                const SizedBox(width: 12),
                Text(label,
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                        color: color)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
