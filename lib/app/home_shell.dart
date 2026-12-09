import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants/constants.dart';

/// Bottom-navigation shell around the current tab ([child]).
class HomeShell extends StatelessWidget {
  const HomeShell({super.key, required this.location, required this.child});

  /// Current route path, used to highlight the active tab.
  final String location;
  final Widget child;

  static const _tabs = [
    (
      path: RoutePaths.watchlist,
      destination: NavigationDestination(
        icon: Icon(Icons.star_outline),
        selectedIcon: Icon(Icons.star),
        label: AppStrings.navWatchlist,
      ),
    ),
    (
      path: RoutePaths.markets,
      destination: NavigationDestination(
        icon: Icon(Icons.show_chart),
        selectedIcon: Icon(Icons.insights),
        label: AppStrings.navMarkets,
      ),
    ),
    (
      path: RoutePaths.holdings,
      destination: NavigationDestination(
        icon: Icon(Icons.pie_chart_outline),
        selectedIcon: Icon(Icons.pie_chart),
        label: AppStrings.navHoldings,
      ),
    ),
    (
      path: RoutePaths.orders,
      destination: NavigationDestination(
        icon: Icon(Icons.receipt_long_outlined),
        selectedIcon: Icon(Icons.receipt_long),
        label: AppStrings.navOrders,
      ),
    ),
  ];

  int get _selectedIndex {
    final index = _tabs.indexWhere((t) => location.startsWith(t.path));
    return index < 0 ? 0 : index;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        destinations: [for (final t in _tabs) t.destination],
        onDestinationSelected: (i) => context.go(_tabs[i].path),
      ),
    );
  }
}
