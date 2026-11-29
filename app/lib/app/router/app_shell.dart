import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/accounts/presentation/providers/account_providers.dart';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.navigationShell});
  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final demo = ref.watch(demoControlsProvider);
    const branchOrder = [0, 2, 1, 3, 4];
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 56,
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                'assets/brand/app_icon.png',
                width: 32,
                height: 32,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              demo == null ? 'Budgiet' : 'Budgiet · Bemutató',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          if (demo != null)
            IconButton(
              tooltip: 'Kilépés a bemutatóból',
              icon: const Icon(Icons.logout),
              onPressed: demo.exit,
            ),
          IconButton(
            tooltip: 'Beállítások',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: navigationShell,
      floatingActionButton: navigationShell.currentIndex == 0
          ? FloatingActionButton(
              tooltip: 'Új tranzakció',
              onPressed: () => context.push('/transactions/new'),
              child: const Icon(Icons.add),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: branchOrder.indexOf(navigationShell.currentIndex),
        onDestinationSelected: (index) => navigationShell.goBranch(
          branchOrder[index],
          initialLocation: branchOrder[index] == navigationShell.currentIndex,
        ),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Kezdőlap',
          ),
          NavigationDestination(
            icon: Icon(Icons.swap_horiz),
            label: 'Tranzakciók',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            label: 'Számlák',
          ),
          NavigationDestination(
            icon: Icon(Icons.flag_outlined),
            selectedIcon: Icon(Icons.flag),
            label: 'Tervezés',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart),
            label: 'Elemzések',
          ),
        ],
      ),
    );
  }
}
