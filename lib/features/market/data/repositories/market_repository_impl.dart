import 'dart:async';

import '../../../../core/constants/app_durations.dart';
import '../../domain/entities/quote.dart';
import '../../domain/entities/stock.dart';
import '../../domain/repositories/market_repository.dart';
import '../datasources/market_settings_local_data_source.dart';
import '../datasources/mock_market_feed.dart';

/// Owns the authoritative quote snapshot and turns the raw tick stream into
/// coalesced batches.
///
/// Why batch here: at stress rates the feed can emit hundreds of ticks/sec.
/// Pushing each one through the widget tree would schedule far more rebuilds
/// than the screen can show. Instead the snapshot is updated synchronously on
/// every tick (so order execution always sees the true latest price), and the
/// set of symbols that changed is flushed to listeners at most once per
/// [batchWindow]. If a symbol ticks five times inside a window, listeners see
/// only the last one, which is all a display can show anyway.
class MarketRepositoryImpl implements MarketRepository {
  MarketRepositoryImpl({
    required this._feed,
    required List<Stock> stocks,
    this._settings,
    this.batchWindow = AppDurations.marketBatchWindow,
  }) : _stocks = List.unmodifiable(stocks) {
    final now = DateTime.now();
    for (final s in _stocks) {
      _bySymbol[s.symbol] = s;
      _snapshot[s.symbol] = Quote(
        symbol: s.symbol,
        ltp: s.referencePrice,
        previousClose: s.referencePrice,
        dayHigh: s.referencePrice,
        dayLow: s.referencePrice,
        sequence: 0,
        timestamp: now,
      );
    }
    final savedRate = _settings?.readTickRate();
    if (savedRate != null) _feed.ticksPerSecondPerStock = savedRate;
  }

  final MockMarketFeed _feed;
  final List<Stock> _stocks;
  final MarketSettingsLocalDataSource? _settings;
  final Duration batchWindow;

  final Map<String, Stock> _bySymbol = {};
  final Map<String, Quote> _snapshot = {};
  final Map<String, Quote> _pending = {};
  final _updates = StreamController<Map<String, Quote>>.broadcast();

  StreamSubscription<PriceTick>? _tickSub;
  Timer? _flushTimer;

  @override
  List<Stock> get stocks => _stocks;

  @override
  Stock? stockFor(String symbol) => _bySymbol[symbol];

  @override
  Map<String, Quote> get snapshot => Map.unmodifiable(_snapshot);

  @override
  Quote? latest(String symbol) => _snapshot[symbol];

  @override
  Stream<Map<String, Quote>> get updates => _updates.stream;

  @override
  int get ticksPerSecondPerStock => _feed.ticksPerSecondPerStock;

  @override
  Future<void> setTicksPerSecondPerStock(int value) async {
    _feed.ticksPerSecondPerStock = value;
    await _settings?.writeTickRate(value);
  }

  @override
  void start() {
    _tickSub ??= _feed.ticks.listen(_onTick);
    _feed.start();
  }

  @override
  void pause() => _feed.stop();

  void _onTick(PriceTick tick) {
    final current = _snapshot[tick.symbol];
    if (current == null) return; // Unknown symbol: ignore defensively.
    final next = current.next(tick.price, tick.timestamp);
    _snapshot[tick.symbol] = next;
    _pending[tick.symbol] = next;
    _flushTimer ??= Timer(batchWindow, _flush);
  }

  void _flush() {
    _flushTimer = null;
    if (_pending.isEmpty || _updates.isClosed) return;
    final batch = Map<String, Quote>.unmodifiable(_pending);
    _pending.clear();
    _updates.add(batch);
  }

  @override
  Future<void> dispose() async {
    _flushTimer?.cancel();
    await _tickSub?.cancel();
    await _feed.dispose();
    await _updates.close();
  }
}
