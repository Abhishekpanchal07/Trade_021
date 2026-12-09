import '../money/money.dart';

/// Pure string formatting for money and percentages.
///
/// Implemented with integer arithmetic only, so what the user sees is
/// exactly what is stored.
abstract final class Formatters {
  /// `₹1,23,456.78` (Indian digit grouping). Negative values get a leading
  /// minus: `-₹12.50`.
  static String rupees(Money value, {bool symbol = true}) {
    final negative = value.paise < 0;
    final abs = value.paise.abs();
    final whole = _indianGrouping(abs ~/ 100);
    final fraction = (abs % 100).toString().padLeft(2, '0');
    final body = '${symbol ? '₹' : ''}$whole.$fraction';
    return negative ? '-$body' : body;
  }

  /// Like [rupees] but always signed: `+₹12.50`, `-₹3.00`, `₹0.00`.
  static String signedRupees(Money value, {bool symbol = true}) {
    if (value.isPositive) return '+${rupees(value, symbol: symbol)}';
    return rupees(value, symbol: symbol);
  }

  /// Basis points to a signed percentage string: `1234` → `+12.34%`.
  static String signedPercent(int basisPoints) {
    final negative = basisPoints < 0;
    final abs = basisPoints.abs();
    final body = '${abs ~/ 100}.${(abs % 100).toString().padLeft(2, '0')}%';
    if (basisPoints == 0) return body;
    return negative ? '-$body' : '+$body';
  }

  /// Integer quantity with Indian grouping: `150000` → `1,50,000`.
  static String quantity(int value) {
    final s = _indianGrouping(value.abs());
    return value < 0 ? '-$s' : s;
  }

  static String _indianGrouping(int value) {
    final digits = value.toString();
    if (digits.length <= 3) return digits;
    final last3 = digits.substring(digits.length - 3);
    var rest = digits.substring(0, digits.length - 3);
    final groups = <String>[];
    while (rest.length > 2) {
      groups.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) groups.insert(0, rest);
    return '${groups.join(',')},$last3';
  }

  /// `HH:mm:ss` in local time.
  static String time(DateTime t) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(t.hour)}:${two(t.minute)}:${two(t.second)}';
  }

  /// `09 Dec 2026, 14:03:21`.
  static String dateTime(DateTime t) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${t.day.toString().padLeft(2, '0')} ${months[t.month - 1]} '
        '${t.year}, ${time(t)}';
  }
}
