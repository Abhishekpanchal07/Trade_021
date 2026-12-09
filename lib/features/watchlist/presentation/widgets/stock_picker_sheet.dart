import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../market/presentation/bloc/market_bloc.dart';
import '../../../market/presentation/widgets/live_quote.dart';
import '../../../market/presentation/widgets/quote_figures.dart';
import '../bloc/watchlist_bloc.dart';

/// Bottom sheet listing all tradable stocks; tapping toggles membership in
/// the given watchlist immediately.
class StockPickerSheet extends StatelessWidget {
  const StockPickerSheet({super.key, required this.watchlistId});

  final String watchlistId;

  static Future<void> show(BuildContext context, String watchlistId) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => MultiBlocProvider(
          providers: [
            BlocProvider.value(value: context.read<WatchlistBloc>()),
            BlocProvider.value(value: context.read<MarketBloc>()),
          ],
          child: StockPickerSheet(watchlistId: watchlistId),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final stocks = context.select((MarketBloc b) => b.state.stocks);
    final watchlist =
        context.select((WatchlistBloc b) => b.state.byId(watchlistId));
    final theme = Theme.of(context);

    if (watchlist == null) return const SizedBox.shrink();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.95,
      builder: (context, scrollController) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text('Add to ${watchlist.name}',
                      style: theme.textTheme.titleMedium),
                ),
                Text('${watchlist.symbols.length}/${stocks.length}',
                    style: theme.textTheme.labelMedium),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView.builder(
              controller: scrollController,
              itemCount: stocks.length,
              itemBuilder: (context, i) {
                final stock = stocks[i];
                final added = watchlist.contains(stock.symbol);
                return CheckboxListTile(
                  key: ValueKey(stock.symbol),
                  value: added,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(stock.symbol,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(stock.name),
                  secondary: LiveQuote(
                    symbol: stock.symbol,
                    builder: (context, quote) => LtpText(
                        quote: quote, style: theme.textTheme.bodyMedium),
                  ),
                  onChanged: (_) => context.read<WatchlistBloc>().add(added
                      ? WatchlistSymbolRemoved(watchlistId, stock.symbol)
                      : WatchlistSymbolAdded(watchlistId, stock.symbol)),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
