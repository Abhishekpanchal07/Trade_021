import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import '../constants/storage_keys.dart';

/// Opens and owns every Hive box the app uses.
///
/// Values are stored as plain maps/primitives (no generated TypeAdapters) so
/// the app runs with `flutter pub get && flutter run` and no build_runner step.
/// Each feature's data layer owns the (de)serialisation of its own records.
class HiveStorage {
  HiveStorage._(
    this.watchlists,
    this.wallet,
    this.holdings,
    this.orders,
    this.settings,
  );

  final Box<dynamic> watchlists;
  final Box<dynamic> wallet;
  final Box<dynamic> holdings;
  final Box<dynamic> orders;
  final Box<dynamic> settings;

  /// Opens all boxes. Pass [path] to use a plain directory (tests); otherwise
  /// the platform's application documents directory is used.
  static Future<HiveStorage> open({String? path}) async {
    if (path != null) {
      Hive.init(path);
    } else {
      await Hive.initFlutter();
    }
    final boxes = await Future.wait([
      Hive.openBox<dynamic>(StorageKeys.watchlistsBox),
      Hive.openBox<dynamic>(StorageKeys.walletBox),
      Hive.openBox<dynamic>(StorageKeys.holdingsBox),
      Hive.openBox<dynamic>(StorageKeys.ordersBox),
      Hive.openBox<dynamic>(StorageKeys.settingsBox),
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
