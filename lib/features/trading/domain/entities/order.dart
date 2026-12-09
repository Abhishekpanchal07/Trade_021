import 'package:equatable/equatable.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/money/money.dart';

enum OrderSide {
  buy,
  sell;

  String get label => this == buy ? AppStrings.buy : AppStrings.sell;
}

/// An executed (filled) simulated market order.
class Order extends Equatable {
  const Order({
    required this.id,
    required this.symbol,
    required this.side,
    required this.quantity,
    required this.price,
    required this.executedAt,
    required this.balanceAfter,
    this.realizedPnl,
  });

  final String id;
  final String symbol;
  final OrderSide side;
  final int quantity;

  /// LTP at the instant of execution.
  final Money price;
  final DateTime executedAt;

  /// Wallet balance immediately after this order settled.
  final Money balanceAfter;

  /// Profit/loss booked by a sell (proceeds − pro-rata cost). Null for buys.
  final Money? realizedPnl;

  Money get value => price.times(quantity);

  @override
  List<Object?> get props => [id];
}
