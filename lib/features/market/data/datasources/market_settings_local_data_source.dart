import 'package:hive_ce/hive_ce.dart';

/// Persists feed debug settings (currently just the tick rate).
class MarketSettingsLocalDataSource {
  MarketSettingsLocalDataSource(this._box);

  static const _tickRateKey = 'ticks_per_second_per_stock';

  final Box<dynamic> _box;

  int? readTickRate() {
    final value = _box.get(_tickRateKey);
    return value is int && value > 0 ? value : null;
  }

  Future<void> writeTickRate(int value) => _box.put(_tickRateKey, value);
}
