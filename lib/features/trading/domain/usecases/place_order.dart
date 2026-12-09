import '../../../../core/constants/app_strings.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/money/money.dart';
import '../../../../core/utils/id_generator.dart';
import '../../../../core/utils/serial_executor.dart';
import '../../../market/domain/repositories/market_repository.dart';
import '../../../portfolio/domain/entities/holding.dart';
import '../../../portfolio/domain/repositories/holdings_repository.dart';
import '../entities/order.dart';
import '../repositories/order_repository.dart';
import '../repositories/wallet_repository.dart';
import '../services/order_validator.dart';

class PlaceOrderRequest {
  const PlaceOrderRequest({
    required this.symbol,
    required this.side,
    required this.quantity,
  });

  final String symbol;
  final OrderSide side;
  final int quantity;
}

/// Executes a simulated market order at the LTP current *at execution time*.
///
/// The price is read from the market repository inside a serialised section
/// (not taken from the UI), so the fill price is exactly the authoritative
/// LTP at submission and concurrent submissions can't double-spend.
///
/// Throws a [Failure] when a business rule rejects the order.
class PlaceOrder {
  PlaceOrder({
    required this._market,
    required this._wallet,
    required this._holdings,
    required this._orders,
    required this._ids,
    DateTime Function()? clock,
    SerialExecutor? executor,
  }) : _clock = clock ?? DateTime.now,
       _executor = executor ?? SerialExecutor();

  final MarketRepository _market;
  final WalletRepository _wallet;
  final HoldingsRepository _holdings;
  final OrderRepository _orders;
  final IdGenerator _ids;
  final DateTime Function() _clock;
  final SerialExecutor _executor;

  Future<Order> call(PlaceOrderRequest request) =>
      _executor.run(() => _execute(request));

  Future<Order> _execute(PlaceOrderRequest request) async {
    final symbol = request.symbol;
    final quantity = request.quantity;

    if (_market.stockFor(symbol) == null) {
      throw NotFoundFailure(AppStrings.unknownSymbol(symbol));
    }
    if (quantity <= 0 || quantity > OrderValidator.maxQuantity) {
      throw const ValidationFailure(AppStrings.invalidQuantity);
    }
    final quote = _market.latest(symbol);
    if (quote == null || !quote.ltp.isPositive) {
      throw MarketDataFailure(AppStrings.noLivePrice(symbol));
    }

    final price = quote.ltp;
    final balance = _wallet.balance;
    final held = _holdings.holdingFor(symbol);

    final rejection = OrderValidator.checkCapacity(
      symbol: symbol,
      side: request.side,
      quantity: quantity,
      ltp: price,
      balance: balance,
      heldQuantity: held?.quantity ?? 0,
    );
    if (rejection != null) throw rejection;

    final value = price.times(quantity);
    final Money newBalance;
    Money? realized;

    switch (request.side) {
      case OrderSide.buy:
        newBalance = balance - value;
        final updated =
            held?.addBuy(quantity: quantity, price: price) ??
            Holding(symbol: symbol, quantity: quantity, invested: value);
        await _wallet.setBalance(newBalance);
        await _holdings.upsert(updated);
      case OrderSide.sell:
        newBalance = balance + value;
        realized = value - held!.costOf(quantity);
        final remaining = held.afterSell(quantity);
        await _wallet.setBalance(newBalance);
        if (remaining == null) {
          await _holdings.remove(symbol);
        } else {
          await _holdings.upsert(remaining);
        }
    }

    final order = Order(
      id: _ids.next(),
      symbol: symbol,
      side: request.side,
      quantity: quantity,
      price: price,
      executedAt: _clock(),
      balanceAfter: newBalance,
      realizedPnl: realized,
    );
    await _orders.add(order);
    return order;
  }
}
