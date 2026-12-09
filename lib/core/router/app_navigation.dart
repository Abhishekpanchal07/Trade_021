import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../constants/route_paths.dart';

/// Typed navigation helpers so features never build route strings by hand
/// and never import each other's pages.
extension AppNavigation on BuildContext {
  /// Pushes the Buy/Sell ticket for [symbol] on top of the current screen.
  Future<void> openOrderTicket(String symbol, {bool sell = false}) =>
      push<void>(RoutePaths.orderTicketFor(symbol, sell: sell));

  /// Replaces the ticket with the confirmation for [orderId].
  void showOrderConfirmation(String orderId) =>
      pushReplacement(RoutePaths.orderConfirmationFor(orderId));
}
