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

  /// Swipes a watchlist row off-screen and waits for the dismiss + resize
  /// animations (and the resulting bloc update) to finish.
  Future<void> swipeAway(WidgetTester tester, String symbol) async {
    await tester.fling(find.text(symbol).first, const Offset(-600, 0), 1000);
    await tester.pumpAndSettle();
  }

  testWidgets('swipe to remove a stock, undo, and the snackbar expires', (
    tester,
  ) async {
    await tester.pumpWidget(const TradeApp());
    await tick(tester);

    await swipeAway(tester, 'SBIN');
    expect(find.text(AppStrings.watchlistChip('Main', 1)), findsOneWidget);
    expect(find.text(AppStrings.symbolRemoved('SBIN', 'Main')), findsOneWidget);

    await tester.tap(find.text(AppStrings.undo));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.watchlistChip('Main', 2)), findsOneWidget);

    // Remove again and leave it: the snackbar closes on its own.
    await swipeAway(tester, 'SBIN');
    expect(find.text(AppStrings.undo), findsOneWidget);
    await tester.pump(AppDurations.undoSnackBar);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.undo), findsNothing);
    expect(find.text(AppStrings.watchlistChip('Main', 1)), findsOneWidget);
  });

  testWidgets('reorder stocks by dragging the handle', (tester) async {
    await tester.pumpWidget(const TradeApp());
    await tick(tester);

    double top(String symbol) => tester.getTopLeft(find.text(symbol).first).dy;
    expect(top('ITC') < top('SBIN'), isTrue);

    final rowHeight = top('SBIN') - top('ITC');
    final gesture = await tester.startGesture(
      tester.getCenter(find.byIcon(Icons.drag_handle).first),
    );
    await tester.pump(const Duration(milliseconds: 16));
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(Offset(0, rowHeight * 0.2));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await tick(tester);

    expect(top('SBIN') < top('ITC'), isTrue);

    // Each moved row still shows its own stock's ticks (no stale binding).
    market
      ..setPrice('SBIN', '900.00')
      ..setPrice('ITC', '470.00');
    await tick(tester);
    double priceTop(String text) => tester.getTopLeft(find.text(text)).dy;
    expect((priceTop('₹900.00') - top('SBIN')).abs() < rowHeight / 2, isTrue);
    expect((priceTop('₹470.00') - top('ITC')).abs() < rowHeight / 2, isTrue);
  });

  testWidgets('same stock shows one live price everywhere, and prices are '
      'current after navigating away', (tester) async {
    await tester.pumpWidget(const TradeApp());
    await tick(tester);

    market.setPrice('ITC', '475.55');
    await tick(tester);
    expect(find.text('₹475.55'), findsOneWidget); // Main watchlist

    // Second watchlist containing ITC shows the identical price.
    await tester.tap(find.text(AppStrings.watchlistChip('Also ITC', 1)));
    await tick(tester);
    expect(find.text('₹475.55'), findsOneWidget);

    // Markets overview reads the same single source.
    await tester.tap(find.text(AppStrings.navMarkets));
    await tick(tester);
    expect(find.text('₹475.55'), findsOneWidget);

    // Ticks that arrive while another tab is open are shown on return.
    await tester.tap(find.text(AppStrings.navOrders));
    await tick(tester);
    market.setPrice('ITC', '480.10');
    await tick(tester);
    await tester.tap(find.text(AppStrings.navMarkets));
    await tick(tester);
    expect(find.text('₹480.10'), findsOneWidget);
    expect(find.text('₹475.55'), findsNothing);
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
