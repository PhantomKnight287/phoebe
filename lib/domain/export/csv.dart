/// Payments as a spreadsheet file. Pure Dart.
library;

/// One row. Amounts are integer paise.
class CsvPayment {
  const CsvPayment({
    required this.date,
    required this.time,
    required this.payee,
    required this.category,
    required this.account,
    required this.type,
    required this.outPaise,
    required this.inPaise,
    required this.spentPaise,
    required this.note,
    required this.reference,
  });

  /// `2026-12-26`, which every spreadsheet reads as a date.
  final String date;

  /// `19:40`.
  final String time;
  final String payee;
  final String category;
  final String account;
  final String type;
  final int outPaise;
  final int inPaise;

  /// What it adds to spending; negative for a refund.
  final int spentPaise;
  final String note;
  final String reference;
}

const List<String> csvHeader = <String>[
  'Date', 'Time', 'Payee', 'Category', 'Account', 'Type', 'Money out', 'Money in', 'Counted as spending', 'Note', 'Reference',
];

/// 2250 is "22.50": a plain number, without a rupee sign or commas, so that
/// it can be added up.
String csvAmount(int paise) {
  final int p = paise.abs();
  return '${paise < 0 ? '-' : ''}${p ~/ 100}.${(p % 100).toString().padLeft(2, '0')}';
}

/// Text from outside: quoted when needed, and never taken for a formula. A
/// payee can call itself "=HYPERLINK(...)".
String csvText(String s) {
  String v = s.replaceAll(RegExp(r'[\r\n\t]+'), ' ').trim();
  if (v.isNotEmpty && '=+-@'.contains(v[0])) v = "'$v";
  return v.contains(RegExp('[",;]')) ? '"${v.replaceAll('"', '""')}"' : v;
}

/// The whole file. It starts with a byte order mark, without which Excel
/// shows anything but English wrongly.
String paymentsCsv(List<CsvPayment> rows) {
  String money(int paise) => paise == 0 ? '' : csvAmount(paise);
  final StringBuffer out = StringBuffer('\ufeff${csvHeader.join(',')}\r\n');
  for (final CsvPayment r in rows) {
    out.write(<String>[
      r.date,
      r.time,
      csvText(r.payee),
      csvText(r.category),
      csvText(r.account),
      csvText(r.type),
      money(r.outPaise),
      money(r.inPaise),
      money(r.spentPaise),
      csvText(r.note),
      // A 12-digit reference would become 4.5E+11.
      r.reference.isEmpty ? '' : csvText('Ref ${r.reference}'),
    ].join(','));
    out.write('\r\n');
  }
  return '$out';
}
