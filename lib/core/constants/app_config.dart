/// Business and simulation parameters.
abstract final class AppConfig {
  // Wallet / orders
  /// Starting cash for a fresh install: ₹10,00,000 (in rupees).
  static const int initialBalanceRupees = 1000000;

  /// Upper bound per order. Also keeps `quantity × price` far from integer
  /// overflow on every platform (including web's 53-bit ints).
  static const int maxOrderQuantity = 100000;

  /// Smallest order and the +/- stepper increment on the ticket.
  static const int minOrderQuantity = 1;
  static const int quantityStep = 1;

  /// Longest numeric input accepted before parsing (overflow guard).
  static const int maxQuantityDigits = 9;

  // Market feed
  static const int defaultTicksPerSecondPerStock = 2;

  /// 50/stock (≈500 ticks/sec overall with 10 stocks) is the stress setting.
  static const List<int> supportedTickRates = [1, 2, 5, 10, 20, 50];

  /// Exchange tick size: ₹0.05.
  static const int tickSizePaise = 5;

  /// Per-tick standard deviation as a fraction of price (~0.03%).
  static const double feedVolatility = 0.0003;

  /// Fraction of the distance to the reference price pulled back per tick.
  static const double feedMeanReversion = 0.002;

  /// Prices are capped at ±20% of the reference (circuit limit).
  static const double circuitLimit = 0.20;

  /// Never emit more than this many ticks in one wake-up (e.g. after the
  /// app was suspended), so a burst can't freeze the UI.
  static const int maxTicksPerWake = 500;

  // Watchlists
  static const int maxWatchlistNameLength = 24;
  static const int maxWatchlists = 20;

  /// Characters allowed in a watchlist name: letters, digits, spaces and
  /// `& - _ . ' ( ) /`. Blocks emoji, line breaks and control characters.
  static const String watchlistNameAllowedChars = r"[A-Za-z0-9 &\-_.'()/]";
  static const List<String> starterWatchlistSymbols = [
    'RELIANCE',
    'TCS',
    'HDFCBANK',
    'INFY',
    'ITC',
  ];
}
