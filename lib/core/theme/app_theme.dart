import 'package:material_ui/material_ui.dart';

import '../constants/app_colors.dart';

/// Gain/loss colours, exposed as a theme extension so every price widget
/// reads the same semantic colours in light and dark mode.
@immutable
class MarketColors extends ThemeExtension<MarketColors> {
  const MarketColors({
    required this.up,
    required this.down,
    required this.neutral,
    required this.upFlash,
    required this.downFlash,
  });

  final Color up;
  final Color down;
  final Color neutral;
  final Color upFlash;
  final Color downFlash;

  static const light = MarketColors(
    up: AppColors.upLight,
    down: AppColors.downLight,
    neutral: AppColors.neutralLight,
    upFlash: AppColors.upFlashLight,
    downFlash: AppColors.downFlashLight,
  );

  static const dark = MarketColors(
    up: AppColors.upDark,
    down: AppColors.downDark,
    neutral: AppColors.neutralDark,
    upFlash: AppColors.upFlashDark,
    downFlash: AppColors.downFlashDark,
  );

  /// Colour for a signed value (positive → up, negative → down).
  Color forSign(int sign) => sign > 0 ? up : (sign < 0 ? down : neutral);

  static MarketColors of(BuildContext context) =>
      Theme.of(context).extension<MarketColors>() ?? light;

  @override
  MarketColors copyWith({
    Color? up,
    Color? down,
    Color? neutral,
    Color? upFlash,
    Color? downFlash,
  }) =>
      MarketColors(
        up: up ?? this.up,
        down: down ?? this.down,
        neutral: neutral ?? this.neutral,
        upFlash: upFlash ?? this.upFlash,
        downFlash: downFlash ?? this.downFlash,
      );

  @override
  MarketColors lerp(MarketColors? other, double t) {
    if (other == null) return this;
    return MarketColors(
      up: Color.lerp(up, other.up, t)!,
      down: Color.lerp(down, other.down, t)!,
      neutral: Color.lerp(neutral, other.neutral, t)!,
      upFlash: Color.lerp(upFlash, other.upFlash, t)!,
      downFlash: Color.lerp(downFlash, other.downFlash, t)!,
    );
  }
}

abstract final class AppTheme {
  static ThemeData light() => _build(Brightness.light, MarketColors.light);
  static ThemeData dark() => _build(Brightness.dark, MarketColors.dark);

  static ThemeData _build(Brightness brightness, MarketColors market) {
    final scheme =
        ColorScheme.fromSeed(seedColor: AppColors.seed, brightness: brightness);
    return ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      extensions: [market],
      visualDensity: VisualDensity.compact,
      appBarTheme: const AppBarTheme(centerTitle: false),
      listTileTheme: const ListTileThemeData(dense: true),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
      ),
    );
  }
}

/// Text style for numbers: tabular figures keep columns from jittering as
/// digits change on every tick.
TextStyle numericStyle(BuildContext context, {TextStyle? base}) {
  final style = base ?? DefaultTextStyle.of(context).style;
  return style.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
}
