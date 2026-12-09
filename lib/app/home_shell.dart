import 'package:material_ui/material_ui.dart';

import '../features/market/presentation/pages/market_page.dart';
import '../features/portfolio/presentation/pages/holdings_page.dart';
import '../features/trading/presentation/pages/orders_page.dart';
import '../features/watchlist/presentation/pages/watchlist_page.dart';

/// Bottom-navigation shell.
///
/// Only the visible tab is mounted. Offstage tabs would otherwise keep
/// rebuilding their price cells on every tick for nothing; and since all
/// state lives in app-level blocs, a returning tab immediately shows the
/// current prices (never stale ones from when it was left).
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _destinations = [
    NavigationDestination(
        icon: Icon(Icons.star_outline),
        selectedIcon: Icon(Icons.star),
        label: 'Watchlist'),
    NavigationDestination(
        icon: Icon(Icons.show_chart),
        selectedIcon: Icon(Icons.insights),
        label: 'Markets'),
    NavigationDestination(
        icon: Icon(Icons.pie_chart_outline),
        selectedIcon: Icon(Icons.pie_chart),
        label: 'Holdings'),
    NavigationDestination(
        icon: Icon(Icons.receipt_long_outlined),
        selectedIcon: Icon(Icons.receipt_long),
        label: 'Orders'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: switch (_index) {
        0 => const WatchlistPage(),
        1 => const MarketPage(),
        2 => const HoldingsPage(),
        _ => const OrdersPage(),
      },
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        destinations: _destinations,
        onDestinationSelected: (i) => setState(() => _index = i),
      ),
    );
  }
}
