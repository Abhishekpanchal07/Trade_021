part of 'market_bloc.dart';

sealed class MarketEvent extends Equatable {
  const MarketEvent();

  @override
  List<Object?> get props => [];
}

/// Start (or resume) the feed and subscribe to updates.
final class MarketStarted extends MarketEvent {
  const MarketStarted();
}

/// Stop the feed (e.g. app backgrounded). Prices freeze until restarted.
final class MarketPaused extends MarketEvent {
  const MarketPaused();
}

final class MarketTickRateChanged extends MarketEvent {
  const MarketTickRateChanged(this.ticksPerSecondPerStock);

  final int ticksPerSecondPerStock;

  @override
  List<Object?> get props => [ticksPerSecondPerStock];
}

final class _MarketQuotesUpdated extends MarketEvent {
  const _MarketQuotesUpdated(this.batch);

  final Map<String, Quote> batch;

  @override
  List<Object?> get props => [batch];
}
