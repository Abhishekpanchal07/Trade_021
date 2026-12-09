import '../entities/holding.dart';

abstract interface class HoldingsRepository {
  /// All current holdings keyed by symbol.
  Map<String, Holding> get holdings;

  Holding? holdingFor(String symbol);

  /// Emits the current holdings on listen and after every change.
  Stream<Map<String, Holding>> watch();

  /// Inserts or replaces the holding for its symbol.
  Future<void> upsert(Holding holding);

  Future<void> remove(String symbol);
}
