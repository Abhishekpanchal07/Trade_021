/// Timing constants.
abstract final class AppDurations {
  /// How long a price cell stays tinted after a tick.
  static const Duration priceFlash = Duration(milliseconds: 450);

  /// Market updates are coalesced and delivered to the UI at most this often.
  static const Duration marketBatchWindow = Duration(milliseconds: 50);

  /// Mock feed timer interval (about one frame).
  static const Duration feedWakeInterval = Duration(milliseconds: 16);

  /// How long the "removed · UNDO" snackbar stays on screen.
  static const Duration undoSnackBar = Duration(seconds: 2);
}
