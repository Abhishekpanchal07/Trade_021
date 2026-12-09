import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trade_021/features/market/data/datasources/mock_market_feed.dart';
import 'package:trade_021/features/market/data/datasources/stock_catalog.dart';
import 'package:trade_021/features/market/data/repositories/market_repository_impl.dart';
import 'package:trade_021/features/market/domain/entities/quote.dart';
import 'package:trade_021/features/market/presentation/bloc/market_bloc.dart';
import 'package:trade_021/features/market/presentation/widgets/live_quote.dart';

import '../../helpers/fakes.dart';

void main() {
  group('MockMarketFeed', () {
    test('prices stay on the ₹0.05 grid and within the circuit band', () {
      final feed = MockMarketFeed(stocks: StockCatalog.all, random: Random(7));
      final ticks = <PriceTick>[];
      final sub = feed.ticks.listen(ticks.add);
      for (var i = 0; i < 20000; i++) {
        feed.emitTick();
      }
      return Future<void>.delayed(Duration.zero, () {
        expect(ticks, hasLength(20000));
        for (final t in ticks) {
          final ref = StockCatalog.all
              .firstWhere((s) => s.symbol == t.symbol)
              .referencePrice
              .paise;
          expect(t.price.paise % MockMarketFeed.tickSizePaise, 0);
          expect(t.price.paise, inInclusiveRange(ref * 0.8 - 5, ref * 1.2 + 5));
        }
        sub.cancel();
      });
    });

    test(
      'emits exactly the configured overall rate, carrying fractions',
      () async {
        var now = DateTime(2026);
        final feed = MockMarketFeed(
          stocks: StockCatalog.all,
          ticksPerSecondPerStock: 5,
          clock: () => now,
        );
        var count = 0;
        final sub = feed.ticks.listen((_) => count++);
        feed.onWake(); // establishes the baseline
        // 250 uneven wake-ups totalling 4 s (some timers fire late).
        for (var i = 0; i < 250; i++) {
          now = now.add(Duration(milliseconds: i.isEven ? 10 : 22));
          feed.onWake();
        }
        await Future<void>.delayed(Duration.zero);
        await sub.cancel();
        // 5/s × 10 stocks × 4 s.
        expect(count, 200);
      },
    );
  });

  group('MarketRepositoryImpl', () {
    test(
      'coalesces a burst into one batch, snapshot is always latest',
      () async {
        final feed = MockMarketFeed(
          stocks: StockCatalog.all,
          random: Random(1),
        );
        final repo = MarketRepositoryImpl(
          feed: feed,
          stocks: StockCatalog.all,
          batchWindow: const Duration(milliseconds: 20),
        );
        final batches = <Map<String, Quote>>[];
        repo.updates.listen(batches.add);
        repo.start();
        feed.stop(); // drive ticks manually

        final last = <String, PriceTick>{};
        feed.ticks.listen((t) => last[t.symbol] = t);
        for (var i = 0; i < 500; i++) {
          feed.emitTick();
        }
        await Future<void>.delayed(Duration.zero);
        for (final e in last.entries) {
          expect(repo.latest(e.key)!.ltp, e.value.price);
        }

        await Future<void>.delayed(const Duration(milliseconds: 40));
        expect(batches, hasLength(1));
        expect(batches.single.length, lessThanOrEqualTo(10));
        for (final q in batches.single.values) {
          expect(q.ltp, last[q.symbol]!.price);
        }
        await repo.dispose();
      },
    );
  });

  testWidgets('a tick rebuilds only the cells for that symbol', (tester) async {
    final market = FakeMarketRepository();
    final builds = <String, int>{};

    await tester.pumpWidget(
      BlocProvider(
        create: (_) => MarketBloc(market)..add(const MarketStarted()),
        child: MaterialApp(
          home: Column(
            children: [
              for (final symbol in ['ITC', 'SBIN', 'ITC'])
                LiveQuote(
                  symbol: symbol,
                  builder: (context, quote) {
                    builds[symbol] = (builds[symbol] ?? 0) + 1;
                    return Text('${quote?.ltp.paise}');
                  },
                ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    builds.clear();

    market.setPrice('ITC', '470.00');
    await tester.pump();
    await tester.pump();

    expect(builds['SBIN'], isNull); // untouched
    expect(builds['ITC'], 2); // both ITC rows, same value
    expect(find.text('47000'), findsNWidgets(2));
    await tester.pumpWidget(const SizedBox()); // disposes the bloc
  });
}
