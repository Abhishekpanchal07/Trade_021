import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:trade_021/core/error/failures.dart';
import 'package:trade_021/core/money/money.dart';
import 'package:trade_021/features/portfolio/data/repositories/holdings_repository_impl.dart';
import 'package:trade_021/features/trading/data/repositories/order_repository_impl.dart';
import 'package:trade_021/features/trading/data/repositories/wallet_repository_impl.dart';
import 'package:trade_021/features/trading/domain/entities/order.dart';
import 'package:trade_021/features/trading/domain/usecases/place_order.dart';

import '../../helpers/fakes.dart';

void main() {
  final hive = TestHive();
  late FakeMarketRepository market;
  late WalletRepositoryImpl wallet;
  late HoldingsRepositoryImpl holdings;
  late OrderRepositoryImpl orders;
  late PlaceOrder placeOrder;
  late Box<dynamic> walletBox, holdingsBox, ordersBox;

  setUp(() async {
    await hive.setUp();
    market = FakeMarketRepository();
    walletBox = await hive.box('wallet');
    holdingsBox = await hive.box('holdings');
    ordersBox = await hive.box('orders');
    wallet = WalletRepositoryImpl(
      walletBox,
      initialBalance: const Money.rupees(10000),
    );
    holdings = HoldingsRepositoryImpl(holdingsBox);
    orders = OrderRepositoryImpl(ordersBox);
    placeOrder = PlaceOrder(
      market: market,
      wallet: wallet,
      holdings: holdings,
      orders: orders,
      ids: FakeIdGenerator('o'),
    );
  });

  tearDown(hive.tearDown);

  PlaceOrderRequest buy(String s, int q) =>
      PlaceOrderRequest(symbol: s, side: OrderSide.buy, quantity: q);
  PlaceOrderRequest sell(String s, int q) =>
      PlaceOrderRequest(symbol: s, side: OrderSide.sell, quantity: q);

  test('buy debits qty × LTP at submit and creates a holding', () async {
    market.setPrice('ITC', '468.35');
    final order = await placeOrder(buy('ITC', 3));

    expect(order.price, Money.parse('468.35'));
    expect(wallet.balance, Money.parse('8594.95')); // 10000 - 1405.05
    expect(holdings.holdingFor('ITC')!.quantity, 3);
    expect(holdings.holdingFor('ITC')!.invested, Money.parse('1405.05'));
    expect(orders.orders.single.id, order.id);
  });

  test('uses the price at execution, not an earlier one', () async {
    market.setPrice('ITC', '400.00');
    market.setPrice('ITC', '401.15'); // moved before submit executes
    final order = await placeOrder(buy('ITC', 1));
    expect(order.price, Money.parse('401.15'));
  });

  test('second buy updates quantity and average cost', () async {
    market.setPrice('ITC', '400.00');
    await placeOrder(buy('ITC', 2));
    market.setPrice('ITC', '410.05');
    await placeOrder(buy('ITC', 1));
    final h = holdings.holdingFor('ITC')!;
    expect(h.quantity, 3);
    expect(h.invested, Money.parse('1210.05'));
    expect(h.averageCost, Money.parse('403.35'));
  });

  test('buy beyond balance is rejected and changes nothing', () async {
    market.setPrice('LT', '3655.00');
    await expectLater(
      placeOrder(buy('LT', 3)),
      throwsA(isA<InsufficientFundsFailure>()),
    );
    expect(wallet.balance, const Money.rupees(10000));
    expect(holdings.holdings, isEmpty);
    expect(orders.orders, isEmpty);
  });

  test('concurrent buys cannot double-spend the balance', () async {
    market.setPrice('SBIN', '1000.00');
    final results = await Future.wait([
      placeOrder(buy('SBIN', 6)).then((_) => true, onError: (_) => false),
      placeOrder(buy('SBIN', 6)).then((_) => true, onError: (_) => false),
    ]);
    expect(results.where((ok) => ok).length, 1);
    expect(wallet.balance, const Money.rupees(4000));
  });

  test('sell more than held is rejected', () async {
    market.setPrice('ITC', '100.00');
    await placeOrder(buy('ITC', 2));
    await expectLater(
      placeOrder(sell('ITC', 3)),
      throwsA(isA<InsufficientHoldingsFailure>()),
    );
    await expectLater(
      placeOrder(sell('TCS', 1)),
      throwsA(isA<InsufficientHoldingsFailure>()),
    );
  });

  test('selling to zero removes the holding and books P&L', () async {
    market.setPrice('ITC', '100.00');
    await placeOrder(buy('ITC', 2));
    market.setPrice('ITC', '105.50');
    final order = await placeOrder(sell('ITC', 2));

    expect(holdings.holdingFor('ITC'), isNull);
    expect(order.realizedPnl, Money.parse('11.00'));
    expect(wallet.balance, Money.parse('10011.00'));
  });

  test('state survives a restart', () async {
    market.setPrice('ITC', '100.00');
    await placeOrder(buy('ITC', 2));

    final w = WalletRepositoryImpl(await hive.reopen(walletBox));
    final h = HoldingsRepositoryImpl(await hive.reopen(holdingsBox));
    final o = OrderRepositoryImpl(await hive.reopen(ordersBox));
    expect(w.balance, const Money.rupees(9800));
    expect(h.holdingFor('ITC')!.quantity, 2);
    expect(o.orders, hasLength(1));
  });
}
