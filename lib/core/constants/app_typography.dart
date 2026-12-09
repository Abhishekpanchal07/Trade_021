import 'package:material_ui/material_ui.dart';

/// Font weights used on top of the theme's text styles.
abstract final class AppFontWeights {
  /// Symbols, prices, totals.
  static const FontWeight emphasis = FontWeight.w600;

  /// Headline figures (total P&L) and side badges.
  static const FontWeight strong = FontWeight.w700;
}
