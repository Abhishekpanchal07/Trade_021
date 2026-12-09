import '../../../../core/error/failures.dart';
import '../../../../core/money/money.dart';
import '../../../../core/utils/formatters.dart';
import '../entities/order.dart';

/// Business rules for an order, shared by the ticket (live inline feedback)
/// and the place-order use case (authoritative check at execution time).
abstract final class OrderValidator {
  /// Upper bound per order; also keeps `quantity × price` far from integer
  /// overflow on every platform (including web's 53-bit ints).
  static const int maxQuantity = 100000;

  /// Parses raw user input into a share count.
  ///
  /// Returns either a quantity or a [ValidationFailure] describing exactly
  /// what is wrong (empty, fractional, negative, zero, too large).
  static ({int? quantity, ValidationFailure? failure}) parseQuantity(
      String input) {
    final text = input.trim();
    ValidationFailure fail(String m) => ValidationFailure(m);

    if (text.isEmpty) return (quantity: null, failure: fail('Enter a quantity'));
    if (RegExp(r'^-').hasMatch(text)) {
      return (quantity: null, failure: fail('Quantity must be greater than 0'));
    }
    if (RegExp(r'^\d*[.,]\d*$').hasMatch(text)) {
      return (
        quantity: null,
        failure: fail('Quantity must be a whole number of shares'),
      );
    }
    if (!RegExp(r'^\d+$').hasMatch(text)) {
      return (quantity: null, failure: fail('Enter a valid number'));
    }
    // Guard before int.parse so absurdly long input can't overflow.
    if (text.replaceFirst(RegExp(r'^0+'), '').length > 9) {
      return (quantity: null, failure: fail(_maxMessage));
    }
    final qty = int.parse(text);
    if (qty == 0) {
      return (quantity: null, failure: fail('Quantity must be greater than 0'));
    }
    if (qty > maxQuantity) return (quantity: null, failure: fail(_maxMessage));
    return (quantity: qty, failure: null);
  }

  static String get _maxMessage =>
      'Maximum ${Formatters.quantity(maxQuantity)} shares per order';

  /// Checks funds (buy) or held quantity (sell) for a valid [quantity].
  static Failure? checkCapacity({
    required String symbol,
    required OrderSide side,
    required int quantity,
    required Money ltp,
    required Money balance,
    required int heldQuantity,
  }) {
    switch (side) {
      case OrderSide.buy:
        final value = ltp.times(quantity);
        if (value > balance) {
          return InsufficientFundsFailure(
            'Order value ${Formatters.rupees(value)} exceeds available '
            'balance ${Formatters.rupees(balance)}',
          );
        }
      case OrderSide.sell:
        if (heldQuantity == 0) {
          return InsufficientHoldingsFailure('You don\'t hold any $symbol');
        }
        if (quantity > heldQuantity) {
          return InsufficientHoldingsFailure(
            'You hold only ${Formatters.quantity(heldQuantity)} '
            'share${heldQuantity == 1 ? '' : 's'} of $symbol',
          );
        }
    }
    return null;
  }

  /// Largest quantity that would currently pass [checkCapacity].
  static int maxAllowed({
    required OrderSide side,
    required Money ltp,
    required Money balance,
    required int heldQuantity,
  }) {
    final cap = switch (side) {
      OrderSide.buy => ltp.isPositive ? balance.paise ~/ ltp.paise : 0,
      OrderSide.sell => heldQuantity,
    };
    return cap.clamp(0, maxQuantity);
  }
}
