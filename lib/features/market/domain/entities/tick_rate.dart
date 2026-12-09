/// Tick-rate options for the market feed (ticks per second, per stock).
abstract final class TickRate {
  static const int defaultPerStock = 2;

  /// 50/stock (≈500 ticks/sec overall with 10 stocks) is the stress setting.
  static const List<int> supported = [1, 2, 5, 10, 20, 50];
}
