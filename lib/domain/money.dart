import 'package:intl/intl.dart';

/// Money is always integer paise. This file has no Flutter imports.
final NumberFormat _whole = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: 0,
);
final NumberFormat _withPaise = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: 2,
);

/// Formats [paise] as Indian rupees, e.g. 12345600 -> ₹1,23,456.
/// Paise are shown only when non-zero, or when [forcePaise] is true.
String formatRupees(int paise, {bool forcePaise = false}) {
  final bool hasPaise = paise % 100 != 0;
  final NumberFormat f = (forcePaise || hasPaise) ? _withPaise : _whole;
  return f.format(paise / 100);
}

/// Short form for chart labels: ₹950, ₹79.2K, ₹4.3L, ₹1.2Cr.
String compactRupees(int paise) {
  final String sign = paise < 0 ? '-' : '';
  final int r = paise.abs() ~/ 100;
  String short(int unit, String suffix) {
    final int tenths = (r * 10 + unit ~/ 2) ~/ unit;
    return '$sign₹${tenths ~/ 10}${tenths % 10 == 0 ? '' : '.${tenths % 10}'}$suffix';
  }

  // Thresholds sit where rounding would reach the next unit.
  if (r < 1000) return '$sign₹$r';
  if (r < 99950) return short(1000, 'K');
  if (r < 9995000) return short(100000, 'L');
  return short(10000000, 'Cr');
}

/// Text shown in place of a masked amount (see plan §8.11).
const String maskedAmount = '₹•••••';

/// Parses what a person types on the keypad ("240", "240.5", "0.05") into
/// integer paise. Returns null for empty, malformed, or more than two decimals.
/// Never goes through `double`.
int? parseRupeesToPaise(String input) {
  final String s = input.trim();
  final RegExpMatch? m = RegExp(r'^(\d{1,9})(?:\.(\d{0,2}))?$').firstMatch(s);
  if (m == null) return null;
  final int rupees = int.parse(m.group(1)!);
  final String frac = (m.group(2) ?? '').padRight(2, '0');
  return rupees * 100 + int.parse(frac);
}
