import 'package:equatable/equatable.dart';

/// An exact amount of Indian Rupees, stored as an integer number of paise.
///
/// All monetary arithmetic in the app goes through this type so that no
/// floating-point value ever touches a balance, price or P&L figure.
/// `double` is only produced at the very edge (e.g. for a progress bar),
/// never for display or persistence.
class Money extends Equatable implements Comparable<Money> {
  const Money.paise(this.paise);

  /// Creates a value from whole rupees, e.g. `Money.rupees(2500)`.
  const Money.rupees(int rupees) : paise = rupees * 100;

  static const Money zero = Money.paise(0);

  final int paise;

  static final _pattern = RegExp(r'^(-)?(\d+)(?:\.(\d{1,2}))?$');

  /// Parses strings like `"2450.5"`, `"2,450.55"`, `"-12"`.
  ///
  /// Throws [FormatException] for anything with more than two decimals or
  /// non-numeric characters; this never rounds silently.
  factory Money.parse(String input) {
    final cleaned = input.replaceAll(',', '').trim();
    final match = _pattern.firstMatch(cleaned);
    if (match == null) {
      throw FormatException('Invalid amount', input);
    }
    final negative = match.group(1) != null;
    final rupees = int.parse(match.group(2)!);
    final fraction = (match.group(3) ?? '').padRight(2, '0');
    final value = rupees * 100 + int.parse(fraction);
    return Money.paise(negative ? -value : value);
  }

  bool get isNegative => paise < 0;
  bool get isPositive => paise > 0;
  bool get isZero => paise == 0;

  Money operator +(Money other) => Money.paise(paise + other.paise);
  Money operator -(Money other) => Money.paise(paise - other.paise);
  Money operator -() => Money.paise(-paise);

  /// Multiplies by an integer quantity (exact).
  Money times(int quantity) => Money.paise(paise * quantity);

  /// Divides by an integer, rounding half away from zero to the nearest paisa.
  Money dividedBy(int divisor) {
    if (divisor == 0) throw ArgumentError.value(divisor, 'divisor');
    return Money.paise(_roundedDiv(paise, divisor));
  }

  /// Exact `this * numerator / denominator`, rounded half away from zero.
  ///
  /// Used for pro-rata cost allocation so the intermediate product is never
  /// truncated before division.
  Money scaled(int numerator, int denominator) {
    if (denominator == 0) throw ArgumentError.value(denominator, 'denominator');
    return Money.paise(_roundedDiv(paise * numerator, denominator));
  }

  /// Percentage of `this` relative to [base], in basis points (1/100th of a
  /// percent), rounded half away from zero. Returns 0 when [base] is zero.
  int basisPointsOf(Money base) {
    if (base.paise == 0) return 0;
    return _roundedDiv(paise * 10000, base.paise);
  }

  bool operator <(Money other) => paise < other.paise;
  bool operator <=(Money other) => paise <= other.paise;
  bool operator >(Money other) => paise > other.paise;
  bool operator >=(Money other) => paise >= other.paise;

  @override
  int compareTo(Money other) => paise.compareTo(other.paise);

  @override
  List<Object?> get props => [paise];

  @override
  String toString() => 'Money(${paise}p)';

  static int _roundedDiv(int numerator, int denominator) {
    final negative = (numerator < 0) != (denominator < 0);
    final n = numerator.abs();
    final d = denominator.abs();
    final q = (n + d ~/ 2) ~/ d;
    return negative ? -q : q;
  }
}
