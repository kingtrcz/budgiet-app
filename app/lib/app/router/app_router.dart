import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'app_shell.dart';
import '../../shared/widgets/section_screen.dart';
import '../../features/dashboard/presentation/screens/dashboard_screen.dart';
import '../../features/accounts/presentation/screens/accounts_screen.dart';
import '../../features/transactions/presentation/screens/transactions_screen.dart';
import '../../features/planning/presentation/screens/planning_screen.dart';
import '../../features/analytics/presentation/screens/analytics_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/dashboard',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/dashboard',
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/accounts',
                builder: (context, state) => const AccountsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/transactions',
                builder: (context, state) => const TransactionsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/planning',
                builder: (context, state) => const PlanningScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/analytics',
                builder: (context, state) => const AnalyticsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => Scaffold(
          appBar: AppBar(title: const Text('Beállítások')),
          body: const SectionScreen(
            icon: Icons.settings_outlined,
            title: 'Beállítások',
            description: 'A beállítások fejlesztés alatt állnak.',
          ),
        ),
      ),
      GoRoute(
        path: '/transactions/new',
        builder: (context, state) => Scaffold(
          appBar: AppBar(title: const Text('Új tranzakció')),
          body: const SectionScreen(
            icon: Icons.add,
            title: 'Tranzakció rögzítése',
            description: 'Az űrlap később készül el.',
          ),
        ),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
