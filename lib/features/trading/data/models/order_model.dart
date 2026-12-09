import '../../../../core/money/money.dart';
import '../../../../core/storage/hive_storage.dart';
import '../../domain/entities/order.dart';

/// Hive (de)serialisation for [Order].
abstract final class OrderModel {
  static Map<String, Object?> toMap(Order o) => {
        'id': o.id,
        'symbol': o.symbol,
        'side': o.side.name,
        'quantity': o.quantity,
        'pricePaise': o.price.paise,
        'executedAtMs': o.executedAt.millisecondsSinceEpoch,
        'balanceAfterPaise': o.balanceAfter.paise,
        'realizedPnlPaise': o.realizedPnl?.paise,
      };

  /// Returns `null` for malformed records.
  static Order? fromMap(Object? raw) {
    final m = asStringMap(raw);
    if (m == null) return null;
    final side = OrderSide.values.asNameMap()[m['side']];
    final (id, symbol, qty, price, at, balance, realized) = (
      m['id'],
      m['symbol'],
      m['quantity'],
      m['pricePaise'],
      m['executedAtMs'],
      m['balanceAfterPaise'],
      m['realizedPnlPaise'],
    );
    if (id is! String ||
        symbol is! String ||
        side == null ||
        qty is! int ||
        price is! int ||
        at is! int ||
        balance is! int ||
        (realized != null && realized is! int)) {
      return null;
    }
    return Order(
      id: id,
      symbol: symbol,
      side: side,
      quantity: qty,
      price: Money.paise(price),
      executedAt: DateTime.fromMillisecondsSinceEpoch(at),
      balanceAfter: Money.paise(balance),
      realizedPnl: realized is int ? Money.paise(realized) : null,
    );
  }
}
