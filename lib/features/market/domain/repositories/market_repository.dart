import '../entities/quote.dart';
import '../entities/stock.dart';

/// The single source of price data for the whole app.
///
/// Every screen (market, watchlist, ticket, holdings) and the order engine read
/// prices from here and nowhere else.
abstract interface class MarketRepository {
  /// The fixed universe of tradable stocks, in display order.
  List<Stock> get stocks;

  Stock? stockFor(String symbol);

  /// Latest quote for every symbol. Always contains all [stocks].
  Map<String, Quote> get snapshot;

  /// Latest quote for [symbol], or `null` for an unknown symbol.
  Quote? latest(String symbol);

  /// Batches of changed quotes, coalesced over a short window so consumers
  /// update at most once per frame-ish interval regardless of tick rate.
  Stream<Map<String, Quote>> get updates;

  /// Average ticks per second emitted for *each* stock.
  int get ticksPerSecondPerStock;

  Future<void> setTicksPerSecondPerStock(int value);

  void start();

  void pause();

  Future<void> dispose();
}
