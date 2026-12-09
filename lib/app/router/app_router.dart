import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/constants.dart';
import '../../core/widgets/empty_state.dart';
import '../../features/market/presentation/pages/market_page.dart';
import '../../features/portfolio/presentation/pages/holdings_page.dart';
import '../../features/trading/domain/entities/order.dart';
import '../../features/trading/presentation/pages/order_confirmation_page.dart';
import '../../features/trading/presentation/pages/order_ticket_page.dart';
import '../../features/trading/presentation/pages/orders_page.dart';
import '../../features/watchlist/presentation/pages/watchlist_page.dart';
import '../home_shell.dart';

/// go_router configuration.
///
/// * The four tabs live in a (non-stateful) [ShellRoute], so only the
///   visible tab is mounted: offstage tabs do no work on market ticks, and a
///   returning tab reads the current bloc state, so prices are never stale.
/// * The ticket and confirmation are top-level routes, so they cover the
///   bottom navigation bar.
abstract final class AppRouter {
  static GoRouter create({String initialLocation = RoutePaths.watchlist}) =>
      GoRouter(
        initialLocation: initialLocation,
        routes: [
          // Full-screen routes are listed first so their paths win over the
          // shell's `/orders` prefix.
          GoRoute(
            path: RoutePaths.orderTicket,
            builder: (context, state) => OrderTicketPage(
              symbol: state.pathParameters[RoutePaths.symbolParam]!,
              initialSide: state.uri.queryParameters[RoutePaths.sideQuery] ==
                      RoutePaths.sideSell
                  ? OrderSide.sell
                  : OrderSide.buy,
            ),
          ),
          GoRoute(
            path: RoutePaths.orderConfirmation,
            builder: (context, state) => OrderConfirmationPage(
              orderId: state.pathParameters[RoutePaths.orderIdParam]!,
            ),
          ),
          ShellRoute(
            builder: (context, state, child) =>
                HomeShell(location: state.uri.path, child: child),
            routes: [
              _tab(RoutePaths.watchlist, const WatchlistPage()),
              _tab(RoutePaths.markets, const MarketPage()),
              _tab(RoutePaths.holdings, const HoldingsPage()),
              _tab(RoutePaths.orders, const OrdersPage()),
            ],
          ),
        ],
        errorBuilder: (context, state) => const _RouteErrorPage(),
      );

  /// Tabs switch instantly, without a page transition.
  static GoRoute _tab(String path, Widget page) => GoRoute(
        path: path,
        pageBuilder: (context, state) =>
            NoTransitionPage(key: state.pageKey, child: page),
      );
}

class _RouteErrorPage extends StatelessWidget {
  const _RouteErrorPage();

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: EmptyState(
          icon: Icons.link_off,
          title: AppStrings.pageNotFound,
          action: FilledButton(
            onPressed: () => context.go(RoutePaths.watchlist),
            child: const Text(AppStrings.done),
          ),
        ),
      );
}
