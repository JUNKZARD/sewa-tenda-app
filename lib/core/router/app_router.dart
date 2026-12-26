import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'app_routes.dart';
import 'module_placeholders.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.dashboard,
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return AppShell(navigationShell: navigationShell);
      },
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.dashboard,
              builder: (context, state) => const DashboardScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.inventory,
              builder: (context, state) => const ModulePlaceholderScreen(
                title: 'Inventaris',
                description:
                    'Modul inventaris barang akan tersedia pada fase berikutnya.',
                owner: 'Pandu',
                icon: Icons.inventory_2_outlined,
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.customers,
              builder: (context, state) => const ModulePlaceholderScreen(
                title: 'Pelanggan',
                description:
                    'Modul pelanggan akan tersedia pada fase berikutnya.',
                owner: 'Pandu',
                icon: Icons.people_outline,
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.bookings,
              builder: (context, state) => const ModulePlaceholderScreen(
                title: 'Booking',
                description:
                    'Modul booking dan ketersediaan stok akan dikembangkan oleh Diktu.',
                owner: 'Diktu',
                icon: Icons.event_available_outlined,
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.returns,
              builder: (context, state) => const ModulePlaceholderScreen(
                title: 'Pengembalian',
                description:
                    'Modul pengembalian dan denda akan dikembangkan oleh Dekrisna.',
                owner: 'Dekrisna',
                icon: Icons.assignment_return_outlined,
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.reports,
              builder: (context, state) => const ModulePlaceholderScreen(
                title: 'Laporan',
                description:
                    'Modul laporan pendapatan akan dikembangkan oleh Dekrisna.',
                owner: 'Dekrisna',
                icon: Icons.bar_chart_outlined,
              ),
            ),
          ],
        ),
      ],
    ),
  ],
);

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const List<({String label, IconData icon, IconData selectedIcon})>
  _destinations = [
    (
      label: 'Dashboard',
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard,
    ),
    (
      label: 'Inventaris',
      icon: Icons.inventory_2_outlined,
      selectedIcon: Icons.inventory_2,
    ),
    (
      label: 'Pelanggan',
      icon: Icons.people_outline,
      selectedIcon: Icons.people,
    ),
    (
      label: 'Booking',
      icon: Icons.event_available_outlined,
      selectedIcon: Icons.event_available,
    ),
    (
      label: 'Pengembalian',
      icon: Icons.assignment_return_outlined,
      selectedIcon: Icons.assignment_return,
    ),
    (
      label: 'Laporan',
      icon: Icons.bar_chart_outlined,
      selectedIcon: Icons.bar_chart,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final current = _destinations[navigationShell.currentIndex];

    return Scaffold(
      appBar: AppBar(title: Text(current.label)),
      drawer: NavigationDrawer(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) {
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
            child: Text(
              'EventRent',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
          for (final destination in _destinations)
            NavigationDrawerDestination(
              icon: Icon(destination.icon),
              selectedIcon: Icon(destination.selectedIcon),
              label: Text(destination.label),
            ),
        ],
      ),
      body: navigationShell,
    );
  }
}
