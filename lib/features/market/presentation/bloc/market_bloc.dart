import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/quote.dart';
import '../../domain/entities/stock.dart';
import '../../domain/repositories/market_repository.dart';

part 'market_event.dart';
part 'market_state.dart';

/// App-wide live price state.
///
/// One instance lives above the navigator so every screen observes the same
/// quotes. Widgets must not `BlocBuilder` on the whole state; they use
/// `LiveQuote` (a `BlocSelector` keyed by symbol) so a tick for RELIANCE only
/// rebuilds RELIANCE cells.
class MarketBloc extends Bloc<MarketEvent, MarketState> {
  MarketBloc(this._repository)
    : super(
        MarketState(
          stocks: _repository.stocks,
          quotes: _repository.snapshot,
          ticksPerSecondPerStock: _repository.ticksPerSecondPerStock,
        ),
      ) {
    on<MarketStarted>(_onStarted);
    on<MarketPaused>(_onPaused);
    on<MarketTickRateChanged>(_onTickRateChanged);
    on<_MarketQuotesUpdated>(_onQuotesUpdated);
  }

  final MarketRepository _repository;
  StreamSubscription<Map<String, Quote>>? _subscription;

  void _onStarted(MarketStarted event, Emitter<MarketState> emit) {
    _subscription ??= _repository.updates.listen(
      (batch) => add(_MarketQuotesUpdated(batch)),
    );
    _repository.start();
    // Re-sync in case ticks arrived while we were paused/unsubscribed, so a
    // returning screen never shows stale prices.
    emit(state.copyWith(quotes: _repository.snapshot, isLive: true));
  }

  void _onPaused(MarketPaused event, Emitter<MarketState> emit) {
    _repository.pause();
    emit(state.copyWith(isLive: false));
  }

  Future<void> _onTickRateChanged(
    MarketTickRateChanged event,
    Emitter<MarketState> emit,
  ) async {
    await _repository.setTicksPerSecondPerStock(event.ticksPerSecondPerStock);
    emit(
      state.copyWith(
        ticksPerSecondPerStock: _repository.ticksPerSecondPerStock,
      ),
    );
  }

  void _onQuotesUpdated(_MarketQuotesUpdated event, Emitter<MarketState> emit) {
    emit(state.copyWith(quotes: {...state.quotes, ...event.batch}));
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
