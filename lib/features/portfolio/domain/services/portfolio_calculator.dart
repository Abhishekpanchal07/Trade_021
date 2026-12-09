import 'package:equatable/equatable.dart';

import '../../../../core/money/money.dart';
import '../entities/holding.dart';

/// Mark-to-market figures for one holding at a given LTP.
class HoldingValuation extends Equatable {
  factory HoldingValuation({required Holding holding, required Money ltp}) {
    final currentValue = ltp.times(holding.quantity);
    final pnl = currentValue - holding.invested;
    return HoldingValuation._(
      holding: holding,
      ltp: ltp,
      currentValue: currentValue,
      pnl: pnl,
      pnlBasisPoints: pnl.basisPointsOf(holding.invested),
    );
  }

  const HoldingValuation._({
    required this.holding,
    required this.ltp,
    required this.currentValue,
    required this.pnl,
    required this.pnlBasisPoints,
  });

  final Holding holding;
  final Money ltp;
  final Money currentValue;
  final Money pnl;
  final int pnlBasisPoints;

  String get symbol => holding.symbol;

  @override
  List<Object?> get props => [holding, ltp];
}

/// Aggregate figures across all holdings.
class PortfolioSummary extends Equatable {
  const PortfolioSummary({
    required this.invested,
    required this.currentValue,
    required this.holdingsCount,
  });

  static const empty = PortfolioSummary(
    invested: Money.zero,
    currentValue: Money.zero,
    holdingsCount: 0,
  );

  final Money invested;
  final Money currentValue;
  final int holdingsCount;

  Money get pnl => currentValue - invested;
  int get pnlBasisPoints => pnl.basisPointsOf(invested);

  @override
  List<Object?> get props => [invested, currentValue, holdingsCount];
}

enum HoldingsSortField { pnl, symbol, currentValue }

class HoldingsSort extends Equatable {
  const HoldingsSort(this.field, {required this.descending});

  /// Default: biggest P&L first.
  static const initial = HoldingsSort(HoldingsSortField.pnl, descending: true);

  final HoldingsSortField field;
  final bool descending;

  /// Selecting the active field flips direction; a new field gets its
  /// natural default (A→Z for symbol, high→low for numbers).
  HoldingsSort select(HoldingsSortField next) => next == field
      ? HoldingsSort(field, descending: !descending)
      : HoldingsSort(next, descending: next != HoldingsSortField.symbol);

  @override
  List<Object?> get props => [field, descending];
}

/// Pure portfolio maths. Every figure is integer paise, so the summary is
/// always exactly the sum of the rows it was computed from.
abstract final class PortfolioCalculator {
  static List<HoldingValuation> valuate(
    Iterable<Holding> holdings,
    Money? Function(String symbol) ltpOf,
  ) => [
    for (final h in holdings)
      // Fallback to average cost only if no price exists (unknown symbol),
      // which shows a neutral zero P&L rather than crashing.
      HoldingValuation(holding: h, ltp: ltpOf(h.symbol) ?? h.averageCost),
  ];

  static PortfolioSummary summarize(Iterable<HoldingValuation> rows) {
    var invested = Money.zero;
    var current = Money.zero;
    var count = 0;
    for (final r in rows) {
      invested += r.holding.invested;
      current += r.currentValue;
      count++;
    }
    return PortfolioSummary(
      invested: invested,
      currentValue: current,
      holdingsCount: count,
    );
  }

  /// Returns symbols in display order. Ties break on symbol so the order is
  /// stable and doesn't flicker between equal rows.
  static List<String> sortedSymbols(
    List<HoldingValuation> rows,
    HoldingsSort sort,
  ) {
    int compare(HoldingValuation a, HoldingValuation b) {
      final primary = switch (sort.field) {
        HoldingsSortField.pnl => a.pnl.compareTo(b.pnl),
        HoldingsSortField.currentValue => a.currentValue.compareTo(
          b.currentValue,
        ),
        HoldingsSortField.symbol => a.symbol.compareTo(b.symbol),
      };
      final directed = sort.descending ? -primary : primary;
      return directed != 0 ? directed : a.symbol.compareTo(b.symbol);
    }

    final sorted = [...rows]..sort(compare);
    return [for (final r in sorted) r.symbol];
  }
}
