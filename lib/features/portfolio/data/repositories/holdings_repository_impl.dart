import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive_ce.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/utils/value_store.dart';
import '../../domain/entities/holding.dart';
import '../../domain/repositories/holdings_repository.dart';
import '../models/holding_model.dart';

/// Holdings persisted in Hive (keyed by symbol) with an in-memory cache.
class HoldingsRepositoryImpl implements HoldingsRepository {
  HoldingsRepositoryImpl(this._box) : _store = ValueStore(_load(_box));

  final Box<dynamic> _box;
  final ValueStore<Map<String, Holding>> _store;

  static Map<String, Holding> _load(Box<dynamic> box) {
    final result = <String, Holding>{};
    for (final key in box.keys) {
      final holding = HoldingModel.fromMap(box.get(key));
      if (holding == null) {
        debugPrint(AppStrings.skippedRecord(AppStrings.recordHolding, key));
        continue;
      }
      result[holding.symbol] = holding;
    }
    return Map.unmodifiable(result);
  }

  @override
  Map<String, Holding> get holdings => _store.value;

  @override
  Holding? holdingFor(String symbol) => _store.value[symbol];

  @override
  Stream<Map<String, Holding>> watch() => _store.watch();

  @override
  Future<void> upsert(Holding holding) async {
    try {
      await _box.put(holding.symbol, HoldingModel.toMap(holding));
    } catch (e) {
      throw StorageFailure(
        AppStrings.storageError(AppStrings.actionSaveHolding, e),
      );
    }
    _store.value = Map.unmodifiable({..._store.value, holding.symbol: holding});
  }

  @override
  Future<void> remove(String symbol) async {
    try {
      await _box.delete(symbol);
    } catch (e) {
      throw StorageFailure(
        AppStrings.storageError(AppStrings.actionRemoveHolding, e),
      );
    }
    _store.value = Map.unmodifiable({..._store.value}..remove(symbol));
  }
}
