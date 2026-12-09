import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trade_021/app/app.dart';
import 'package:trade_021/app/injection.dart';
import 'package:trade_021/core/money/money.dart';
import 'package:trade_021/features/portfolio/presentation/widgets/holding_row.dart';
import 'package:trade_021/features/trading/domain/usecases/place_order.dart';
import 'package:trade_021/features/watchlist/domain/entities/watchlist.dart';

import 'helpers/fakes.dart';
import 'helpers/in_memory_repositories.dart';

void main() {
  late FakeMarketRepository market;
  late AppDependencies deps;

  setUp(() {
    market = FakeMarketRepository();
    final wallet = InMemoryWalletRepository(Money.rupees(100000));
    final holdings = InMemoryHoldingsRepository();
    final orders = InMemoryOrderRepository();
    var id = 0;
    String newId() => 'id-${id++}-padding';
    deps = AppDependencies(
      market: market,
      wallet: wallet,
      holdings: holdings,
      orders: orders,
      watchlists: InMemoryWatchlistRepository([
        Watchlist(
          id: 'w1',
          name: 'Main',
          symbols: const ['ITC', 'SBIN'],
          createdAt: DateTime(2026),
        ),
        Watchlist(
          id: 'w2',
          name: 'Also ITC',
          symbols: const ['ITC'],
          createdAt: DateTime(2026, 2),
        ),
      ]),
      placeOrder: PlaceOrder(
        market: market,
        wallet: wallet,
        holdings: holdings,
        orders: orders,
        newId: newId,
      ),
      newId: newId,
    );
  });

  Future<void> tick(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600)); // let flash finish
  }

  testWidgets('watchlist → ticket → confirmation → holdings with live P&L',
      (tester) async {
    await tester.pumpWidget(TradeApp(deps: deps));
    await tick(tester);

    // Watchlist rows update in place on a tick.
    expect(find.text('Main (2)'), findsOneWidget);
    market.setPrice('ITC', '470.00');
    await tick(tester);
    expect(find.text('₹470.00'), findsOneWidget);

    // Tapping a row opens the ticket pre-filled with that stock.
    await tester.tap(find.text('ITC').first);
    await tick(tester);
    expect(find.text('Market price (LTP)'), findsOneWidget);

    final qty = find.byType(TextField);
    await tester.enterText(qty, '1.5');
    await tick(tester);
    expect(find.textContaining('whole number'), findsOneWidget);

    await tester.enterText(qty, '0');
    await tick(tester);
    expect(find.text('Quantity must be greater than 0'), findsOneWidget);

    await tester.enterText(qty, '1000');
    await tick(tester);
    expect(find.textContaining('exceeds available balance'), findsOneWidget);

    await tester.enterText(qty, '10');
    await tick(tester);
    expect(find.text('₹4,700.00'), findsOneWidget); // projected value

    // LTP moves while the ticket is open: value follows.
    market.setPrice('ITC', '471.05');
    await tick(tester);
    expect(find.text('₹4,710.50'), findsOneWidget);

    await tester.tap(find.text('BUY 10 @ MARKET'));
    for (var i = 0; i < 5; i++) {
      await tick(tester);
    }
    expect(find.text('Order executed'), findsOneWidget);
    expect(find.text('Filled at ₹471.05'), findsOneWidget);
    expect(deps.wallet.balance, Money.parse('95289.50'));

    await tester.tap(find.text('Done'));
    await tick(tester);

    // Holdings shows the new position and updates P&L on tick.
    await tester.tap(find.text('Holdings'));
    await tick(tester);
    expect(find.byType(HoldingRow), findsOneWidget);
    market.setPrice('ITC', '481.05');
    await tick(tester);
    expect(find.text('+₹100.00'), findsWidgets); // row and summary agree
  });

  testWidgets('empty states', (tester) async {
    await tester.pumpWidget(TradeApp(deps: deps));
    await tick(tester);
    await tester.tap(find.text('Holdings'));
    await tick(tester);
    expect(find.text('No holdings yet'), findsOneWidget);
    await tester.tap(find.text('Orders'));
    await tick(tester);
    expect(find.text('No orders yet'), findsOneWidget);
  });
}
