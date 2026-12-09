import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive_ce.dart';

import '../../../../core/constants/constants.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/utils/id_generator.dart';
import '../../domain/entities/watchlist.dart';
import '../../domain/repositories/watchlist_repository.dart';
import '../models/watchlist_model.dart';

/// Watchlists persisted in Hive, one record per watchlist keyed by id.
///
/// On the very first launch a starter watchlist is created; if the user later
/// deletes every watchlist it is *not* recreated.
class WatchlistRepositoryImpl implements WatchlistRepository {
  WatchlistRepositoryImpl({
    required this._box,
    required this._settings,
    required this._knownSymbols,
    required this._ids,
  });

  final Box<dynamic> _box;
  final Box<dynamic> _settings;
  final Set<String> _knownSymbols;
  final IdGenerator _ids;

  @override
  Future<List<Watchlist>> loadAll() async {
    await _seedIfFirstLaunch();
    final lists = <Watchlist>[];
    for (final key in _box.keys) {
      final w = WatchlistModel.fromMap(_box.get(key), _knownSymbols);
      if (w == null) {
        debugPrint(AppStrings.skippedRecord(AppStrings.recordWatchlist, key));
        continue;
      }
      lists.add(w);
    }
    lists.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return lists;
  }

  Future<void> _seedIfFirstLaunch() async {
    if (_settings.get(StorageKeys.watchlistsSeeded) == true) return;
    if (_box.isEmpty) {
      final starter = Watchlist(
        id: _ids.next(),
        name: AppStrings.starterWatchlistName,
        symbols: [
          for (final s in AppConfig.starterWatchlistSymbols)
            if (_knownSymbols.contains(s)) s,
        ],
        createdAt: DateTime.now(),
      );
      await save(starter);
      await setSelectedId(starter.id);
    }
    await _settings.put(StorageKeys.watchlistsSeeded, true);
  }

  @override
  Future<void> save(Watchlist watchlist) => _guard(
    () => _box.put(watchlist.id, WatchlistModel.toMap(watchlist)),
    AppStrings.actionSaveWatchlist,
  );

  @override
  Future<void> delete(String id) =>
      _guard(() => _box.delete(id), AppStrings.actionDeleteWatchlist);

  @override
  String? get selectedId {
    final v = _settings.get(StorageKeys.selectedWatchlistId);
    return v is String ? v : null;
  }

  @override
  Future<void> setSelectedId(String? id) => _guard(
    () => id == null
        ? _settings.delete(StorageKeys.selectedWatchlistId)
        : _settings.put(StorageKeys.selectedWatchlistId, id),
    AppStrings.actionSaveSelection,
  );

  Future<void> _guard(Future<void> Function() op, String what) async {
    try {
      await op();
    } catch (e) {
      throw StorageFailure(AppStrings.storageError(what, e));
    }
  }
}
