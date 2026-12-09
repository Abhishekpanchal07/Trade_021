import 'package:flutter_test/flutter_test.dart';
import 'package:trade_021/core/money/money.dart';
import 'package:trade_021/features/portfolio/domain/entities/holding.dart';
import 'package:trade_021/features/portfolio/domain/services/portfolio_calculator.dart';

void main() {
  group('Holding', () {
    test('buy updates quantity and cost basis exactly', () {
      final h = Holding(
        symbol: 'INFY',
        quantity: 3,
        invested: Money.parse('300.10'),
      ).addBuy(quantity: 2, price: Money.parse('110.05'));
      expect(h.quantity, 5);
      expect(h.invested, Money.parse('520.20'));
      expect(h.averageCost, Money.parse('104.04'));
    });

    test('partial sell keeps average cost; full sell releases all cost', () {
      final h = Holding(
        symbol: 'INFY',
        quantity: 3,
        invested: Money.parse('100.00'),
      );
      // 100/3 = 33.333... ; selling 1 releases 33.33, leaving 66.67.
      expect(h.costOf(1), Money.parse('33.33'));
      final rest = h.afterSell(1)!;
      expect(rest.quantity, 2);
      expect(rest.invested, Money.parse('66.67'));
      // Selling the remainder releases exactly what is left: no residue.
      expect(rest.costOf(2), rest.invested);
      expect(rest.afterSell(2), isNull);
    });
  });

  group('PortfolioCalculator', () {
    final holdings = [
      Holding(symbol: 'A', quantity: 10, invested: Money.parse('1000.00')),
      Holding(symbol: 'B', quantity: 5, invested: Money.parse('500.00')),
      Holding(symbol: 'C', quantity: 1, invested: Money.parse('50.00')),
    ];
    final ltps = {
      'A': Money.parse('95.00'), // -50
      'B': Money.parse('120.00'), // +100
      'C': Money.parse('60.00'), // +10
    };

    test('summary equals sum of rows', () {
      final rows = PortfolioCalculator.valuate(holdings, (s) => ltps[s]);
      final summary = PortfolioCalculator.summarize(rows);
      expect(summary.invested, Money.parse('1550.00'));
      expect(
        summary.currentValue,
        rows.fold<Money>(Money.zero, (a, r) => a + r.currentValue),
      );
      expect(summary.pnl, rows.fold<Money>(Money.zero, (a, r) => a + r.pnl));
      expect(summary.pnl, Money.parse('60.00'));
    });

    test('default sort is P&L descending and reorders as prices move', () {
      var rows = PortfolioCalculator.valuate(holdings, (s) => ltps[s]);
      expect(PortfolioCalculator.sortedSymbols(rows, HoldingsSort.initial), [
        'B',
        'C',
        'A',
      ]);

      // A crosses from loss to the biggest gain.
      final moved = {...ltps, 'A': Money.parse('130.00')};
      rows = PortfolioCalculator.valuate(holdings, (s) => moved[s]);
      expect(PortfolioCalculator.sortedSymbols(rows, HoldingsSort.initial), [
        'A',
        'B',
        'C',
      ]);
    });

    test('sort by symbol and by value', () {
      final rows = PortfolioCalculator.valuate(holdings, (s) => ltps[s]);
      expect(
        PortfolioCalculator.sortedSymbols(
          rows,
          const HoldingsSort(HoldingsSortField.symbol, descending: false),
        ),
        ['A', 'B', 'C'],
      );
      expect(
        PortfolioCalculator.sortedSymbols(
          rows,
          const HoldingsSort(HoldingsSortField.currentValue, descending: true),
        ),
        ['A', 'B', 'C'],
      );
    });
  });
}
