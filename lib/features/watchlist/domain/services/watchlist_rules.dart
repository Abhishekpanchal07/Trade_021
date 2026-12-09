import '../../../../core/constants/constants.dart';
import '../../../../core/error/failures.dart';
import '../entities/watchlist.dart';

/// Business rules for watchlists, as pure functions.
abstract final class WatchlistRules {
  static const int maxNameLength = AppConfig.maxWatchlistNameLength;
  static const int maxWatchlists = AppConfig.maxWatchlists;

  static final _whitespace = RegExp(r'\s+');
  static final _validName = RegExp(
    '^(?:${AppConfig.watchlistNameAllowedChars})+\$',
  );

  /// Returns the normalised name, or throws [ValidationFailure].
  ///
  /// [excludingId] is the watchlist being renamed (it may keep its own name).
  static String validateName(
    String raw,
    List<Watchlist> existing, {
    String? excludingId,
  }) {
    final name = raw.trim().replaceAll(_whitespace, ' ');
    if (name.isEmpty) throw const ValidationFailure(AppStrings.nameEmpty);
    if (!_validName.hasMatch(name)) {
      throw const ValidationFailure(AppStrings.nameInvalidChars);
    }
    if (name.length > maxNameLength) {
      throw ValidationFailure(AppStrings.nameTooLong(maxNameLength));
    }
    final clash = existing.any(
      (w) => w.id != excludingId && w.name.toLowerCase() == name.toLowerCase(),
    );
    if (clash) {
      throw ValidationFailure(AppStrings.nameExists(name));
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
      throw ValidationFailure(AppStrings.tooManyWatchlists(maxWatchlists));
    }
  }
}
