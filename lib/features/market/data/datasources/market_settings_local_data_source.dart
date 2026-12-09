import 'package:hive_ce/hive_ce.dart';

import '../../../../core/constants/storage_keys.dart';

/// Persists feed debug settings (currently just the tick rate).
class MarketSettingsLocalDataSource {
  MarketSettingsLocalDataSource(this._box);

  final Box<dynamic> _box;

  int? readTickRate() {
    final value = _box.get(StorageKeys.tickRate);
    return value is int && value > 0 ? value : null;
  }

  Future<void> writeTickRate(int value) =>
      _box.put(StorageKeys.tickRate, value);
}
