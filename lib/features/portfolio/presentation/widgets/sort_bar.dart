import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/constants.dart';
import '../../domain/services/portfolio_calculator.dart';
import '../bloc/holdings_sort_cubit.dart';

/// Sort chips. Tapping the active chip flips its direction.
class SortBar extends StatelessWidget {
  const SortBar({super.key});

  static const _labels = {
    HoldingsSortField.pnl: AppStrings.sortPnl,
    HoldingsSortField.currentValue: AppStrings.sortValue,
    HoldingsSortField.symbol: AppStrings.sortSymbol,
  };

  @override
  Widget build(BuildContext context) {
    final sort = context.watch<HoldingsSortCubit>().state;
    // Sized by its chips + padding (no fixed height).
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimens.space12,
        vertical: AppDimens.space6,
      ),
      child: Row(
        children: [
          Text(AppStrings.sort, style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(width: AppDimens.space8),
          for (final entry in _labels.entries) ...[
            FilterChip(
              label: Text(entry.value),
              showCheckmark: false,
              avatar: sort.field == entry.key
                  ? Icon(
                      sort.descending
                          ? Icons.arrow_downward
                          : Icons.arrow_upward,
                      size: AppDimens.iconSmall,
                    )
                  : null,
              selected: sort.field == entry.key,
              onSelected: (_) =>
                  context.read<HoldingsSortCubit>().select(entry.key),
              visualDensity: VisualDensity.compact,
            ),
            const SizedBox(width: AppDimens.space8),
          ],
        ],
      ),
    );
  }
}
