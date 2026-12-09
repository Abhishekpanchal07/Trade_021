import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/navigation/routes.dart';
import '../bloc/market_bloc.dart';
import '../widgets/stock_quote_row.dart';
import '../widgets/tick_rate_sheet.dart';

/// Market overview: every stock with live LTP and day change.
class MarketPage extends StatelessWidget {
  const MarketPage({super.key});

  @override
  Widget build(BuildContext context) {
    // The stock list itself is static; only the per-row LiveQuote widgets
    // listen to ticks. So this page builds once and never rebuilds on a tick.
    final stocks = context.select((MarketBloc b) => b.state.stocks);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Markets'),
        actions: [
          const _LiveBadge(),
          IconButton(
            tooltip: 'Feed settings',
            icon: const Icon(Icons.tune),
            onPressed: () => TickRateSheet.show(context),
          ),
        ],
      ),
      body: ListView.separated(
        itemCount: stocks.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final stock = stocks[index];
          return StockQuoteRow(
            key: ValueKey(stock.symbol),
            symbol: stock.symbol,
            name: stock.name,
            onTap: () => context.openOrderTicket(stock.symbol),
          );
        },
      ),
    );
  }
}

class _LiveBadge extends StatelessWidget {
  const _LiveBadge();

  @override
  Widget build(BuildContext context) {
    final state = context.select(
        (MarketBloc b) => (b.state.isLive, b.state.ticksPerSecondPerStock));
    final (isLive, rate) = state;
    final theme = Theme.of(context);
    final color = isLive ? Colors.green : theme.colorScheme.outline;
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 8, color: color),
          const SizedBox(width: 4),
          Text(isLive ? 'LIVE · $rate/s' : 'PAUSED',
              style: theme.textTheme.labelSmall?.copyWith(color: color)),
        ],
      ),
    );
  }
}
