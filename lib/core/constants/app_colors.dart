import 'package:material_ui/material_ui.dart';

/// Every colour used by the app. Widgets read semantic colours through
/// `MarketColors` / `ColorScheme`; this file is the single place raw values
/// live.
abstract final class AppColors {
  static const Color seed = Color(0xFF2563EB);

  // Gain / loss (light theme)
  static const Color upLight = Color(0xFF0B8A4A);
  static const Color downLight = Color(0xFFD32F2F);
  static const Color neutralLight = Color(0xFF6B7280);
  static const Color upFlashLight = Color(0x330B8A4A);
  static const Color downFlashLight = Color(0x33D32F2F);

  // Gain / loss (dark theme)
  static const Color upDark = Color(0xFF34D399);
  static const Color downDark = Color(0xFFF87171);
  static const Color neutralDark = Color(0xFF9CA3AF);
  static const Color upFlashDark = Color(0x4434D399);
  static const Color downFlashDark = Color(0x44F87171);

  /// "LIVE" feed indicator.
  static const Color live = Color(0xFF16A34A);

  /// Fully transparent (end of the price-flash fade).
  static const int transparentAlpha = 0;

  /// Alpha for tinted backgrounds behind BUY/SELL selections and badges.
  static const int sideTintAlpha = 40;
  static const int badgeTintAlpha = 30;
}
