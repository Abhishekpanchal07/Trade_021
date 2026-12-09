import 'package:material_ui/material_ui.dart';

/// Route names and typed arguments shared across features.
///
/// Features navigate by name so they never import each other's pages; the
/// route table lives in `app/router.dart`.
abstract final class Routes {
  static const orderTicket = '/order-ticket';
  static const orderConfirmation = '/order-confirmation';
}

enum OrderSideArg { buy, sell }

class OrderTicketArgs {
  const OrderTicketArgs({required this.symbol, this.side = OrderSideArg.buy});

  final String symbol;
  final OrderSideArg side;
}

extension AppNavigation on BuildContext {
  Future<void> openOrderTicket(
    String symbol, {
    OrderSideArg side = OrderSideArg.buy,
  }) =>
      Navigator.of(this).pushNamed(
        Routes.orderTicket,
        arguments: OrderTicketArgs(symbol: symbol, side: side),
      );
}
