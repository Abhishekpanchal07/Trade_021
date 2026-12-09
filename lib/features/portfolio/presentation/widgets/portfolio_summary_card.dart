import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../market/presentation/bloc/market_bloc.dart';
import '../../domain/entities/holding.dart';
import '../../domain/services/portfolio_calculator.dart';

/// Total invested, current value and total P&L, updating live.
class PortfolioSummaryCard extends StatelessWidget {
  const PortfolioSummaryCard({super.key, required this.holdings});

  final Map<String, Holding> holdings;

  @override
  Widget build(BuildContext context) {
    final summary = context.select(
      (MarketBloc b) => PortfolioCalculator.summarize(
        PortfolioCalculator.valuate(
          holdings.values,
          (s) => b.state.quoteFor(s)?.ltp,
        ),
      ),
    );

    final theme = Theme.of(context);
    final colors = MarketColors.of(context);
    final pnlColor = colors.forSign(summary.pnl.paise.sign);
    final label = theme.textTheme.labelMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final value = numericStyle(
      context,
      base: theme.textTheme.titleMedium,
    ).copyWith(fontWeight: AppFontWeights.emphasis);

    return RepaintBoundary(
      child: Card(
        margin: const EdgeInsets.fromLTRB(
          AppDimens.space12,
          AppDimens.space8,
          AppDimens.space12,
          AppDimens.space4,
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppDimens.space16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(AppStrings.totalPnl, style: label),
              const SizedBox(height: AppDimens.space2),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    Formatters.signedRupees(summary.pnl),
                    style:
                        numericStyle(
                          context,
                          base: theme.textTheme.headlineSmall,
                        ).copyWith(
                          color: pnlColor,
                          fontWeight: AppFontWeights.strong,
                        ),
                  ),
                  const SizedBox(width: AppDimens.space8),
                  Text(
                    Formatters.signedPercent(summary.pnlBasisPoints),
                    style: numericStyle(
                      context,
                      base: theme.textTheme.titleSmall,
                    ).copyWith(color: pnlColor),
                  ),
                ],
              ),
              const SizedBox(height: AppDimens.space12),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(AppStrings.invested, style: label),
                        Text(Formatters.rupees(summary.invested), style: value),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(AppStrings.currentValue, style: label),
                        Text(
                          Formatters.rupees(summary.currentValue),
                          style: value,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
