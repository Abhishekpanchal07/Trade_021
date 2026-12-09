/// Spacing, sizes and radii. Use these instead of numeric literals in widgets.
abstract final class AppDimens {
  // Spacing scale
  static const double space2 = 2;
  static const double space4 = 4;
  static const double space6 = 6;
  static const double space8 = 8;
  static const double space10 = 10;
  static const double space12 = 12;
  static const double space16 = 16;
  static const double space20 = 20;
  static const double space24 = 24;
  static const double space32 = 32;

  /// Vertical padding inside primary (full-width) buttons. Height comes from
  /// this padding plus the label, so it grows with the user's text size.
  static const double primaryButtonVerticalPadding = space20;

  // Radii
  static const double radiusSmall = 4;

  // Icons
  static const double iconTiny = 8;
  static const double iconSmall = 16;
  static const double iconChip = 18;
  static const double iconProgress = 20;
  static const double iconEmptyState = 56;
  static const double iconConfirmation = 64;

  // Components
  /// Vertical padding of dense list rows; row height follows content.
  static const double listRowVerticalPadding = space10;
  static const double sideBadgeWidth = 44;
  static const double progressStroke = 2;
  static const double hairline = 0.5;
  static const double divider = 1;

  // Bottom sheets (fractions of screen height)
  static const double pickerSheetInitial = 0.7;
  static const double pickerSheetMax = 0.95;

  static const int singleLine = 1;
  static const int errorMaxLines = 2;

  /// One digit more than the largest allowed quantity (1,00,000), so typing
  /// past the limit shows the "Maximum … shares" error instead of the field
  /// silently refusing keys.
  static const int quantityInputMaxLength = 7;
  static const int shortIdLength = 8;
}
