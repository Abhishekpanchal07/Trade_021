import 'package:flutter_test/flutter_test.dart';
import 'package:trade_021/core/error/failures.dart';
import 'package:trade_021/core/money/money.dart';
import 'package:trade_021/features/trading/domain/entities/order.dart';
import 'package:trade_021/features/trading/domain/services/order_validator.dart';

void main() {
  group('parseQuantity', () {
    test('accepts positive whole numbers', () {
      expect(OrderValidator.parseQuantity('10').quantity, 10);
      expect(OrderValidator.parseQuantity(' 007 ').quantity, 7);
    });

    for (final input in [
      '',
      '0',
      '-5',
      '1.5',
      '2.',
      'abc',
      '1e3',
      '100001',
      '99999999999999999999',
    ]) {
      test('rejects "$input"', () {
        final r = OrderValidator.parseQuantity(input);
        expect(r.quantity, isNull);
        expect(r.failure, isA<ValidationFailure>());
      });
    }

    test('fractional input explains whole shares', () {
      expect(
        OrderValidator.parseQuantity('1.5').failure!.message,
        contains('whole number'),
      );
    });
  });

  group('checkCapacity', () {
    final ltp = Money.parse('100.05');

    test('buy blocked when value exceeds balance', () {
      final f = OrderValidator.checkCapacity(
        symbol: 'ITC',
        side: OrderSide.buy,
        quantity: 10,
        ltp: ltp,
        balance: Money.parse('1000.49'), // value = 1000.50
        heldQuantity: 0,
      );
      expect(f, isA<InsufficientFundsFailure>());
    });

    test('buy allowed when value equals balance exactly', () {
      final f = OrderValidator.checkCapacity(
        symbol: 'ITC',
        side: OrderSide.buy,
        quantity: 10,
        ltp: ltp,
        balance: Money.parse('1000.50'),
        heldQuantity: 0,
      );
      expect(f, isNull);
    });

    test('sell blocked when quantity exceeds held', () {
      final f = OrderValidator.checkCapacity(
        symbol: 'ITC',
        side: OrderSide.sell,
        quantity: 6,
        ltp: ltp,
        balance: Money.zero,
        heldQuantity: 5,
      );
      expect(f, isA<InsufficientHoldingsFailure>());
    });

    test('max allowed buy quantity', () {
      expect(
        OrderValidator.maxAllowed(
          side: OrderSide.buy,
          ltp: ltp,
          balance: Money.parse('1000.50'),
          heldQuantity: 0,
        ),
        10,
      );
    });
  });
}
