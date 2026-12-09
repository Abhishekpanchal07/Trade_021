import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/money/money.dart';
import '../../../market/domain/entities/quote.dart';
import '../../../market/domain/repositories/market_repository.dart';
import '../../../portfolio/domain/repositories/holdings_repository.dart';
import '../../domain/entities/order.dart';
import '../../domain/repositories/wallet_repository.dart';
import '../../domain/services/order_validator.dart';
import '../../domain/usecases/place_order.dart';

part 'order_ticket_state.dart';

/// Drives one Buy/Sell ticket.
///
/// Keeps the live LTP for its symbol, the wallet balance and the held quantity
/// in state, so projected order value and validation messages update in real
/// time as prices tick. The final, authoritative check happens in [PlaceOrder]
/// against the price at the instant of execution.
class OrderTicketCubit extends Cubit<OrderTicketState> {
  OrderTicketCubit({
    required String symbol,
    required OrderSide initialSide,
    required this._market,
    required this._wallet,
    required this._holdings,
    required this._placeOrder,
  }) : super(
         OrderTicketState.initial(
           symbol: symbol,
           stockName: _market.stockFor(symbol)?.name,
           side: initialSide,
           quote: _market.latest(symbol),
           balance: _wallet.balance,
           heldQuantity: _holdings.holdingFor(symbol)?.quantity ?? 0,
         ),
       ) {
    _subscriptions = [
      _market.updates.listen((batch) {
        final quote = batch[symbol];
        if (quote != null) emit(state.copyWith(quote: quote));
      }),
      _wallet.watch().listen((b) => emit(state.copyWith(balance: b))),
      _holdings.watch().listen(
        (h) => emit(state.copyWith(heldQuantity: h[symbol]?.quantity ?? 0)),
      ),
    ];
  }

  final MarketRepository _market;
  final WalletRepository _wallet;
  final HoldingsRepository _holdings;
  final PlaceOrder _placeOrder;
  late final List<StreamSubscription<Object?>> _subscriptions;

  void sideChanged(OrderSide side) =>
      emit(state.copyWith(side: side, clearSubmitError: true));

  void quantityChanged(String text) => emit(
    state.copyWith(
      quantityText: text,
      quantityTouched: true,
      clearSubmitError: true,
    ),
  );

  /// Fills the largest quantity currently allowed (balance- or holding-bound).
  void useMaxQuantity() {
    final max = state.maxQuantity;
    if (max > 0) quantityChanged('$max');
  }

  Future<void> submit() async {
    // Surface any hidden validation error if the user taps submit early.
    emit(state.copyWith(quantityTouched: true));
    if (!state.canSubmit) return;

    emit(
      state.copyWith(status: TicketStatus.submitting, clearSubmitError: true),
    );
    try {
      final order = await _placeOrder(
        PlaceOrderRequest(
          symbol: state.symbol,
          side: state.side,
          quantity: state.quantity!,
        ),
      );
      if (isClosed) return;
      emit(state.copyWith(status: TicketStatus.success, placedOrder: order));
    } on Failure catch (f) {
      if (isClosed) return;
      emit(
        state.copyWith(status: TicketStatus.editing, submitError: f.message),
      );
    } catch (e) {
      if (isClosed) return;
      emit(
        state.copyWith(
          status: TicketStatus.editing,
          submitError: AppStrings.orderFailedGeneric,
        ),
      );
    }
  }

  @override
  Future<void> close() async {
    for (final s in _subscriptions) {
      await s.cancel();
    }
    return super.close();
  }
}
