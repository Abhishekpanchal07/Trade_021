import '../../../../core/money/money.dart';
import '../../../../core/storage/hive_storage.dart';
import '../../domain/entities/holding.dart';

/// Hive (de)serialisation for [Holding].
abstract final class HoldingModel {
  // Record field names (the persisted schema).
  static const _symbol = 'symbol';
  static const _quantity = 'quantity';
  static const _investedPaise = 'investedPaise';

  static Map<String, Object> toMap(Holding h) => {
        _symbol: h.symbol,
        _quantity: h.quantity,
        _investedPaise: h.invested.paise,
      };

  /// Returns `null` for malformed records instead of throwing, so one bad
  /// entry cannot prevent the app from starting.
  static Holding? fromMap(Object? raw) {
    final map = asStringMap(raw);
    if (map == null) return null;
    final symbol = map[_symbol];
    final quantity = map[_quantity];
    final invested = map[_investedPaise];
    if (symbol is! String || quantity is! int || invested is! int) return null;
    if (quantity <= 0 || invested < 0) return null;
    return Holding(
        symbol: symbol, quantity: quantity, invested: Money.paise(invested));
  }
}
