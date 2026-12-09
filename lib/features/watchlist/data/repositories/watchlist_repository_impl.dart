import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive_ce.dart';

import '../../../../core/error/failures.dart';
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
    required this._newId,
  });

  static const _selectedKey = 'selected_watchlist_id';
  static const _seededKey = 'watchlists_seeded';
  static const _starterSymbols = ['RELIANCE', 'TCS', 'HDFCBANK', 'INFY', 'ITC'];

  final Box<dynamic> _box;
  final Box<dynamic> _settings;
  final Set<String> _knownSymbols;
  final String Function() _newId;

  @override
  Future<List<Watchlist>> loadAll() async {
    await _seedIfFirstLaunch();
    final lists = <Watchlist>[];
    for (final key in _box.keys) {
      final w = WatchlistModel.fromMap(_box.get(key), _knownSymbols);
      if (w == null) {
        debugPrint('Skipping malformed watchlist record "$key"');
        continue;
      }
      lists.add(w);
    }
    lists.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return lists;
  }

  Future<void> _seedIfFirstLaunch() async {
    if (_settings.get(_seededKey) == true) return;
    if (_box.isEmpty) {
      final starter = Watchlist(
        id: _newId(),
        name: 'My Watchlist',
        symbols: [
          for (final s in _starterSymbols)
            if (_knownSymbols.contains(s)) s,
        ],
        createdAt: DateTime.now(),
      );
      await save(starter);
      await setSelectedId(starter.id);
    }
    await _settings.put(_seededKey, true);
  }

  @override
  Future<void> save(Watchlist watchlist) => _guard(
      () => _box.put(watchlist.id, WatchlistModel.toMap(watchlist)),
      'save watchlist');

  @override
  Future<void> delete(String id) =>
      _guard(() => _box.delete(id), 'delete watchlist');

  @override
  String? get selectedId {
    final v = _settings.get(_selectedKey);
    return v is String ? v : null;
  }

  @override
  Future<void> setSelectedId(String? id) => _guard(
      () => id == null ? _settings.delete(_selectedKey) : _settings.put(_selectedKey, id),
      'save selection');

  Future<void> _guard(Future<void> Function() op, String what) async {
    try {
      await op();
    } catch (e) {
      throw StorageFailure('Could not $what: $e');
    }
  }
}
