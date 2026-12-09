import 'package:equatable/equatable.dart';

import '../../../../core/money/money.dart';

/// Latest market state for one symbol.
///
/// Immutable: each tick produces a new instance, so widgets can cheaply
/// decide whether to rebuild by comparing [sequence].
class Quote extends Equatable {
  const Quote({
    required this.symbol,
    required this.ltp,
    required this.previousClose,
    required this.dayHigh,
    required this.dayLow,
    required this.sequence,
    required this.timestamp,
  });

  final String symbol;

  /// Last traded price.
  final Money ltp;
  final Money previousClose;
  final Money dayHigh;
  final Money dayLow;

  /// Monotonic per-symbol tick counter; increases on every update.
  final int sequence;
  final DateTime timestamp;

  Money get change => ltp - previousClose;

  /// Day change in basis points (12.34% == 1234).
  int get changeBasisPoints => change.basisPointsOf(previousClose);

  Quote next(Money price, DateTime at) => Quote(
        symbol: symbol,
        ltp: price,
        previousClose: previousClose,
        dayHigh: price > dayHigh ? price : dayHigh,
        dayLow: price < dayLow ? price : dayLow,
        sequence: sequence + 1,
        timestamp: at,
      );

  // Identity of a quote is (symbol, sequence); comparing the rest is redundant.
  @override
  List<Object?> get props => [symbol, sequence];
}
