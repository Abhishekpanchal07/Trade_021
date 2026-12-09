import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/constants.dart';

import '../../../../core/money/money.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/quote.dart';
import 'price_flash.dart';

/// LTP with up/down flash. Shows a dash while no quote is available.
class LtpText extends StatelessWidget {
  const LtpText({super.key, required this.quote, this.style});

  final Quote? quote;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final base = style ?? Theme.of(context).textTheme.titleSmall;
    return PriceFlash(
      quote: quote,
      child: Text(
        quote == null ? AppStrings.placeholder : Formatters.rupees(quote!.ltp),
        style: numericStyle(
          context,
          base: base,
        ).copyWith(fontWeight: AppFontWeights.emphasis),
      ),
    );
  }
}

/// `+12.35 (+0.42%)` coloured by sign.
class SignedChangeText extends StatelessWidget {
  const SignedChangeText({
    super.key,
    required this.change,
    required this.basisPoints,
    this.style,
    this.showSymbol = false,
  });

  /// Convenience for a quote's day change.
  factory SignedChangeText.forQuote(Quote? quote, {TextStyle? style}) =>
      SignedChangeText(
        change: quote?.change,
        basisPoints: quote?.changeBasisPoints,
        style: style,
      );

  final Money? change;
  final int? basisPoints;
  final TextStyle? style;
  final bool showSymbol;

  @override
  Widget build(BuildContext context) {
    final base = style ?? Theme.of(context).textTheme.bodySmall;
    if (change == null || basisPoints == null) {
      return Text(AppStrings.placeholder, style: base);
    }
    final colors = MarketColors.of(context);
    return Text(
      AppStrings.changeWithPercent(
        Formatters.signedRupees(change!, symbol: showSymbol),
        Formatters.signedPercent(basisPoints!),
      ),
      style: numericStyle(
        context,
        base: base,
      ).copyWith(color: colors.forSign(change!.paise.sign)),
      maxLines: AppDimens.singleLine,
      overflow: TextOverflow.fade,
      softWrap: false,
    );
  }
}
