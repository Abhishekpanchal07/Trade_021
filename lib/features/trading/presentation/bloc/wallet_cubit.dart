import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/money/money.dart';
import '../../domain/repositories/wallet_repository.dart';

/// App-wide wallet balance.
class WalletCubit extends Cubit<Money> {
  WalletCubit(WalletRepository repository) : super(repository.balance) {
    _subscription = repository.watch().listen(emit);
  }

  late final StreamSubscription<Money> _subscription;

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
