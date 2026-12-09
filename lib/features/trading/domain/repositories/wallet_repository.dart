import '../../../../core/money/money.dart';

abstract interface class WalletRepository {
  /// Available cash balance.
  Money get balance;

  /// Emits the balance on listen and after every change.
  Stream<Money> watch();

  Future<void> setBalance(Money balance);
}
