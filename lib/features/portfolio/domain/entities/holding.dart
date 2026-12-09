import 'package:equatable/equatable.dart';

import '../../../../core/money/money.dart';

/// A long position in one stock.
///
/// The total cost basis ([invested]) is stored rather than the average price:
/// the average is generally not a whole number of paise, and storing a rounded
/// average would leak rounding error into every later P&L figure.
class Holding extends Equatable {
  const Holding({
    required this.symbol,
    required this.quantity,
    required this.invested,
  }) : assert(quantity > 0, 'A holding must have positive quantity');

  final String symbol;
  final int quantity;

  /// Total cost basis of the shares currently held.
  final Money invested;

  /// Average cost per share, rounded to the nearest paisa for display.
  Money get averageCost => invested.dividedBy(quantity);

  /// Adds a buy fill to the position.
  Holding addBuy({required int quantity, required Money price}) => Holding(
        symbol: symbol,
        quantity: this.quantity + quantity,
        invested: invested + price.times(quantity),
      );

  /// Cost basis attributable to selling [sellQuantity] shares (pro-rata, so
  /// the average cost of the remaining shares is unchanged).
  Money costOf(int sellQuantity) {
    if (sellQuantity == quantity) return invested; // Exact; no rounding.
    return invested.scaled(sellQuantity, quantity);
  }

  /// The position after selling [sellQuantity] shares, or `null` when fully
  /// closed. Caller must ensure `sellQuantity <= quantity`.
  Holding? afterSell(int sellQuantity) {
    assert(sellQuantity > 0 && sellQuantity <= quantity);
    final remaining = quantity - sellQuantity;
    if (remaining == 0) return null;
    return Holding(
      symbol: symbol,
      quantity: remaining,
      invested: invested - costOf(sellQuantity),
    );
  }

  @override
  List<Object?> get props => [symbol, quantity, invested];
}
