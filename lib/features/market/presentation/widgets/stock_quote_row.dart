import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/constants.dart';

import 'live_quote.dart';
import 'quote_figures.dart';

/// Dense two-line row: symbol/name on the left, live LTP and day change on
/// the right. Only the right-hand price block rebuilds on a tick.
class StockQuoteRow extends StatelessWidget {
  const StockQuoteRow({
    super.key,
    required this.symbol,
    this.name,
    this.onTap,
    this.leading,
    this.trailing,
  });

  final String symbol;
  final String? name;
  final VoidCallback? onTap;
  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      // Height comes from vertical padding + content, so rows grow with the
      // user's text size instead of clipping.
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimens.space12,
          vertical: AppDimens.listRowVerticalPadding,
        ),
        child: Row(
          children: [
            ?leading,
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    symbol,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: AppFontWeights.emphasis,
                    ),
                  ),
                  if (name != null)
                    Text(
                      name!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      maxLines: AppDimens.singleLine,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            LiveQuote(
              symbol: symbol,
              builder: (context, quote) => Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  LtpText(quote: quote),
                  Padding(
                    padding: const EdgeInsets.only(right: AppDimens.space6),
                    child: SignedChangeText.forQuote(quote),
                  ),
                ],
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}
