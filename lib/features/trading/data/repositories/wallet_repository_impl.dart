import 'package:hive_ce/hive_ce.dart';

import '../../../../core/constants/constants.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/money/money.dart';
import '../../../../core/utils/value_store.dart';
import '../../domain/repositories/wallet_repository.dart';

/// Wallet balance persisted as integer paise.
class WalletRepositoryImpl implements WalletRepository {
  WalletRepositoryImpl(this._box, {Money initialBalance = defaultBalance})
    : _store = ValueStore(_read(_box) ?? initialBalance);

  static const Money defaultBalance = Money.rupees(
    AppConfig.initialBalanceRupees,
  );

  final Box<dynamic> _box;
  final ValueStore<Money> _store;

  static Money? _read(Box<dynamic> box) {
    final raw = box.get(StorageKeys.balancePaise);
    return raw is int && raw >= 0 ? Money.paise(raw) : null;
  }

  @override
  Money get balance => _store.value;

  @override
  Stream<Money> watch() => _store.watch();

  @override
  Future<void> setBalance(Money balance) async {
    if (balance.isNegative) {
      throw const ValidationFailure(AppStrings.balanceNegative);
    }
    try {
      await _box.put(StorageKeys.balancePaise, balance.paise);
    } catch (e) {
      throw StorageFailure(
        AppStrings.storageError(AppStrings.actionSaveBalance, e),
      );
    }
    _store.value = balance;
  }
}
