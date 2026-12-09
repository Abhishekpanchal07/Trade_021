part of 'watchlist_bloc.dart';

sealed class WatchlistEvent extends Equatable {
  const WatchlistEvent();

  @override
  List<Object?> get props => [];
}

final class WatchlistStarted extends WatchlistEvent {
  const WatchlistStarted();
}

final class WatchlistCreated extends WatchlistEvent {
  const WatchlistCreated(this.name);

  final String name;

  @override
  List<Object?> get props => [name];
}

final class WatchlistRenamed extends WatchlistEvent {
  const WatchlistRenamed(this.id, this.name);

  final String id;
  final String name;

  @override
  List<Object?> get props => [id, name];
}

final class WatchlistDeleted extends WatchlistEvent {
  const WatchlistDeleted(this.id);

  final String id;

  @override
  List<Object?> get props => [id];
}

final class WatchlistSelected extends WatchlistEvent {
  const WatchlistSelected(this.id);

  final String id;

  @override
  List<Object?> get props => [id];
}

final class WatchlistSymbolAdded extends WatchlistEvent {
  const WatchlistSymbolAdded(this.watchlistId, this.symbol, {this.index});

  final String watchlistId;
  final String symbol;

  /// Insert position (used by undo); appends when null.
  final int? index;

  @override
  List<Object?> get props => [watchlistId, symbol, index];
}

final class WatchlistSymbolRemoved extends WatchlistEvent {
  const WatchlistSymbolRemoved(this.watchlistId, this.symbol);

  final String watchlistId;
  final String symbol;

  @override
  List<Object?> get props => [watchlistId, symbol];
}

final class WatchlistSymbolMoved extends WatchlistEvent {
  const WatchlistSymbolMoved(this.watchlistId, this.oldIndex, this.newIndex);

  final String watchlistId;
  final int oldIndex;

  /// Final position after the move (already adjusted for the removal).
  final int newIndex;

  @override
  List<Object?> get props => [watchlistId, oldIndex, newIndex];
}
