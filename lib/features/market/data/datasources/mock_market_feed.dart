import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../../../core/money/money.dart';
import '../../domain/entities/stock.dart';
import '../../domain/entities/tick_rate.dart';

/// One raw trade print from the feed.
class PriceTick {
  const PriceTick(this.symbol, this.price, this.timestamp);

  final String symbol;
  final Money price;
  final DateTime timestamp;
}

/// Simulated exchange feed.
///
/// Prices follow a random walk in whole exchange ticks (₹0.05), with mild
/// mean reversion towards the reference price and a ±20% circuit limit, so a
/// long-running session never drifts into absurd values.
///
/// Rate model: a single timer wakes every [_wakeInterval] and emits however
/// many ticks are owed for the elapsed wall-clock time (carrying fractional
/// ticks over). Each tick goes to a random stock, so every stock averages
/// [ticksPerSecondPerStock] ticks/sec with natural bursty arrival, and the
/// overall rate stays accurate even when the timer fires late.
class MockMarketFeed {
  MockMarketFeed({
    required this._stocks,
    this._ticksPerSecondPerStock = TickRate.defaultPerStock,
    math.Random? random,
    DateTime Function()? clock,
  })  : _random = random ?? math.Random(),
        _clock = clock ?? DateTime.now,
        _prices = {for (final s in _stocks) s.symbol: s.referencePrice.paise};

  /// Exchange tick size: ₹0.05.
  static const int tickSizePaise = 5;

  /// Per-tick standard deviation as a fraction of price (~0.03%).
  static const double _volatility = 0.0003;

  /// Fraction of the distance to the reference price pulled back per tick.
  static const double _meanReversion = 0.002;

  static const double _circuitLimit = 0.20;
  static const Duration _wakeInterval = Duration(milliseconds: 16);

  /// Safety valve: never emit more than this many ticks in one wake-up
  /// (e.g. after the app was suspended), to avoid a burst freezing the UI.
  static const int _maxTicksPerWake = 500;

  final List<Stock> _stocks;
  final math.Random _random;
  final DateTime Function() _clock;
  final Map<String, int> _prices;
  final _controller = StreamController<PriceTick>.broadcast();

  int _ticksPerSecondPerStock;
  Timer? _timer;
  DateTime? _lastWake;
  double _owedTicks = 0;

  Stream<PriceTick> get ticks => _controller.stream;

  int get ticksPerSecondPerStock => _ticksPerSecondPerStock;

  set ticksPerSecondPerStock(int value) {
    if (value <= 0) throw ArgumentError.value(value, 'ticksPerSecondPerStock');
    _ticksPerSecondPerStock = value;
  }

  bool get isRunning => _timer != null;

  void start() {
    if (_timer != null || _controller.isClosed) return;
    _lastWake = _clock();
    _owedTicks = 0;
    _timer = Timer.periodic(_wakeInterval, (_) => onWake());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> dispose() async {
    stop();
    await _controller.close();
  }

  /// Emits the ticks owed since the last wake-up. Called by the timer;
  /// public for deterministic tests with an injected clock.
  @visibleForTesting
  void onWake() {
    final now = _clock();
    final elapsedUs = now.difference(_lastWake ??= now).inMicroseconds;
    _lastWake = now;
    if (elapsedUs <= 0) return;

    final overallRate = _ticksPerSecondPerStock * _stocks.length;
    _owedTicks += overallRate * elapsedUs / Duration.microsecondsPerSecond;
    var count = _owedTicks.floor();
    _owedTicks -= count;
    if (count > _maxTicksPerWake) count = _maxTicksPerWake;

    for (var i = 0; i < count; i++) {
      emitTick(now);
    }
  }

  /// Emits one tick for a random stock. Public for deterministic tests.
  void emitTick([DateTime? at]) {
    if (_controller.isClosed) return;
    final stock = _stocks[_random.nextInt(_stocks.length)];
    final price = _nextPrice(stock);
    _prices[stock.symbol] = price;
    _controller.add(PriceTick(stock.symbol, Money.paise(price), at ?? _clock()));
  }

  int _nextPrice(Stock stock) {
    final current = _prices[stock.symbol]!;
    final reference = stock.referencePrice.paise;

    final noise = _gaussian() * _volatility * current;
    final pull = (reference - current) * _meanReversion;
    final steps = ((noise + pull) / tickSizePaise).round();
    var next = current + steps * tickSizePaise;

    final upper = _roundToTick(reference * (1 + _circuitLimit));
    final lower = _roundToTick(reference * (1 - _circuitLimit));
    if (next > upper) next = upper;
    if (next < lower) next = lower;
    return next;
  }

  static int _roundToTick(double paise) =>
      (paise / tickSizePaise).round() * tickSizePaise;

  /// Standard normal sample (Box–Muller).
  double _gaussian() {
    final u1 = 1.0 - _random.nextDouble(); // (0, 1]
    final u2 = _random.nextDouble();
    return math.sqrt(-2.0 * math.log(u1)) * math.cos(2 * math.pi * u2);
  }
}
