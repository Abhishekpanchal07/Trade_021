import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/holding.dart';
import '../../domain/repositories/holdings_repository.dart';

/// App-wide current holdings (quantity + cost basis), keyed by symbol.
///
/// Prices are deliberately *not* part of this state: live valuation is done
/// in the widgets against `MarketBloc`, so a tick never invalidates this.
class HoldingsCubit extends Cubit<Map<String, Holding>> {
  HoldingsCubit(HoldingsRepository repository) : super(repository.holdings) {
    _subscription = repository.watch().listen(emit);
  }

  late final StreamSubscription<Map<String, Holding>> _subscription;

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
