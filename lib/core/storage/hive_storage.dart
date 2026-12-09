import 'package:hive_ce_flutter/hive_ce_flutter.dart';

/// Opens and owns every Hive box the app uses.
///
/// Values are stored as plain maps/primitives (no generated TypeAdapters) so
/// the app runs with `flutter pub get && flutter run` and no build_runner step.
/// Each feature's data layer owns the (de)serialisation of its own records.
class HiveStorage {
  HiveStorage._(this.watchlists, this.wallet, this.holdings, this.orders,
      this.settings);

  static const _watchlistsBox = 'watchlists_v1';
  static const _walletBox = 'wallet_v1';
  static const _holdingsBox = 'holdings_v1';
  static const _ordersBox = 'orders_v1';
  static const _settingsBox = 'settings_v1';

  final Box<dynamic> watchlists;
  final Box<dynamic> wallet;
  final Box<dynamic> holdings;
  final Box<dynamic> orders;
  final Box<dynamic> settings;

  static Future<HiveStorage> open() async {
    await Hive.initFlutter();
    final boxes = await Future.wait([
      Hive.openBox<dynamic>(_watchlistsBox),
      Hive.openBox<dynamic>(_walletBox),
      Hive.openBox<dynamic>(_holdingsBox),
      Hive.openBox<dynamic>(_ordersBox),
      Hive.openBox<dynamic>(_settingsBox),
    ]);
    return HiveStorage._(boxes[0], boxes[1], boxes[2], boxes[3], boxes[4]);
  }

  Future<void> close() => Hive.close();
}

/// Safely converts a value read from Hive (which hands back
/// `Map<dynamic, dynamic>`) into a string-keyed map, or `null` if the record
/// is not a map at all (corrupt / foreign data).
Map<String, dynamic>? asStringMap(Object? raw) {
  if (raw is! Map) return null;
  return raw.map((key, value) => MapEntry(key.toString(), value));
}
