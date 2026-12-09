/// Route paths, path parameters and location builders for go_router.
abstract final class RoutePaths {
  // Tabs (inside the shell)
  static const watchlist = '/watchlist';
  static const markets = '/markets';
  static const holdings = '/holdings';
  static const orders = '/orders';

  // Full-screen routes
  static const orderTicket = '/trade/:$symbolParam';
  static const orderConfirmation = '/orders/:$orderIdParam/confirmation';

  // Parameters
  static const symbolParam = 'symbol';
  static const orderIdParam = 'orderId';
  static const sideQuery = 'side';
  static const sideBuy = 'buy';
  static const sideSell = 'sell';

  /// `/trade/RELIANCE?side=sell`
  static String orderTicketFor(String symbol, {bool sell = false}) =>
      Uri(
        path: '/trade/${Uri.encodeComponent(symbol)}',
        queryParameters: {sideQuery: sell ? sideSell : sideBuy},
      ).toString();

  /// `/orders/<id>/confirmation`
  static String orderConfirmationFor(String orderId) =>
      '/orders/${Uri.encodeComponent(orderId)}/confirmation';
}
