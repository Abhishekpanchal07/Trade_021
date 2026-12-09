part of 'watchlist_bloc.dart';

enum WatchlistStatus { loading, ready, failure }

class WatchlistState extends Equatable {
  const WatchlistState({
    this.status = WatchlistStatus.loading,
    this.watchlists = const [],
    this.selectedId,
    this.message,
    this.messageId = 0,
  });

  final WatchlistStatus status;
  final List<Watchlist> watchlists;
  final String? selectedId;

  /// One-shot user-facing message (validation/storage error). [messageId]
  /// increments with each new message so listeners fire even on repeats.
  final String? message;
  final int messageId;

  Watchlist? get selected {
    for (final w in watchlists) {
      if (w.id == selectedId) return w;
    }
    return watchlists.isEmpty ? null : watchlists.first;
  }

  Watchlist? byId(String id) {
    for (final w in watchlists) {
      if (w.id == id) return w;
    }
    return null;
  }

  WatchlistState copyWith({
    WatchlistStatus? status,
    List<Watchlist>? watchlists,
    String? selectedId,
    bool clearSelected = false,
  }) =>
      WatchlistState(
        status: status ?? this.status,
        watchlists: watchlists ?? this.watchlists,
        selectedId: clearSelected ? null : (selectedId ?? this.selectedId),
        message: message,
        messageId: messageId,
      );

  WatchlistState withMessage(String text) => WatchlistState(
        status: status,
        watchlists: watchlists,
        selectedId: selectedId,
        message: text,
        messageId: messageId + 1,
      );

  @override
  List<Object?> get props => [status, watchlists, selectedId, message, messageId];
}
