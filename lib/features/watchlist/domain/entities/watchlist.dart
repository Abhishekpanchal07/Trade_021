import 'package:equatable/equatable.dart';

/// A named, ordered list of unique stock symbols.
///
/// Rows hold symbols only, never prices: prices are always looked up live by
/// symbol, so reordering or duplicating a symbol across lists can't produce a
/// stale or mismatched price.
class Watchlist extends Equatable {
  const Watchlist({
    required this.id,
    required this.name,
    required this.symbols,
    required this.createdAt,
  });

  final String id;
  final String name;
  final List<String> symbols;
  final DateTime createdAt;

  bool contains(String symbol) => symbols.contains(symbol);

  Watchlist renamed(String name) => _copy(name: name);

  /// Appends [symbol] (or inserts at [index]); no-op if already present.
  Watchlist withSymbol(String symbol, {int? index}) {
    if (contains(symbol)) return this;
    final next = [...symbols];
    next.insert((index ?? next.length).clamp(0, next.length), symbol);
    return _copy(symbols: next);
  }

  Watchlist withoutSymbol(String symbol) =>
      _copy(symbols: [...symbols]..remove(symbol));

  /// Moves the item at [oldIndex] so it ends up at [newIndex] (both are
  /// positions in the final list).
  Watchlist moved(int oldIndex, int newIndex) {
    if (oldIndex < 0 || oldIndex >= symbols.length) return this;
    final next = [...symbols];
    final item = next.removeAt(oldIndex);
    next.insert(newIndex.clamp(0, next.length), item);
    return _copy(symbols: next);
  }

  Watchlist _copy({String? name, List<String>? symbols}) => Watchlist(
        id: id,
        name: name ?? this.name,
        symbols: List.unmodifiable(symbols ?? this.symbols),
        createdAt: createdAt,
      );

  @override
  List<Object?> get props => [id, name, symbols, createdAt];
}
