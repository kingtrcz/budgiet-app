import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});
  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Budgiet'),
      actions: [
        IconButton(
          tooltip: 'Beállítások',
          icon: const Icon(Icons.settings_outlined),
          onPressed: () => context.push('/settings'),
        ),
      ],
    ),
    body: navigationShell,
    floatingActionButton: FloatingActionButton(
      tooltip: 'Új tranzakció',
      onPressed: () => context.push('/transactions/new'),
      child: const Icon(Icons.add),
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: navigationShell.currentIndex,
      onDestinationSelected: (index) => navigationShell.goBranch(
        index,
        initialLocation: index == navigationShell.currentIndex,
      ),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          label: 'Kezdőlap',
        ),
        NavigationDestination(
          icon: Icon(Icons.account_balance_wallet_outlined),
          label: 'Számlák',
        ),
        NavigationDestination(
          icon: Icon(Icons.swap_horiz),
          label: 'Tranzakciók',
        ),
        NavigationDestination(
          icon: Icon(Icons.flag_outlined),
          label: 'Tervezés',
        ),
        NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Elemzések'),
      ],
    ),
  );
}
