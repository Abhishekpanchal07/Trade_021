import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/constants.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../domain/entities/holding.dart';
import '../../domain/services/portfolio_calculator.dart';
import '../../../market/presentation/bloc/market_bloc.dart';
import '../bloc/holdings_cubit.dart';
import '../bloc/holdings_sort_cubit.dart';
import '../widgets/holding_row.dart';
import '../widgets/portfolio_summary_card.dart';
import '../widgets/sort_bar.dart';

/// Portfolio with live P&L.
///
/// Rebuild strategy:
/// * The page rebuilds only when holdings or sort change (rare).
/// * The list rebuilds only when the *sorted order* changes, e.g. a row
///   crossing another on P&L.
/// * Each row and the summary rebuild on their own when their figures move.
/// All three read the same `MarketBloc` state, so in any frame the summary
/// equals the sum of the visible rows.
class HoldingsPage extends StatelessWidget {
  const HoldingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<HoldingsSortCubit>(),
      child: Scaffold(
        appBar: AppBar(title: const Text(AppStrings.holdingsTitle)),
        body: BlocBuilder<HoldingsCubit, Map<String, Holding>>(
          builder: (context, holdings) {
            if (holdings.isEmpty) {
              return const EmptyState(
                icon: Icons.pie_chart_outline,
                title: AppStrings.noHoldings,
                message: AppStrings.noHoldingsMessage,
              );
            }
            return Column(
              children: [
                PortfolioSummaryCard(holdings: holdings),
                const SortBar(),
                const Divider(height: AppDimens.divider),
                Expanded(child: _HoldingsList(holdings: holdings)),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _HoldingsList extends StatelessWidget {
  const _HoldingsList({required this.holdings});

  final Map<String, Holding> holdings;

  @override
  Widget build(BuildContext context) {
    final sort = context.watch<HoldingsSortCubit>().state;
    // Recomputed on every market batch, but only triggers a rebuild when the
    // resulting order differs (value equality on _SymbolOrder).
    final order = context.select((MarketBloc b) {
      final rows = PortfolioCalculator.valuate(
        holdings.values,
        (s) => b.state.quoteFor(s)?.ltp,
      );
      return _SymbolOrder(PortfolioCalculator.sortedSymbols(rows, sort));
    }).symbols;

    return ListView.separated(
      itemCount: order.length,
      separatorBuilder: (_, _) => const Divider(height: AppDimens.divider),
      itemBuilder: (context, i) {
        final holding = holdings[order[i]]!;
        // Keyed by symbol so a row's state (flash animation) follows its
        // stock when the list reorders.
        return HoldingRow(key: ValueKey(holding.symbol), holding: holding);
      },
    );
  }
}

/// List wrapper with value equality, so `select` can compare orders.
class _SymbolOrder {
  const _SymbolOrder(this.symbols);

  final List<String> symbols;

  @override
  bool operator ==(Object other) {
    if (other is! _SymbolOrder || other.symbols.length != symbols.length) {
      return false;
    }
    for (var i = 0; i < symbols.length; i++) {
      if (other.symbols[i] != symbols[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(symbols);
}
