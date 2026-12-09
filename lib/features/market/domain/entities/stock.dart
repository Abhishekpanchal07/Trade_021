import 'package:equatable/equatable.dart';

import '../../../../core/money/money.dart';

/// A tradable instrument. [symbol] is the stable identity used everywhere.
class Stock extends Equatable {
  const Stock({
    required this.symbol,
    required this.name,
    required this.referencePrice,
  });

  final String symbol;
  final String name;

  /// Previous close, used as the baseline for day change.
  final Money referencePrice;

  @override
  List<Object?> get props => [symbol];
}
