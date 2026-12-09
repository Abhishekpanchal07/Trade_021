import '../entities/watchlist.dart';

abstract interface class WatchlistRepository {
  /// All watchlists, oldest first.
  Future<List<Watchlist>> loadAll();

  Future<void> save(Watchlist watchlist);

  Future<void> delete(String id);

  /// The watchlist that was open last session, if any.
  String? get selectedId;

  Future<void> setSelectedId(String? id);
}
