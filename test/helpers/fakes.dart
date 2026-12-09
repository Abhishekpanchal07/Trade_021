import 'dart:async';
import 'dart:io';

import 'package:hive_ce/hive_ce.dart';
import 'package:trade_021/core/money/money.dart';
import 'package:trade_021/core/utils/id_generator.dart';
import 'package:trade_021/features/market/data/datasources/stock_catalog.dart';
import 'package:trade_021/features/market/domain/entities/quote.dart';
import 'package:trade_021/features/market/domain/entities/stock.dart';
import 'package:trade_021/features/market/domain/repositories/market_repository.dart';

/// Sequential, predictable ids: `prefix-0`, `prefix-1`, ...
class FakeIdGenerator implements IdGenerator {
  FakeIdGenerator([this.prefix = 'id']);

  final String prefix;
  var _next = 0;

  @override
  String next() => '$prefix-${_next++}';
}

/// Market repository whose prices are set by the test.
class FakeMarketRepository implements MarketRepository {
  FakeMarketRepository([List<Stock>? stocks])
      : _stocks = stocks ?? StockCatalog.all {
    for (final s in _stocks) {
      _quotes[s.symbol] = Quote(
        symbol: s.symbol,
        ltp: s.referencePrice,
        previousClose: s.referencePrice,
        dayHigh: s.referencePrice,
        dayLow: s.referencePrice,
        sequence: 0,
        timestamp: DateTime(2026),
      );
    }
  }

  final List<Stock> _stocks;
  final Map<String, Quote> _quotes = {};
  final _updates = StreamController<Map<String, Quote>>.broadcast();
  int _rate = 2;

  void setPrice(String symbol, String rupees) {
    final next = _quotes[symbol]!.next(Money.parse(rupees), DateTime(2026));
    _quotes[symbol] = next;
    _updates.add({symbol: next});
  }

  @override
  List<Stock> get stocks => _stocks;

  @override
  Stock? stockFor(String symbol) =>
      _stocks.where((s) => s.symbol == symbol).firstOrNull;

  @override
  Map<String, Quote> get snapshot => Map.unmodifiable(_quotes);

  @override
  Quote? latest(String symbol) => _quotes[symbol];

  @override
  Stream<Map<String, Quote>> get updates => _updates.stream;

  @override
  int get ticksPerSecondPerStock => _rate;

  @override
  Future<void> setTicksPerSecondPerStock(int value) async => _rate = value;

  @override
  void start() {}

  @override
  void pause() {}

  @override
  Future<void> dispose() => _updates.close();
}

/// Opens real Hive boxes in a throwaway directory.
class TestHive {
  late Directory _dir;
  var _counter = 0;

  Future<void> setUp() async {
    _dir = await Directory.systemTemp.createTemp('trade_021_test');
    Hive.init(_dir.path);
  }

  Future<Box<dynamic>> box(String name) =>
      Hive.openBox<dynamic>('${name}_${_counter++}');

  /// Re-opens a box by its exact name (to simulate an app restart).
  Future<Box<dynamic>> reopen(Box<dynamic> box) async {
    final name = box.name;
    await box.close();
    return Hive.openBox<dynamic>(name);
  }

  Future<void> tearDown() async {
    await Hive.close();
    await _dir.delete(recursive: true);
  }
}
