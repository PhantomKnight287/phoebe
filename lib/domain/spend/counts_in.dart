import 'package:intl/intl.dart';

import '../time.dart';

/// The months a payment counts in, when that is not simply the one it was
/// paid in: all of it in [from], or spread evenly over [months].
/// `monthSpendRowsSql` does the same sum in SQL; keep the two alike.
class CountsIn {
  const CountsIn(this.from, {this.months = 1}) : assert(months >= 1 && months <= maxMonths);

  static const int maxMonths = 36;
  final MonthRange from;
  final int months;

  /// From `transactions.counts_from` and `counts_months`.
  static CountsIn? stored(int? from, int months) =>
      from == null ? null : CountsIn(MonthRange.containing(from), months: months.clamp(1, maxMonths));

  bool get spread => months > 1;

  static int _index(MonthRange m) => m.year * 12 + m.month - 1;
  MonthRange get last {
    final int i = _index(from) + months - 1;
    return MonthRange(i ~/ 12, i % 12 + 1);
  }

  /// Which part [m] is, from 0; null outside the months.
  int? partOf(MonthRange m) {
    final int i = _index(m) - _index(from);
    return i < 0 || i >= months ? null : i;
  }

  /// What of [paise] counts in [m]. All parts add up to exactly [paise].
  int shareOf(int paise, MonthRange m) {
    final int? i = partOf(m);
    return i == null ? 0 : paise * (i + 1) ~/ months - paise * i ~/ months;
  }

  /// "December 2026", or "Nov 2026 to May 2027".
  String get label => spread ? '${_short(from)} to ${_short(last)}' : '${from.label} ${from.year}';

  static String _short(MonthRange m) => '${DateFormat('MMM').format(DateTime.utc(m.year, m.month))} ${m.year}';

  @override
  bool operator ==(Object other) => other is CountsIn && other.from == from && other.months == months;
  @override
  int get hashCode => Object.hash(from, months);
}
