import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/quote.dart';

/// Briefly tints its background green (price up) or red (price down) whenever
/// [quote] advances to a new tick.
///
/// Direction is measured against the price this widget last displayed, not
/// the feed's previous tick, so it always matches what the user saw change.
/// The animation is isolated in a [RepaintBoundary] so a flashing cell does
/// not repaint its neighbours.
class PriceFlash extends StatefulWidget {
  const PriceFlash({
    super.key,
    required this.quote,
    required this.child,
    this.borderRadius = const BorderRadius.all(
      Radius.circular(AppDimens.radiusSmall),
    ),
    this.padding = const EdgeInsets.symmetric(
      horizontal: AppDimens.space6,
      vertical: AppDimens.space2,
    ),
  });

  final Quote? quote;
  final Widget child;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry padding;

  @override
  State<PriceFlash> createState() => _PriceFlashState();
}

class _PriceFlashState extends State<PriceFlash>
    with SingleTickerProviderStateMixin {
  /// Starts settled (fully faded) so nothing flashes on first build.
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppDurations.priceFlash,
  )..value = _settled;

  static const double _settled = 1;

  int _direction = 0;

  @override
  void didUpdateWidget(PriceFlash oldWidget) {
    super.didUpdateWidget(oldWidget);
    final previous = oldWidget.quote;
    final current = widget.quote;
    if (previous == null || current == null) return;
    if (previous.symbol != current.symbol) {
      // Widget was re-bound to another stock: never flash a cross-symbol diff.
      _controller.value = _settled;
      return;
    }
    if (current.sequence == previous.sequence) return;
    final cmp = current.ltp.compareTo(previous.ltp);
    if (cmp == 0) return;
    _direction = cmp;
    _controller.forward(from: _controller.lowerBound);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = MarketColors.of(context);
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        child: Padding(padding: widget.padding, child: widget.child),
        builder: (context, child) {
          final base = _direction > 0 ? colors.upFlash : colors.downFlash;
          final t = Curves.easeOut.transform(_controller.value);
          return DecoratedBox(
            decoration: BoxDecoration(
              color: Color.lerp(
                base,
                base.withAlpha(AppColors.transparentAlpha),
                t,
              ),
              borderRadius: widget.borderRadius,
            ),
            child: child,
          );
        },
      ),
    );
  }
}
