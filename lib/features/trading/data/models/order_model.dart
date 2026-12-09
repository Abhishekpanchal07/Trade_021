import '../../../../core/money/money.dart';
import '../../../../core/storage/hive_storage.dart';
import '../../domain/entities/order.dart';

/// Hive (de)serialisation for [Order].
abstract final class OrderModel {
  // Record field names (the persisted schema).
  static const _id = 'id';
  static const _symbol = 'symbol';
  static const _side = 'side';
  static const _quantity = 'quantity';
  static const _pricePaise = 'pricePaise';
  static const _executedAtMs = 'executedAtMs';
  static const _balanceAfterPaise = 'balanceAfterPaise';
  static const _realizedPnlPaise = 'realizedPnlPaise';

  static Map<String, Object?> toMap(Order o) => {
        _id: o.id,
        _symbol: o.symbol,
        _side: o.side.name,
        _quantity: o.quantity,
        _pricePaise: o.price.paise,
        _executedAtMs: o.executedAt.millisecondsSinceEpoch,
        _balanceAfterPaise: o.balanceAfter.paise,
        _realizedPnlPaise: o.realizedPnl?.paise,
      };

  /// Returns `null` for malformed records.
  static Order? fromMap(Object? raw) {
    final m = asStringMap(raw);
    if (m == null) return null;
    final side = OrderSide.values.asNameMap()[m[_side]];
    final (id, symbol, qty, price, at, balance, realized) = (
      m[_id],
      m[_symbol],
      m[_quantity],
      m[_pricePaise],
      m[_executedAtMs],
      m[_balanceAfterPaise],
      m[_realizedPnlPaise],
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
