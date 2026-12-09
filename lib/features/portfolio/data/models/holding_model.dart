import '../../../../core/money/money.dart';
import '../../../../core/storage/hive_storage.dart';
import '../../domain/entities/holding.dart';

/// Hive (de)serialisation for [Holding].
abstract final class HoldingModel {
  static Map<String, Object> toMap(Holding h) => {
        'symbol': h.symbol,
        'quantity': h.quantity,
        'investedPaise': h.invested.paise,
      };

  /// Returns `null` for malformed records instead of throwing, so one bad
  /// entry cannot prevent the app from starting.
  static Holding? fromMap(Object? raw) {
    final map = asStringMap(raw);
    if (map == null) return null;
    final symbol = map['symbol'];
    final quantity = map['quantity'];
    final invested = map['investedPaise'];
    if (symbol is! String || quantity is! int || invested is! int) return null;
    if (quantity <= 0 || invested < 0) return null;
    return Holding(
        symbol: symbol, quantity: quantity, invested: Money.paise(invested));
  }
}
