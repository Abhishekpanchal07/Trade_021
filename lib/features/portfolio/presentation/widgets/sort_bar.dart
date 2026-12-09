import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/services/portfolio_calculator.dart';
import '../bloc/holdings_sort_cubit.dart';

/// Sort chips. Tapping the active chip flips its direction.
class SortBar extends StatelessWidget {
  const SortBar({super.key});

  static const _labels = {
    HoldingsSortField.pnl: 'P&L',
    HoldingsSortField.currentValue: 'Value',
    HoldingsSortField.symbol: 'Symbol',
  };

  @override
  Widget build(BuildContext context) {
    final sort = context.watch<HoldingsSortCubit>().state;
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        children: [
          Center(
            child: Text('Sort',
                style: Theme.of(context).textTheme.labelMedium),
          ),
          const SizedBox(width: 8),
          for (final entry in _labels.entries) ...[
            FilterChip(
              label: Text(entry.value),
              showCheckmark: false,
              avatar: sort.field == entry.key
                  ? Icon(sort.descending
                      ? Icons.arrow_downward
                      : Icons.arrow_upward, size: 16)
                  : null,
              selected: sort.field == entry.key,
              onSelected: (_) =>
                  context.read<HoldingsSortCubit>().select(entry.key),
              visualDensity: VisualDensity.compact,
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }
}
