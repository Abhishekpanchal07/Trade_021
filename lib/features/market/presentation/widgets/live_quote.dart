import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/entities/quote.dart';
import '../bloc/market_bloc.dart';

/// Rebuilds [builder] only when the quote for [symbol] changes.
///
/// This is the one way UI reads live prices. Because the selector is keyed by
/// symbol (not list position), a reordered row keeps showing its own stock's
/// price, and two rows for the same symbol always show the same quote.
class LiveQuote extends StatelessWidget {
  const LiveQuote({super.key, required this.symbol, required this.builder});

  final String symbol;
  final Widget Function(BuildContext context, Quote? quote) builder;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<MarketBloc, MarketState, Quote?>(
      selector: (state) => state.quoteFor(symbol),
      builder: builder,
    );
  }
}
