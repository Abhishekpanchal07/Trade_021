import '../../../../core/error/failures.dart';
import '../entities/watchlist.dart';

/// Business rules for watchlists, as pure functions.
abstract final class WatchlistRules {
  static const int maxNameLength = 24;
  static const int maxWatchlists = 20;

  /// Returns the normalised name, or throws [ValidationFailure].
  ///
  /// [excludingId] is the watchlist being renamed (it may keep its own name).
  static String validateName(
    String raw,
    List<Watchlist> existing, {
    String? excludingId,
  }) {
    final name = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (name.isEmpty) throw const ValidationFailure('Name cannot be empty');
    if (name.length > maxNameLength) {
      throw const ValidationFailure(
          'Name must be at most $maxNameLength characters');
    }
    final clash = existing.any((w) =>
        w.id != excludingId && w.name.toLowerCase() == name.toLowerCase());
    if (clash) {
      throw ValidationFailure('A watchlist named "$name" already exists');
    }
    return name;
  }

  /// Message for an invalid name, or null when valid. For form validators.
  static String? nameError(
    String raw,
    List<Watchlist> existing, {
    String? excludingId,
  }) {
    try {
      validateName(raw, existing, excludingId: excludingId);
      return null;
    } on ValidationFailure catch (f) {
      return f.message;
    }
  }

  static void ensureCanCreate(List<Watchlist> existing) {
    if (existing.length >= maxWatchlists) {
      throw const ValidationFailure(
          'You can have at most $maxWatchlists watchlists');
    }
  }
}
