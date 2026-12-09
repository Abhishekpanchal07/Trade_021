import '../../../../core/storage/hive_storage.dart';
import '../../domain/entities/watchlist.dart';

/// Hive (de)serialisation for [Watchlist].
abstract final class WatchlistModel {
  // Record field names (the persisted schema).
  static const _id = 'id';
  static const _name = 'name';
  static const _symbols = 'symbols';
  static const _createdAtMs = 'createdAtMs';

  static Map<String, Object> toMap(Watchlist w) => {
    _id: w.id,
    _name: w.name,
    _symbols: w.symbols,
    _createdAtMs: w.createdAt.millisecondsSinceEpoch,
  };

  /// Returns `null` for malformed records. Symbols not in [knownSymbols]
  /// (e.g. a delisted stock) and duplicates are dropped.
  static Watchlist? fromMap(Object? raw, Set<String> knownSymbols) {
    final m = asStringMap(raw);
    if (m == null) return null;
    final id = m[_id];
    final name = m[_name];
    final symbols = m[_symbols];
    final created = m[_createdAtMs];
    if (id is! String ||
        name is! String ||
        symbols is! List ||
        created is! int) {
      return null;
    }
    final seen = <String>{};
    final cleaned = [
      for (final s in symbols)
        if (s is String && knownSymbols.contains(s) && seen.add(s)) s,
    ];
    return Watchlist(
      id: id,
      name: name,
      symbols: List.unmodifiable(cleaned),
      createdAt: DateTime.fromMillisecondsSinceEpoch(created),
    );
  }
}
