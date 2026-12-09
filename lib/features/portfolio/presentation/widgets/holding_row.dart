import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/constants.dart';
import '../../../../core/router/app_navigation.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../market/presentation/widgets/live_quote.dart';
import '../../../market/presentation/widgets/quote_figures.dart';
import '../../domain/entities/holding.dart';
import '../../domain/services/portfolio_calculator.dart';

/// Dense three-line holding row:
///
/// ```
/// RELIANCE                         +₹1,234.50
/// 10 sh · Avg ₹2,900.00                +4.25%
/// LTP ₹2,945.60            Value ₹29,456.00
/// ```
///
/// The static parts (symbol, qty, avg) build once; only the [LiveQuote]
/// subtree rebuilds when this symbol ticks.
class HoldingRow extends StatelessWidget {
  const HoldingRow({super.key, required this.holding});

  final Holding holding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = numericStyle(
      context,
      base: theme.textTheme.bodySmall,
    ).copyWith(color: theme.colorScheme.onSurfaceVariant);

    return InkWell(
      onTap: () => context.openOrderTicket(holding.symbol),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimens.space12,
          vertical: AppDimens.space8,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    holding.symbol,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: AppFontWeights.emphasis,
                    ),
                  ),
                  const SizedBox(height: AppDimens.space2),
                  Text(
                    AppStrings.holdingQtyAvg(
                      Formatters.quantity(holding.quantity),
                      Formatters.rupees(holding.averageCost),
                    ),
                    style: muted,
                  ),
                  const SizedBox(height: AppDimens.space2),
                  Text(
                    AppStrings.investedAmount(
                      Formatters.rupees(holding.invested),
                    ),
                    style: muted,
                  ),
                ],
              ),
            ),
            LiveQuote(
              symbol: holding.symbol,
              builder: (context, quote) {
                final v = HoldingValuation(
                  holding: holding,
                  ltp: quote?.ltp ?? holding.averageCost,
                );
                final pnlColor = MarketColors.of(context)
                    .forSign(v.pnl.paise.sign);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      Formatters.signedRupees(v.pnl),
                      style:
                          numericStyle(
                            context,
                            base: theme.textTheme.titleSmall,
                          ).copyWith(
                            color: pnlColor,
                            fontWeight: AppFontWeights.emphasis,
                          ),
                    ),
                    Text(
                      Formatters.signedPercent(v.pnlBasisPoints),
                      style: muted.copyWith(color: pnlColor),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        LtpText(quote: quote, style: theme.textTheme.bodySmall),
                        Text(
                          AppStrings.valueSuffix(
                            Formatters.rupees(v.currentValue),
                          ),
                          style: muted,
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
