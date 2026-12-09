part of 'market_bloc.dart';

class MarketState {
  MarketState({
    required this.stocks,
    required this.quotes,
    required this.ticksPerSecondPerStock,
    this.isLive = false,
  }) : _bySymbol = {for (final s in stocks) s.symbol: s};

  final List<Stock> stocks;

  /// Latest quote per symbol. Replaced (never mutated) on each batch.
  final Map<String, Quote> quotes;
  final int ticksPerSecondPerStock;
  final bool isLive;
  final Map<String, Stock> _bySymbol;

  Quote? quoteFor(String symbol) => quotes[symbol];

  Stock? stockFor(String symbol) => _bySymbol[symbol];

  MarketState copyWith({
    Map<String, Quote>? quotes,
    int? ticksPerSecondPerStock,
    bool? isLive,
  }) =>
      MarketState(
        stocks: stocks,
        quotes: quotes ?? this.quotes,
        ticksPerSecondPerStock:
            ticksPerSecondPerStock ?? this.ticksPerSecondPerStock,
        isLive: isLive ?? this.isLive,
      );

  // `quotes` is compared by identity: every batch produces a new map, and
  // deep-comparing all quotes on each emit would be wasted work.
  @override
  bool operator ==(Object other) =>
      other is MarketState &&
      identical(other.quotes, quotes) &&
      other.ticksPerSecondPerStock == ticksPerSecondPerStock &&
      other.isLive == isLive;

  @override
  int get hashCode =>
      Object.hash(identityHashCode(quotes), ticksPerSecondPerStock, isLive);
}
