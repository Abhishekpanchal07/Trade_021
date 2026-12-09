import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../../../core/constants/app_config.dart';
import '../../../../core/constants/app_durations.dart';
import '../../../../core/money/money.dart';
import '../../domain/entities/stock.dart';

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
/// Rate model: a single timer wakes every [AppDurations.feedWakeInterval] and
/// emits however many ticks are owed for the elapsed wall-clock time (carrying
/// fractional ticks over). Each tick goes to a random stock, so every stock averages
/// [ticksPerSecondPerStock] ticks/sec with natural bursty arrival, and the
/// overall rate stays accurate even when the timer fires late.
class MockMarketFeed {
  MockMarketFeed({
    required this._stocks,
    this._ticksPerSecondPerStock = AppConfig.defaultTicksPerSecondPerStock,
    math.Random? random,
    DateTime Function()? clock,
  }) : _random = random ?? math.Random(),
       _clock = clock ?? DateTime.now,
       _prices = {for (final s in _stocks) s.symbol: s.referencePrice.paise},
       _bands = {for (final s in _stocks) s.symbol: _circuitBand(s)};

  static const int tickSizePaise = AppConfig.tickSizePaise;

  final List<Stock> _stocks;
  final math.Random _random;
  final DateTime Function() _clock;
  final Map<String, int> _prices;

  /// Precomputed (lower, upper) circuit limits per symbol, in paise.
  final Map<String, ({int lower, int upper})> _bands;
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
    _timer = Timer.periodic(AppDurations.feedWakeInterval, (_) => onWake());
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
    if (count > AppConfig.maxTicksPerWake) count = AppConfig.maxTicksPerWake;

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
    _controller.add(
      PriceTick(stock.symbol, Money.paise(price), at ?? _clock()),
    );
  }

  int _nextPrice(Stock stock) {
    final current = _prices[stock.symbol]!;
    final reference = stock.referencePrice.paise;

    final noise = _gaussian() * AppConfig.feedVolatility * current;
    final pull = (reference - current) * AppConfig.feedMeanReversion;
    final steps = ((noise + pull) / tickSizePaise).round();
    final next = current + steps * tickSizePaise;

    final band = _bands[stock.symbol]!;
    return next.clamp(band.lower, band.upper);
  }

  static ({int lower, int upper}) _circuitBand(Stock stock) {
    final reference = stock.referencePrice.paise;
    return (
      lower: _roundToTick(reference * (1 - AppConfig.circuitLimit)),
      upper: _roundToTick(reference * (1 + AppConfig.circuitLimit)),
    );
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
