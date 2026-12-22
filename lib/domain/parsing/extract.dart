import '../time.dart';

/// Amount and date helpers shared by parsers (plan §5.3). Pure Dart.

// A currency marker not inside a word, then an amount: plain digits or
// Indian/Western comma grouping, up to two decimals. The lookahead refuses a
// third decimal or a cut-off number.
final RegExp _amount = RegExp(
  r'(?<![A-Za-z])(?:rs\.?|inr|₹)\s*(\d{1,3}(?:,\d{2,3})+|\d+)(?:\.(\d{1,2}))?(?!\d|,\d|\.\d)',
  caseSensitive: false,
);

/// Every amount in [text], in order, as integer paise.
List<int> amountsInPaise(String text) => <int>[
      for (final RegExpMatch m in _amount.allMatches(text))
        int.parse(m.group(1)!.replaceAll(',', '')) * 100 +
            int.parse((m.group(2) ?? '').padRight(2, '0')),
    ];

const List<String> _months = <String>[
  'jan', 'feb', 'mar', 'apr', 'may', 'jun', 'jul', 'aug', 'sep', 'oct', 'nov', 'dec',
];

// The four formats of plan §5.3: dd-MM-yy, dd-MMM-yyyy, dd/MM/yyyy, yyyy-MM-dd.
final RegExp _ddMMyy = RegExp(r'(?<![\d-])(\d{2})-(\d{2})-(\d{2})(?![\d-])');
final RegExp _ddMMMyyyy = RegExp(r'(?<![\dA-Za-z-])(\d{2})-([A-Za-z]{3})-(\d{4})(?![\d-])');
final RegExp _ddMMyyyySlash = RegExp(r'(?<![\d/])(\d{2})/(\d{2})/(\d{4})(?![\d/])');
final RegExp _yyyyMMdd = RegExp(r'(?<![\d-])(\d{4})-(\d{2})-(\d{2})(?![\d-])');

int? _valid(int y, int m, int d) {
  if (m < 1 || m > 12 || d < 1) return null;
  final DateTime dt = DateTime.utc(y, m, d);
  if (dt.year != y || dt.month != m || dt.day != d) return null;
  return fromIst(y, m, d);
}

int? _fromMatch(RegExp re, RegExpMatch x) {
  if (identical(re, _ddMMyy)) {
    return _valid(2000 + int.parse(x.group(3)!), int.parse(x.group(2)!), int.parse(x.group(1)!));
  }
  if (identical(re, _ddMMMyyyy)) {
    final int mi = _months.indexOf(x.group(2)!.toLowerCase());
    if (mi < 0) return null;
    return _valid(int.parse(x.group(3)!), mi + 1, int.parse(x.group(1)!));
  }
  if (identical(re, _ddMMyyyySlash)) {
    return _valid(int.parse(x.group(3)!), int.parse(x.group(2)!), int.parse(x.group(1)!));
  }
  return _valid(int.parse(x.group(1)!), int.parse(x.group(2)!), int.parse(x.group(3)!));
}

final List<RegExp> _dateRes = <RegExp>[_ddMMyy, _ddMMMyyyy, _ddMMyyyySlash, _yyyyMMdd];

/// [token] as one of the four date formats; UTC millis of IST midnight.
/// Null for any other shape or an impossible date (31-02, month 13).
int? parseDateIst(String token) {
  for (final RegExp re in _dateRes) {
    final RegExpMatch? x = re.matchAsPrefix(token) as RegExpMatch?;
    if (x != null && x.end == token.length) return _fromMatch(re, x);
  }
  return null;
}

/// The first valid date anywhere in [text], by position.
int? findDateIst(String text) {
  final List<(int, int)> found = <(int, int)>[];
  for (final RegExp re in _dateRes) {
    for (final RegExpMatch x in re.allMatches(text)) {
      final int? ms = _fromMatch(re, x);
      if (ms != null) found.add((x.start, ms));
    }
  }
  if (found.isEmpty) return null;
  found.sort(((int, int) a, (int, int) b) => a.$1.compareTo(b.$1));
  return found.first.$2;
}

/// When a transaction happened. A date on the day of receipt keeps the
/// received time; an earlier day uses that day; no date, or a date after
/// receipt, falls back to [receivedAt].
int occurredAt(int? dateIst, int receivedAt) {
  if (dateIst == null) return receivedAt;
  final int receivedDay = istStartOfDay(receivedAt);
  if (dateIst >= receivedDay) return receivedAt;
  return dateIst;
}
