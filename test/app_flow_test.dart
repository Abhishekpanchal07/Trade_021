import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trade_021/app/app.dart';
import 'package:trade_021/core/constants/constants.dart';
import 'package:trade_021/core/di/injection_container.dart';
import 'package:trade_021/core/money/money.dart';
import 'package:trade_021/core/utils/id_generator.dart';
import 'package:trade_021/features/market/domain/repositories/market_repository.dart';
import 'package:trade_021/features/portfolio/domain/repositories/holdings_repository.dart';
import 'package:trade_021/features/portfolio/presentation/widgets/holding_row.dart';
import 'package:trade_021/features/trading/domain/repositories/order_repository.dart';
import 'package:trade_021/features/trading/domain/repositories/wallet_repository.dart';
import 'package:trade_021/features/watchlist/domain/entities/watchlist.dart';
import 'package:trade_021/features/watchlist/domain/repositories/watchlist_repository.dart';

import 'helpers/fakes.dart';
import 'helpers/in_memory_repositories.dart';

void main() {
  late FakeMarketRepository market;

  setUp(() async {
    await sl.reset();
    market = FakeMarketRepository();
    // Fake data layer + the real use cases and blocs.
    sl
      ..registerSingleton<IdGenerator>(FakeIdGenerator('order-id'))
      ..registerSingleton<MarketRepository>(market)
      ..registerSingleton<WalletRepository>(
        InMemoryWalletRepository(const Money.rupees(100000)),
      )
      ..registerSingleton<HoldingsRepository>(InMemoryHoldingsRepository())
      ..registerSingleton<OrderRepository>(InMemoryOrderRepository())
      ..registerSingleton<WatchlistRepository>(
        InMemoryWatchlistRepository([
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
      );
    registerDomainAndPresentation();
  });

  tearDown(sl.reset);

  Future<void> tick(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600)); // let flash finish
  }

  testWidgets('watchlist → ticket → confirmation → holdings with live P&L', (
    tester,
  ) async {
    await tester.pumpWidget(const TradeApp());
    await tick(tester);

    // Watchlist rows update in place on a tick.
    expect(find.text(AppStrings.watchlistChip('Main', 2)), findsOneWidget);
    market.setPrice('ITC', '470.00');
    await tick(tester);
    expect(find.text('₹470.00'), findsOneWidget);

    // Tapping a row opens the ticket (go_router) pre-filled with that stock.
    await tester.tap(find.text('ITC').first);
    await tick(tester);
    expect(find.text(AppStrings.marketPriceLtp), findsOneWidget);

    final qty = find.byType(TextField);
    String fieldText() => tester.widget<TextField>(qty).controller!.text;

    // Only digits get in: letters, signs and decimal points are dropped.
    await tester.enterText(qty, 'abc');
    await tick(tester);
    expect(fieldText(), isEmpty);
    await tester.enterText(qty, '-1.5x');
    await tick(tester);
    expect(fieldText(), '15');

    await tester.enterText(qty, '0');
    await tick(tester);
    expect(find.text(AppStrings.quantityPositive), findsOneWidget);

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

    // The keyboard's done/✓ key only closes the keyboard: no order placed.
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tick(tester);
    expect(find.text(AppStrings.orderExecuted), findsNothing);
    expect(sl<OrderRepository>().orders, isEmpty);
    expect(find.text(AppStrings.marketPriceLtp), findsOneWidget);

    await tester.tap(find.text(AppStrings.submitLabel(AppStrings.buy, '10')));
    await tick(tester);
    expect(find.text(AppStrings.orderExecuted), findsOneWidget);
    expect(find.text(AppStrings.filledAt('₹471.05')), findsOneWidget);
    expect(sl<WalletRepository>().balance, Money.parse('95289.50'));

    await tester.tap(find.text(AppStrings.done));
    await tick(tester);

    // Holdings shows the new position and updates P&L on tick.
    await tester.tap(find.text(AppStrings.navHoldings));
    await tick(tester);
    expect(find.byType(HoldingRow), findsOneWidget);
    market.setPrice('ITC', '481.05');
    await tick(tester);
    expect(find.text('+₹100.00'), findsWidgets); // row and summary agree
  });

  testWidgets('empty states', (tester) async {
    await tester.pumpWidget(const TradeApp());
    await tick(tester);
    await tester.tap(find.text(AppStrings.navHoldings));
    await tick(tester);
    expect(find.text(AppStrings.noHoldings), findsOneWidget);
    await tester.tap(find.text(AppStrings.navOrders));
    await tick(tester);
    expect(find.text(AppStrings.noOrders), findsOneWidget);
  });

  testWidgets('deep link opens the ticket on Sell', (tester) async {
    await tester.pumpWidget(
      TradeApp(initialLocation: RoutePaths.orderTicketFor('TCS', sell: true)),
    );
    await tick(tester);
    expect(find.text(AppStrings.marketPriceLtp), findsOneWidget);
    expect(find.text(AppStrings.balanceAfterSell), findsOneWidget);
  });

  testWidgets('unknown route shows the error page', (tester) async {
    await tester.pumpWidget(const TradeApp(initialLocation: '/nope'));
    await tick(tester);
    expect(find.text(AppStrings.pageNotFound), findsOneWidget);
  });

  testWidgets('confirmation for an unknown order id is handled', (
    tester,
  ) async {
    await tester.pumpWidget(
      TradeApp(initialLocation: RoutePaths.orderConfirmationFor('missing')),
    );
    await tick(tester);
    expect(find.text(AppStrings.orderNotFound), findsOneWidget);
  });
}
