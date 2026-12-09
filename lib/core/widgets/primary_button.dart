import 'package:material_ui/material_ui.dart';

import '../constants/app_dimens.dart';

/// Full-width call-to-action button.
///
/// Height is never fixed: it comes from vertical padding around the label, so
/// it scales with the user's text size. While [loading], the label keeps its
/// space (invisible) and a spinner is drawn on top, so the button never
/// changes size.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color,
    this.loading = false,
  });

  final String label;

  /// Null disables the button.
  final VoidCallback? onPressed;

  /// Background colour; defaults to the theme's primary.
  final Color? color;
  final bool loading;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: color,
        padding: const EdgeInsets.symmetric(
          vertical: AppDimens.primaryButtonVerticalPadding,
        ),
      ),
      onPressed: loading ? null : onPressed,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Visibility(
            visible: !loading,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: Text(label),
          ),
          if (loading)
            const SizedBox.square(
              dimension: AppDimens.iconProgress,
              child: CircularProgressIndicator(
                strokeWidth: AppDimens.progressStroke,
              ),
            ),
        ],
      ),
    ),
  );
}
